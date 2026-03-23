`timescale 1ns/1ps

module bcd_calc(
    input op,
    input [15:0] A,
    input [15:0] B,
    output reg err,
    output reg [15:0] C
);

    wire [3:0] a3 = A[15:12], a2 = A[11:8], a1 = A[7:4], a0 = A[3:0];
    wire [3:0] b3 = B[15:12], b2 = B[11:8], b1 = B[7:4], b0 = B[3:0];

    wire invalid = (a3 > 9) || (a2 > 9) || (a1 > 9) || (a0 > 9) ||
                   (b3 > 9) || (b2 > 9) || (b1 > 9) || (b0 > 9);

    wire [15:0] val_a = {12'b0, a3} * 1000 + {12'b0, a2} * 100 + {12'b0, a1} * 10 + {12'b0, a0};
    wire [15:0] val_b = {12'b0, b3} * 1000 + {12'b0, b2} * 100 + {12'b0, b1} * 10 + {12'b0, b0};

    always @(*) begin
        if (invalid) begin
            err = 1;
            C = 16'hCCCC;
        end else begin
            err = 0;
            if (op == 0)
                C = val_a + val_b;
            else
                C = val_a - val_b;
        end
    end

endmodule
