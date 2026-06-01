`timescale 1ns/1ps
//
// LOCAL TEST ONLY -- do NOT submit. Stricter SRAM interpretation: reads are
// gated on en (the device does nothing when en=0, returning X). Used to prove
// conv.v does not rely on the provided model's "read regardless of en" quirk.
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
    RAM[ 0] =  16'sd34;  RAM[ 1] = -16'sd215; RAM[ 2] =  16'sd122; RAM[ 3] =  16'sd17;
    RAM[ 4] = -16'sd77;  RAM[ 5] =  16'sd67;  RAM[ 6] =  16'sd63;  RAM[ 7] =  16'sd194;
    RAM[ 8] = -16'sd139; RAM[ 9] =  16'sd24;  RAM[10] =  16'sd71;  RAM[11] =  16'sd244;
    RAM[12] = -16'sd246; RAM[13] = -16'sd40;  RAM[14] =  16'sd247; RAM[15] =  16'sd66;
  end

  always @(posedge clk) begin
    if (en & we)      data_o <= data_i;       // write echo
    else if (en)      data_o <= RAM[addr];    // read ONLY when enabled
    else              data_o <= {DATA_WIDTH{1'bx}};  // disabled -> garbage
  end

  always @(posedge clk) begin
    if (en & we) RAM[addr] <= data_i;
  end
endmodule
