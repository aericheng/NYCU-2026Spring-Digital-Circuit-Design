`timescale 1ns/1ps

module conv #(parameter NUM_VALS = 8, WIDTH = 4) (
    input wire [NUM_VALS*WIDTH-1:0] X,
    input wire [WIDTH*5-1:0] K,
    output reg [(NUM_VALS-4)*(2*WIDTH)-1:0] Y
);

localparam NUM_OUT = NUM_VALS - 4;
localparam OWIDTH  = 2 * WIDTH;
localparam AWIDTH  = 2 * WIDTH + 3; // extra bits for accumulation of 5 products

// Unpack X into signed array: x_up[0] is the first (MSB) element
wire signed [WIDTH-1:0] x_up [0:NUM_VALS-1];
wire signed [WIDTH-1:0] k_up [0:4];

genvar g;
generate
    for (g = 0; g < NUM_VALS; g = g + 1) begin : unpack_x
        assign x_up[g] = X[(NUM_VALS-1-g)*WIDTH +: WIDTH];
    end
    for (g = 0; g < 5; g = g + 1) begin : unpack_k
        assign k_up[g] = K[(5-1-g)*WIDTH +: WIDTH];
    end
endgenerate

// Saturation limits for 2n-bit signed output
localparam signed [AWIDTH-1:0] SAT_MAX =  (1 << (OWIDTH - 1)) - 1;
localparam signed [AWIDTH-1:0] SAT_MIN = -(1 << (OWIDTH - 1));

integer i, j;
reg signed [AWIDTH-1:0] acc, xi, kj;

always @(*) begin
    for (i = 0; i < NUM_OUT; i = i + 1) begin
        acc = 0;
        // Y_UP[i] = sum_{j=0}^{4} X_UP[i+j] * K_UP[4-j]   (Eq.1 expanded)
        for (j = 0; j < 5; j = j + 1) begin
            xi = x_up[i + j];   // sign-extend to AWIDTH
            kj = k_up[4 - j];   // sign-extend to AWIDTH
            acc = acc + xi * kj;
        end
        // Saturation
        if (acc > SAT_MAX)
            Y[(NUM_OUT-1-i)*OWIDTH +: OWIDTH] = SAT_MAX[OWIDTH-1:0];
        else if (acc < SAT_MIN)
            Y[(NUM_OUT-1-i)*OWIDTH +: OWIDTH] = SAT_MIN[OWIDTH-1:0];
        else
            Y[(NUM_OUT-1-i)*OWIDTH +: OWIDTH] = acc[OWIDTH-1:0];
    end
end

endmodule
