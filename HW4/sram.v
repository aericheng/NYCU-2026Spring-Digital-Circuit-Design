`timescale 1ns / 1ps // Define time tick unit.
//
// This module implements an 16-bit synchronous SRAM device with
// 32 memory cells. Note that the memory device can be read at
// anytime, but only writable when 'we' is set to 1.
//

module sram
#(parameter DATA_WIDTH = 16, ADDR_WIDTH = 5)
 (input clk,
  input en, // Enable the memory device.
  input we, // we == 1 for write operation.
  input  [ADDR_WIDTH-1 : 0] addr,
  input  [DATA_WIDTH-1 : 0] data_i,
  output reg [DATA_WIDTH-1 : 0] data_o);

localparam RAM_SIZE = 2**ADDR_WIDTH;

// Declareation of the memory cells
reg [DATA_WIDTH-1 : 0] RAM [RAM_SIZE-1 : 0];

// ------------------------------------
// RAM cell initialization
// ------------------------------------
// The sequence of 16 input data.
initial begin
    RAM[ 0] = 16'd34;
    RAM[ 1] = -16'd215;
    RAM[ 2] = 16'd122;
    RAM[ 3] = 16'd17;
    RAM[ 4] = -16'd77;
    RAM[ 5] = 16'd67;
    RAM[ 6] = 16'd63;
    RAM[ 7] = 16'd194;
    RAM[ 8] = -16'd139;
    RAM[ 9] = 16'd24;
    RAM[10] = 16'd71;
    RAM[11] = 16'd244;
    RAM[12] = -16'd246;
    RAM[13] = -16'd40;
    RAM[14] = 16'd247;
    RAM[15] = 16'd66;

    // RAM[16] ~ RAM[31] should stores the output value
end

// ----------------------------------------------
//  RAM data output port.
//  This implements a synchronous read port. For
//  asynchonous (combinational) read port, you should
//  use "assign data_o = (en & we)? data_i : RAM[addr];"
// ----------------------------------------------
always@(posedge clk)
begin
  if (en & we)
    data_o <= data_i;
  else
    data_o <= RAM[addr];
end

// -------------------------------------------------
//  RAM data input port (only for write operations)
//  The write port shall always be synchronous so
//  that a feedback write operation will not cause
//  an unstatble state.
// -------------------------------------------------
always@(posedge clk)
begin
  if (en & we)
    RAM[addr] <= data_i;
end

endmodule

