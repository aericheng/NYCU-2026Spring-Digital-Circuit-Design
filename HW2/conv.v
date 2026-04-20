`timescale 1ns/1ps

module conv #(parameter NUM_VALS = 8, WIDTH = 4) (
    input  wire [NUM_VALS*WIDTH-1:0]       X,
    input  wire [WIDTH*5-1:0]              K,
    output reg  [(NUM_VALS-4)*(2*WIDTH)-1:0] Y
);

localparam NUM_OUT = NUM_VALS - 4;
localparam OWIDTH  = 2 * WIDTH;
localparam AWIDTH  = OWIDTH + 3; // extra 3 bits to accumulate 5 products safely

// ----------------------------------------------------------------
// Unpack packed inputs into 1-D signed arrays (MSB = element 0)
// ----------------------------------------------------------------
wire signed [WIDTH-1:0] x_up [0:NUM_VALS-1];
wire signed [WIDTH-1:0] k_up [0:4];

genvar g;
generate
    for (g = 0; g < NUM_VALS; g = g + 1) begin : unpack_x
        assign x_up[g] = X[(NUM_VALS-1-g)*WIDTH +: WIDTH];
    end
    for (g = 0; g < 5; g = g + 1) begin : unpack_k
        assign k_up[g] = K[(4-g)*WIDTH +: WIDTH];
    end
endgenerate

// ----------------------------------------------------------------
// Saturation bounds as AWIDTH-bit signed constants
//   SAT_MAX =  2^(OWIDTH-1) - 1  =>  0...0  1...1  (OWIDTH-1 ones)
//   SAT_MIN = -2^(OWIDTH-1)      =>  1...1  0...0  (OWIDTH-1 zeros)
// ----------------------------------------------------------------
localparam signed [AWIDTH-1:0] SAT_MAX =
    {{(AWIDTH-OWIDTH+1){1'b0}}, {(OWIDTH-1){1'b1}}};
localparam signed [AWIDTH-1:0] SAT_MIN =
    {{(AWIDTH-OWIDTH+1){1'b1}}, {(OWIDTH-1){1'b0}}};

// ----------------------------------------------------------------
// Convolution  Y[i] = sum_{j=0}^{4}  X[i+j] * K[4-j]   (Eq.1)
// Explicit sign-extension used throughout to avoid width warnings.
// ----------------------------------------------------------------
integer i, j;
reg signed [AWIDTH-1:0] acc, xi, kj;

always @(*) begin
    for (i = 0; i < NUM_OUT; i = i + 1) begin
        acc = {AWIDTH{1'b0}};
        for (j = 0; j < 5; j = j + 1) begin
            // Sign-extend WIDTH-bit operands to AWIDTH bits explicitly
            xi  = {{(AWIDTH-WIDTH){x_up[i+j][WIDTH-1]}}, x_up[i+j]};
            kj  = {{(AWIDTH-WIDTH){k_up[4-j][WIDTH-1]}}, k_up[4-j]};
            acc = acc + xi * kj;
        end
        // Saturation: clamp acc to 2n-bit signed range
        if (acc > SAT_MAX)
            Y[(NUM_OUT-1-i)*OWIDTH +: OWIDTH] = SAT_MAX[OWIDTH-1:0];
        else if (acc < SAT_MIN)
            Y[(NUM_OUT-1-i)*OWIDTH +: OWIDTH] = SAT_MIN[OWIDTH-1:0];
        else
            Y[(NUM_OUT-1-i)*OWIDTH +: OWIDTH] = acc[OWIDTH-1:0];
    end
end

endmodule
