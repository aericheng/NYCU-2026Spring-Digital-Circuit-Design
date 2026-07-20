`timescale 1ns/1ps

module conv_tb;

parameter NUM_VALS = 8;
parameter WIDTH = 4;
parameter OWIDTH = 2 * WIDTH;
parameter NUM_OUT = NUM_VALS - 4;

reg  [NUM_VALS*WIDTH-1:0]  X;
reg  [WIDTH*5-1:0]         K;
wire [(NUM_OUT)*OWIDTH-1:0] Y;

conv #(.NUM_VALS(NUM_VALS), .WIDTH(WIDTH)) uut (
    .X(X), .K(K), .Y(Y)
);

integer pass_count, fail_count;

task display_output;
    integer idx;
    reg signed [OWIDTH-1:0] y_val;
    begin
        for (idx = 0; idx < NUM_OUT; idx = idx + 1) begin
            y_val = Y[(NUM_OUT-1-idx)*OWIDTH +: OWIDTH];
            $display("  Y[%0d] = %0d", idx, y_val);
        end
    end
endtask

task check_output;
    input integer idx;
    input integer expected;
    reg signed [OWIDTH-1:0] actual;
    begin
        actual = Y[(NUM_OUT-1-idx)*OWIDTH +: OWIDTH];
        if (actual == expected[OWIDTH-1:0]) begin
            pass_count = pass_count + 1;
        end else begin
            $display("  FAIL: Y[%0d] = %0d, expected %0d", idx, actual, expected);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    $dumpfile("conv_tb.vcd");
    $dumpvars(0, conv_tb);

    pass_count = 0;
    fail_count = 0;

    // ---------------------------------------------------------------
    // Test 1: K = {0,0,0,0,1}
    //   K_UP = [0,0,0,0,1], K_UP[4]=1, rest 0
    //   Y[i] = X[i]*K[4] = X[i]
    // ---------------------------------------------------------------
    X = {4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'hF};
    K = {4'd0, 4'd0, 4'd0, 4'd0, 4'd1};
    #10;
    $display("Test 1: K={0,0,0,0,1} => Y[i]=X[i]");
    display_output;
    check_output(0, 1);
    check_output(1, 2);
    check_output(2, 3);
    check_output(3, 4);

    // ---------------------------------------------------------------
    // Test 2: K = {1,0,0,0,0}
    //   K_UP[0]=1, rest 0 => Y[i] = X[i+4]*K_UP[0] = X[i+4]
    // ---------------------------------------------------------------
    K = {4'd1, 4'd0, 4'd0, 4'd0, 4'd0};
    #10;
    $display("Test 2: K={1,0,0,0,0} => Y[i]=X[i+4]");
    display_output;
    check_output(0, 5);
    check_output(1, 6);
    check_output(2, 7);
    check_output(3, -1);

    // ---------------------------------------------------------------
    // Test 3: K = {0,0,1,0,0} (center)
    //   K_UP[2]=1, rest 0 => Y[i] = X[i+2]
    // ---------------------------------------------------------------
    K = {4'd0, 4'd0, 4'd1, 4'd0, 4'd0};
    #10;
    $display("Test 3: K={0,0,1,0,0} => Y[i]=X[i+2]");
    display_output;
    check_output(0, 3);
    check_output(1, 4);
    check_output(2, 5);
    check_output(3, 6);

    // ---------------------------------------------------------------
    // Test 4: Positive saturation
    //   X = all 7, K = all 7 => Y[i] = 7*7*5 = 245 > 127 => 127
    // ---------------------------------------------------------------
    X = {4'd7, 4'd7, 4'd7, 4'd7, 4'd7, 4'd7, 4'd7, 4'd7};
    K = {4'd7, 4'd7, 4'd7, 4'd7, 4'd7};
    #10;
    $display("Test 4: Positive saturation (245 -> 127)");
    display_output;
    check_output(0, 127);
    check_output(1, 127);
    check_output(2, 127);
    check_output(3, 127);

    // ---------------------------------------------------------------
    // Test 5: Negative saturation
    //   X = all -8 (4'h8), K = all 7 => Y[i] = -8*7*5 = -280 < -128 => -128
    // ---------------------------------------------------------------
    X = {4'h8, 4'h8, 4'h8, 4'h8, 4'h8, 4'h8, 4'h8, 4'h8};
    K = {4'd7, 4'd7, 4'd7, 4'd7, 4'd7};
    #10;
    $display("Test 5: Negative saturation (-280 -> -128)");
    display_output;
    check_output(0, -128);
    check_output(1, -128);
    check_output(2, -128);
    check_output(3, -128);

    // ---------------------------------------------------------------
    // Test 6: Sum kernel K = {1,1,1,1,1}
    //   X = {1, -1, 2, -2, 3, -3, 4, -4}
    //   Y[0] = 1+(-1)+2+(-2)+3 = 3
    //   Y[1] = -1+2+(-2)+3+(-3) = -1
    //   Y[2] = 2+(-2)+3+(-3)+4 = 4
    //   Y[3] = -2+3+(-3)+4+(-4) = -2
    // ---------------------------------------------------------------
    X = {4'd1, 4'hF, 4'd2, 4'hE, 4'd3, 4'hD, 4'd4, 4'hC};
    K = {4'd1, 4'd1, 4'd1, 4'd1, 4'd1};
    #10;
    $display("Test 6: Sum kernel {1,1,1,1,1}");
    display_output;
    check_output(0, 3);
    check_output(1, -1);
    check_output(2, 4);
    check_output(3, -2);

    // ---------------------------------------------------------------
    // Test 7: General convolution
    //   X = {1, 2, 3, 4, 5, 6, 7, 0}, K = {1, 2, 1, 0, 0}
    //   K_UP = [1, 2, 1, 0, 0]
    //   Y[i] = X[i]*K[4] + X[i+1]*K[3] + X[i+2]*K[2] + X[i+3]*K[1] + X[i+4]*K[0]
    //        = X[i]*0 + X[i+1]*0 + X[i+2]*1 + X[i+3]*2 + X[i+4]*1
    //   Y[0] = 3*1 + 4*2 + 5*1 = 16
    //   Y[1] = 4*1 + 5*2 + 6*1 = 20
    //   Y[2] = 5*1 + 6*2 + 7*1 = 24
    //   Y[3] = 6*1 + 7*2 + 0*1 = 20
    // ---------------------------------------------------------------
    X = {4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd0};
    K = {4'd1, 4'd2, 4'd1, 4'd0, 4'd0};
    #10;
    $display("Test 7: K={1,2,1,0,0}");
    display_output;
    check_output(0, 16);
    check_output(1, 20);
    check_output(2, 24);
    check_output(3, 20);

    // ---------------------------------------------------------------
    // Test 8: No overflow, exact boundary
    //   X = {7, 0, 0, 0, 0, 0, 0, 0}, K = {0, 0, 0, 0, 7}
    //   Y[0] = X[0]*K[4] = 7*7 = 49 (no saturation, fits in 8-bit signed)
    // ---------------------------------------------------------------
    X = {4'd7, 4'd0, 4'd0, 4'd0, 4'd0, 4'd0, 4'd0, 4'd0};
    K = {4'd0, 4'd0, 4'd0, 4'd0, 4'd7};
    #10;
    $display("Test 8: Single product 7*7=49");
    display_output;
    check_output(0, 49);
    check_output(1, 0);
    check_output(2, 0);
    check_output(3, 0);

    // ---------------------------------------------------------------
    // Summary
    // ---------------------------------------------------------------
    $display("\n=== Results: %0d passed, %0d failed ===", pass_count, fail_count);
    if (fail_count == 0)
        $display("All tests PASSED!");
    else
        $display("Some tests FAILED!");

    $finish;
end

endmodule
