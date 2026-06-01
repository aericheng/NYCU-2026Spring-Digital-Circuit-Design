`timescale 1ns/1ps
//
// LOCAL TEST ONLY -- do NOT submit.
//
// Self-checking testbench (mem_conv_tb in the spec block diagram). It wires
// conv <-> sram exactly as the diagram shows (conv.data_o -> sram.data_i,
// sram.data_o -> conv.data_i), generates clk/reset, pulses start, watches
// done every cycle, and then checks RAM[16..31].
//
// The expected values are computed here from whatever the SRAM was loaded
// with, using full-precision integer math + the spec saturation, so the same
// testbench validates the spec data and the saturation stress data.
//
module mem_conv_tb;

  localparam DW = 16;
  localparam AW = 5;

  reg              clk, reset, start;
  wire             done, en, we;
  wire [AW-1:0]    addr;
  wire [DW-1:0]    conv2sram;   // conv.data_o -> sram.data_i
  wire [DW-1:0]    sram2conv;   // sram.data_o -> conv.data_i

  conv #(.DATA_WIDTH(DW), .ADDR_WIDTH(AW)) u_conv (
    .clk(clk), .reset(reset), .start(start),
    .done(done), .en(en), .we(we), .addr(addr),
    .data_i(sram2conv), .data_o(conv2sram));

  sram #(.DATA_WIDTH(DW), .ADDR_WIDTH(AW)) u_sram (
    .clk(clk), .en(en), .we(we), .addr(addr),
    .data_i(conv2sram), .data_o(sram2conv));

  // clock
  initial clk = 1'b0;
  always #5 clk = ~clk;

  integer i, errors, cyc;
  reg signed [31:0] x [0:15];
  reg signed [31:0] yacc;
  reg signed [31:0] yexp [0:15];   // expected RAM[16..15+i]
  reg signed [DW-1:0] got;

  // full-precision kernel, K_UP[0..4] = {-12,7,-3,13,4}
  function signed [31:0] sat16;
    input signed [31:0] v;
    begin
      if (v > 32767)        sat16 = 32'sd32767;
      else if (v < -32768)  sat16 = -32'sd32768;
      else                  sat16 = v;
    end
  endfunction

  initial begin
    errors = 0;
    reset  = 1'b1;
    start  = 1'b0;

    @(negedge clk);
    @(negedge clk);

    // Snapshot input sequence and build the reference output.
    for (i = 0; i < 16; i = i + 1)
      x[i] = $signed(u_sram.RAM[i]);

    for (i = 0; i < 16; i = i + 1) yexp[i] = 32'sd0;     // 16,17,30,31 -> 0
    for (i = 0; i < 12; i = i + 1) begin
      // Eq.1 (flipped): X[i]*K[4] + X[i+1]*K[3] + X[i+2]*K[2]
      //                + X[i+3]*K[1] + X[i+4]*K[0]
      yacc = x[i]*4 + x[i+1]*13 + x[i+2]*(-3) + x[i+3]*7 + x[i+4]*(-12);
      yexp[i+2] = sat16(yacc);     // stored at RAM[18+i]
    end

    reset = 1'b0;
    @(negedge clk);
    start = 1'b1;
    @(negedge clk);
    start = 1'b0;

    // Watch done every clock cycle.
    cyc = 0;
    while (done !== 1'b1 && cyc < 1000) begin
      @(posedge clk);
      cyc = cyc + 1;
    end
    if (done !== 1'b1) begin
      $display("ERROR: done never asserted (timeout)");
      $finish;
    end
    $display("done asserted after %0d cycles from start", cyc);

    // RAM[31] is committed on the same edge done rises; sample now.
    #1;
    for (i = 0; i < 16; i = i + 1) begin
      got = u_sram.RAM[16+i];
      if (got !== yexp[i][DW-1:0]) begin
        $display("FAIL: RAM[%0d] = %0d, expected %0d", 16+i, got, yexp[i]);
        errors = errors + 1;
      end
      else begin
        $display("ok:   RAM[%0d] = %0d", 16+i, got);
      end
    end

    if (errors == 0)
      $display("=== ALL CHECKS PASSED ===");
    else
      $display("=== %0d CHECK(S) FAILED ===", errors);

    $finish;
  end

  // global safety timeout
  initial begin
    #200000;
    $display("GLOBAL TIMEOUT");
    $finish;
  end

endmodule
