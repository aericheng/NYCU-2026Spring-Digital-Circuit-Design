`timescale 1ns/1ps // set simulation time unit and jitter

module hw3_tb;

localparam SEQ_SIZE = 7;

// System signals
reg clk = 0;
reg reset = 0;
reg start = 0;

// test patterns
reg  [15:0] seq_in[32]; // Sequence can have up to 32 elements.
reg  [15:0] true_median;
reg  data_valid;

wire valid;
wire [15:0] median;

reg  [15:0] seq;
reg  [ 4:0] counter;

integer idx;

// Instantiate the Unit Under Test (UUT)
find_median uut (.clk(clk), .reset(reset),
            .seq(seq), .data_valid(data_valid),
            .median(median), .valid(valid));

// Verilog does not allow you to initialize an unpacked array using
// seq_in = { ... }, so we have to use an ugly inital-block to do it.
// System Verilog, on the other hand, allows you to initialize unpacked array.
initial begin
  seq_in[0] = 16'd123;
  seq_in[1] = 16'd17;
  seq_in[2] = 16'd22;
  seq_in[3] = 16'd68;
  seq_in[4] = 16'd117;
  seq_in[5] = 16'd49;
  seq_in[6] = 16'd8;

  true_median = 16'd49;
end

// -----------------------------------------------------------
//  The main function of this testbench.
//
initial begin
  // Setup the signal dump file.
  $dumpfile("hw3_tb.vcd"); // Set the name of the dump file.
  $dumpvars;                 // Save all signals to the dump file.

  // Print the input sequence.
  $write("\nThe sequence is: ");
  for (idx = 0; idx < SEQ_SIZE; idx++) begin
        $write("%d", seq_in[idx]);
        if (idx != SEQ_SIZE - 1) $write(",");
  end
  $display(".");

  // Begin activating the input data.
  @(negedge reset)
  @(posedge clk)
  @(negedge clk)
  start = 1;

  // Wait for the solution to arrive.
  @(posedge valid)
  $display("median =%d, the solotion is%s!\n", median,
    (median == true_median)? "correct" : "incorrect");

  @(posedge clk)
  @(posedge clk)
  $finish; // End the simulation.
end

// -----------------------------------------------------------
//  Data generator
//
always@(posedge clk) begin
  if (reset) begin
    seq <= 0;
    counter <= 0;
    data_valid <= 0;
  end
  else if (start && counter < SEQ_SIZE) begin
    seq <= seq_in[counter];
    data_valid <= 1;
    counter <= counter + 1;
  end
  else begin
    seq <= 16'd0;
    data_valid <= 0;
    counter <= counter;
  end
end

// -----------------------------------------------------------
//  Clock generator
//
always #5
    clk <= !clk;

// -----------------------------------------------------------
//  Reset generator
//
initial begin
  @ (posedge clk);
  @ (negedge clk);
  reset = 1;
  @ (negedge clk);
  reset = 0;
end

endmodule

