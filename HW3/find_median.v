`timescale 1ns/1ps

module find_median(input clk,
                   input reset,
                   input [15:0] seq,
                   input data_valid,
                   output [15:0] median,
                   output valid);

    // ------------------------------------------------------------------
    // Top-level FSM (matches the spec diagram on slide 6):
    //
    //     reset
    //       |
    //       v
    //     IDLE -- data_valid=1 --> READ
    //     IDLE <-- valid,median -- CALC
    //     READ -- data_valid=0 --> SORT (or CALC if n<=1)
    //     SORT -- done ----------> CALC
    //
    // SORT is a multi-cycle insertion-sort sub-FSM driven by (i_idx,j_idx,key);
    // one compare/shift happens per clock, so n=32 worst-case (reverse-sorted)
    // takes sum_{i=1..n-1}(i+1) = 527 cycles, best-case (sorted) takes n-1.
    // ------------------------------------------------------------------
    localparam IDLE = 3'd0;
    localparam READ = 3'd1;
    localparam SORT = 3'd2;
    localparam CALC = 3'd3;

    reg  [2:0] state;
    reg  [5:0] n;          // count of stored elements, 0..32
    reg  [5:0] i_idx;      // insertion-sort outer index
    reg  [5:0] j_idx;      // insertion-sort inner index
    reg [15:0] key;        // value currently being inserted
    reg [15:0] s [0:31];
    reg [15:0] median_reg;
    reg        valid_reg;

    assign median = median_reg;
    assign valid  = valid_reg;

    // 5-bit index helpers, sized to match the s[] address.
    wire [4:0] j_prev = j_idx[4:0] - 5'd1;
    wire [4:0] i_next = i_idx[4:0] + 5'd1;

    // Combinational median: odd n -> s[n/2], even n -> avg of two middles.
    // 17-bit add prevents losing the top bit when both middles are 16'hFFFF.
    wire [4:0]  mid_hi    = n[5:1];
    wire [4:0]  mid_lo    = mid_hi - 5'd1;
    /* verilator lint_off UNUSEDSIGNAL */
    // avg_sum[0] is the divide-by-2 remainder we intentionally discard.
    wire [16:0] avg_sum   = {1'b0, s[mid_lo]} + {1'b0, s[mid_hi]};
    /* verilator lint_on UNUSEDSIGNAL */
    wire [15:0] median_cb = n[0] ? s[mid_hi] : avg_sum[16:1];

    always @(posedge clk) begin
        if (reset) begin
            state      <= IDLE;
            n          <= 6'd0;
            i_idx      <= 6'd0;
            j_idx      <= 6'd0;
            key        <= 16'd0;
            median_reg <= 16'd0;
            valid_reg  <= 1'b0;
        end
        else begin
            valid_reg <= 1'b0;  // default; CALC re-asserts for 1 cycle.
            case (state)
                // ------------------------------------------------------
                IDLE: begin
                    if (data_valid) begin
                        s[0]  <= seq;
                        n     <= 6'd1;
                        state <= READ;
                    end
                end

                // ------------------------------------------------------
                READ: begin
                    if (data_valid) begin
                        // Guard the index when n would otherwise overflow
                        // the 32-entry array. Spec caps the sequence at 32.
                        if (n < 6'd32) begin
                            s[n[4:0]] <= seq;
                            n         <= n + 6'd1;
                        end
                    end
                    else if (n <= 6'd1) begin
                        // 0 or 1 elements: nothing to sort.
                        state <= CALC;
                    end
                    else begin
                        // Kick off insertion sort: capture the first key
                        // (s[1]) and enter SORT on the next edge.
                        i_idx <= 6'd1;
                        j_idx <= 6'd1;
                        key   <= s[1];
                        state <= SORT;
                    end
                end

                // ------------------------------------------------------
                SORT: begin
                    if (j_idx > 6'd0 && s[j_prev] > key) begin
                        // Inner loop: shift s[j-1] up into s[j], j <- j-1.
                        s[j_idx[4:0]] <= s[j_prev];
                        j_idx         <= j_idx - 6'd1;
                    end
                    else begin
                        // Place key at its final sorted position s[j].
                        s[j_idx[4:0]] <= key;
                        if (i_idx + 6'd1 < n) begin
                            // Advance outer index and pre-load next key.
                            // Reading s[i_next] is safe: non-blocking read
                            // sees the pre-write value, and j_idx<=i_idx so
                            // the slot we just wrote is not i_next.
                            i_idx <= i_idx + 6'd1;
                            j_idx <= i_idx + 6'd1;
                            key   <= s[i_next];
                        end
                        else begin
                            state <= CALC;
                        end
                    end
                end

                // ------------------------------------------------------
                CALC: begin
                    median_reg <= median_cb;
                    valid_reg  <= 1'b1;
                    n          <= 6'd0;
                    state      <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
