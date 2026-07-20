`timescale 1ns/1ps
//
// LOCAL TEST ONLY -- do NOT submit. Saturation stress: all inputs = +32767.
// Kernel sum = 4+13-3+7-12 = 9, so every output = 32767*9 = 294903, which
// must saturate to SAT_MAX = +32767.
//
module sram #(parameter DATA_WIDTH = 16, ADDR_WIDTH = 5)
 (input clk,
  input en,
  input we,
  input  [ADDR_WIDTH-1 : 0] addr,
  input  [DATA_WIDTH-1 : 0] data_i,
  output reg [DATA_WIDTH-1 : 0] data_o);

  localparam RAM_SIZE = 2**ADDR_WIDTH;
  reg [DATA_WIDTH-1 : 0] RAM [0 : RAM_SIZE-1];

  integer k;
  initial begin
    for (k = 0; k < RAM_SIZE; k = k + 1) RAM[k] = 16'd0;
    for (k = 0; k < 16;       k = k + 1) RAM[k] = 16'sd32767;
  end

  always @(posedge clk) begin
    if (en & we) data_o <= data_i;
    else         data_o <= RAM[addr];
  end

  always @(posedge clk) begin
    if (en & we) RAM[addr] <= data_i;
  end
endmodule
