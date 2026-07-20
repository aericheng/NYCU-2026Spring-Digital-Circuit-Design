`timescale 1ns/1ps

module hw3_ext_tb;

    reg clk = 0;
    reg reset;
    reg [15:0] seq;
    reg data_valid;
    wire [15:0] median;
    wire valid;

    reg [15:0] test_seq [0:31];
    integer pass_count  = 0;
    integer fail_count  = 0;
    integer total_count = 0;
    reg [15:0] cycle_count;
    reg        counting;

    find_median uut (.clk(clk), .reset(reset),
                     .seq(seq), .data_valid(data_valid),
                     .median(median), .valid(valid));

    // Clock
    always #5 clk = ~clk;

    // Cycle counter: counts posedges from when `counting` is set until valid.
    // Note: at the posedge where valid is being asserted, pre-edge valid is
    // still 0, so this counter increments to n+1 on the asserting edge.
    always @(posedge clk) begin
        if (counting && !valid)
            cycle_count <= cycle_count + 1;
        else if (valid)
            counting <= 0;
    end

    // ------------------------------------------------------------------
    // Drive a sequence and check the result.
    // ------------------------------------------------------------------
    task run_test(input [255:0] name,
                  input integer len,
                  input [15:0] expected);
        integer k;
    begin
        total_count = total_count + 1;

        @(negedge clk);
        cycle_count = 0;
        counting    = 1;
        for (k = 0; k < len; k = k + 1) begin
            seq        = test_seq[k];
            data_valid = 1;
            @(negedge clk);
        end
        seq        = 16'd0;
        data_valid = 0;

        @(posedge valid);

        if (median === expected) begin
            $display("[PASS] %s | n=%2d  median=%5d  cycles=%0d",
                     name, len, median, cycle_count);
            pass_count = pass_count + 1;
        end
        else begin
            $display("[FAIL] %s | n=%2d  median=%5d  expected=%5d",
                     name, len, median, expected);
            fail_count = fail_count + 1;
        end

        @(negedge clk);  // settle one cycle before next test
    end
    endtask

    integer i;

    initial begin
        $dumpfile("hw3_ext_tb.vcd");
        $dumpvars(0, hw3_ext_tb);

        seq         = 0;
        data_valid  = 0;
        reset       = 0;
        cycle_count = 0;
        counting    = 0;

        // Reset pulse
        @(posedge clk);
        @(negedge clk); reset = 1;
        @(negedge clk); reset = 0;
        @(negedge clk);

        // -- 01: original tb sequence (sanity) --
        test_seq[0] = 16'd123; test_seq[1] = 16'd17;  test_seq[2] = 16'd22;
        test_seq[3] = 16'd68;  test_seq[4] = 16'd117; test_seq[5] = 16'd49;
        test_seq[6] = 16'd8;
        run_test("01_orig_n7      ", 7, 16'd49);

        // -- 02: n=1, single element --
        test_seq[0] = 16'd42;
        run_test("02_single       ", 1, 16'd42);

        // -- 03: n=2 simple even (avg of two middles) --
        test_seq[0] = 16'd10; test_seq[1] = 16'd20;
        run_test("03_even2_simple ", 2, 16'd15);

        // -- 04: n=2 max-value duplicates (17-bit add must not lose bit) --
        test_seq[0] = 16'd65535; test_seq[1] = 16'd65535;
        run_test("04_max_dup      ", 2, 16'd65535);

        // -- 05: n=2 near-overflow average --
        test_seq[0] = 16'd65530; test_seq[1] = 16'd65534;
        run_test("05_large_avg    ", 2, 16'd65532);

        // -- 06: n=3 already sorted --
        test_seq[0] = 16'd1; test_seq[1] = 16'd2; test_seq[2] = 16'd3;
        run_test("06_sorted_n3    ", 3, 16'd2);

        // -- 07: n=3 reverse sorted --
        test_seq[0] = 16'd3; test_seq[1] = 16'd2; test_seq[2] = 16'd1;
        run_test("07_reverse_n3   ", 3, 16'd2);

        // -- 08: n=4 even, mixed --
        test_seq[0] = 16'd4; test_seq[1] = 16'd1;
        test_seq[2] = 16'd3; test_seq[3] = 16'd2;
        run_test("08_even_n4      ", 4, 16'd2);  // (2+3)>>1 = 2

        // -- 09: n=8 all duplicates --
        for (i = 0; i < 8; i = i + 1) test_seq[i] = 16'd5;
        run_test("09_dup_n8       ", 8, 16'd5);

        // -- 10: n=32 (max), reverse order --
        for (i = 0; i < 32; i = i + 1) test_seq[i] = 16'd32 - i;
        run_test("10_max_n32_rev  ", 32, 16'd16);  // sorted [1..32], (16+17)>>1

        // -- 11: n=32 (max), already in order --
        for (i = 0; i < 32; i = i + 1) test_seq[i] = i + 1;
        run_test("11_max_n32_inord", 32, 16'd16);

        // -- 12,13,14: re-invocation, three sequences back to back --
        test_seq[0] = 16'd100; test_seq[1] = 16'd200; test_seq[2] = 16'd50;
        run_test("12_reinvoke_a   ", 3, 16'd100);

        test_seq[0] = 16'd7;
        run_test("13_reinvoke_b   ", 1, 16'd7);

        test_seq[0] = 16'd9; test_seq[1] = 16'd1; test_seq[2] = 16'd5;
        test_seq[3] = 16'd3; test_seq[4] = 16'd7;
        run_test("14_reinvoke_c   ", 5, 16'd5);

        // -- 15: n=6 even with mid-range values --
        test_seq[0] = 16'd1000; test_seq[1] = 16'd2000; test_seq[2] = 16'd3000;
        test_seq[3] = 16'd4000; test_seq[4] = 16'd5000; test_seq[5] = 16'd6000;
        run_test("15_even_n6      ", 6, 16'd3500);  // (3000+4000)>>1

        // -- 16: n=2 with zero --
        test_seq[0] = 16'd0; test_seq[1] = 16'd1;
        run_test("16_with_zero    ", 2, 16'd0);

        // -- 17: re-run original after several others --
        test_seq[0] = 16'd123; test_seq[1] = 16'd17;  test_seq[2] = 16'd22;
        test_seq[3] = 16'd68;  test_seq[4] = 16'd117; test_seq[5] = 16'd49;
        test_seq[6] = 16'd8;
        run_test("17_orig_again   ", 7, 16'd49);

        $display("");
        $display("==========================================================");
        $display("  Summary: %0d passed, %0d failed, %0d total",
                 pass_count, fail_count, total_count);
        $display("==========================================================");

        $finish;
    end

    // Safety timeout
    initial begin
        #500000;
        $display("ERROR: testbench timeout");
        $finish;
    end

endmodule
