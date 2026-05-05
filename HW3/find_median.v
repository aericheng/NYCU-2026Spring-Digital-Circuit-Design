module find_median(input clk,
                   input reset,
                   input [15:0] seq,
                   input data_valid,
                   output [15:0] median,
                   output valid);

    // Two-state FSM. Insertion-on-the-fly keeps s[] sorted, so SORT/CALC
    // collapse into the READ -> IDLE transition: median is registered on
    // the same edge that observes data_valid going low.
    localparam IDLE = 1'b0;
    localparam READ = 1'b1;

    reg        state;
    reg  [5:0] n;
    reg [15:0] s [0:31];
    reg [15:0] median_reg;
    reg        valid_reg;

    assign median = median_reg;
    assign valid  = valid_reg;

    // ------------------------------------------------------------------
    // Combinational parallel insertion of `seq` into the sorted array.
    // shift_mask is monotonic (0...0 1...1) because s[] is sorted.
    // ------------------------------------------------------------------
    reg [31:0] shift_mask;
    reg [15:0] s_next [0:31];
    integer ci;

    always @(*) begin
        for (ci = 0; ci < 32; ci = ci + 1)
            shift_mask[ci] = (ci < n) && (seq < s[ci]);

        s_next[0] = (n == 6'd0 || shift_mask[0]) ? seq : s[0];
        for (ci = 1; ci < 32; ci = ci + 1) begin
            if (ci > n)
                s_next[ci] = s[ci];
            else if (shift_mask[ci-1])
                s_next[ci] = s[ci-1];
            else if (shift_mask[ci] || ci == n)
                s_next[ci] = seq;
            else
                s_next[ci] = s[ci];
        end
    end

    // ------------------------------------------------------------------
    // Combinational median: odd n -> s[n/2], even n -> avg of two middles.
    // ------------------------------------------------------------------
    wire  [4:0] mid_hi    = n[5:1];
    wire  [4:0] mid_lo    = mid_hi - 5'd1;
    wire [16:0] avg_sum   = {1'b0, s[mid_lo]} + {1'b0, s[mid_hi]};
    wire [15:0] median_cb = n[0] ? s[mid_hi] : avg_sum[16:1];

    // ------------------------------------------------------------------
    // Top-level FSM.
    // ------------------------------------------------------------------
    integer si;
    always @(posedge clk) begin
        if (reset) begin
            state      <= IDLE;
            n          <= 6'd0;
            valid_reg  <= 1'b0;
            median_reg <= 16'd0;
        end
        else begin
            valid_reg <= 1'b0;
            case (state)
                IDLE: begin
                    if (data_valid) begin
                        s[0]  <= seq;
                        n     <= 6'd1;
                        state <= READ;
                    end
                end
                READ: begin
                    if (data_valid) begin
                        for (si = 0; si < 32; si = si + 1)
                            s[si] <= s_next[si];
                        n <= n + 6'd1;
                    end
                    else begin
                        median_reg <= median_cb;
                        valid_reg  <= 1'b1;
                        n          <= 6'd0;
                        state      <= IDLE;
                    end
                end
            endcase
        end
    end

endmodule
