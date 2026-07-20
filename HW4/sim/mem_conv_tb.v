`timescale 1ns/1ps
//
// mem_conv_tb.v  --  LOCAL self-checking testbench for HW#4 conv.v.
//   *** LOCAL TEST ONLY -- DO NOT SUBMIT. Upload only conv.v to E3. ***
//
// This is the "mem_conv_tb" block from the spec block diagram. It instantiates
// BOTH conv and sram and wires them exactly as the diagram shows:
//       conv.data_o -> sram.data_i ,   sram.data_o -> conv.data_i
// then it drives clk/reset/start, watches done every clock cycle, and finally
// checks the output region RAM[16..31].
//
// The golden answer is computed HERE in full 32-bit precision -- independent of
// conv's internal datapath widths -- directly from whatever the SRAM was
// initialised with. Because the expected values are derived from the live SRAM
// contents, the SAME testbench validates the default input data AND the
// saturation-stress SRAMs (all +32767 / all -32768).
//
// Convolution = HW#2 Eq.1 (FLIPPED kernel, true convolution, not correlation):
//     Y[i] = sum_{j=0..4} X[i+j] * K[4-j]
//          = X[i]*K[4] + X[i+1]*K[3] + X[i+2]*K[2] + X[i+3]*K[1] + X[i+4]*K[0]
// with fixed kernel K[0..4] = {-12, 7, -3, 13, 4}. The 12 results Y[0..11] are
// written to RAM[18..29]; RAM[16],[17],[30],[31] are zero.
//
module mem_conv_tb;

  // Match the conv/sram defaults.
  localparam integer DW = 16;   // DATA_WIDTH
  localparam integer AW = 5;    // ADDR_WIDTH

  // Fixed 1x5 kernel weights, as 32-bit signed for the golden model.
  localparam signed [31:0] K0 = -32'sd12,   // multiplies X[i+4]
                           K1 =  32'sd7,     // multiplies X[i+3]
                           K2 = -32'sd3,     // multiplies X[i+2]
                           K3 =  32'sd13,    // multiplies X[i+1]
                           K4 =  32'sd4;     // multiplies X[i]

  // ------------------------------------------------------------------
  // DUT interconnect
  // ------------------------------------------------------------------
  reg            clk, reset, start;
  wire           done, en, we;
  wire [AW-1:0]  addr;
  wire [DW-1:0]  c2s;   // conv.data_o -> sram.data_i
  wire [DW-1:0]  s2c;   // sram.data_o -> conv.data_i

  conv #(.DATA_WIDTH(DW), .ADDR_WIDTH(AW)) u_conv (
    .clk(clk), .reset(reset), .start(start),
    .done(done), .en(en), .we(we), .addr(addr),
    .data_i(s2c), .data_o(c2s));

  sram #(.DATA_WIDTH(DW), .ADDR_WIDTH(AW)) u_sram (
    .clk(clk), .en(en), .we(we), .addr(addr),
    .data_i(c2s), .data_o(s2c));

  // ------------------------------------------------------------------
  // Clock: 10 ns period.
  // ------------------------------------------------------------------
  initial clk = 1'b0;
  always #5 clk = ~clk;

  // ------------------------------------------------------------------
  // Golden model.
  // ------------------------------------------------------------------
  integer i, errors, cyc;
  reg signed [31:0] x    [0:15];   // snapshot of inputs RAM[0..15]
  reg signed [31:0] acc;
  reg signed [31:0] yexp [0:15];   // expected RAM[16+i], i = 0..15

  // Saturate a 32-bit signed value into the signed DW-bit range.
  function signed [DW-1:0] sat;
    input signed [31:0] v;
    begin
      if      (v >  32767) sat =  16'sd32767;
      else if (v < -32768) sat = -16'sd32768;
      else                 sat =  v[DW-1:0];
    end
  endfunction

  reg signed [DW-1:0] got, exp;

  initial begin
    errors = 0;
    reset  = 1'b1;
    start  = 1'b0;

    // Hold reset across a couple of edges.
    @(negedge clk);
    @(negedge clk);

    // Snapshot the input sequence and build the golden output sequence.
    for (i = 0; i < 16; i = i + 1)
      x[i] = $signed(u_sram.RAM[i]);

    for (i = 0; i < 16; i = i + 1) yexp[i] = 32'sd0;        // 16,17,30,31 -> 0
    for (i = 0; i < 12; i = i + 1) begin
      acc        = x[i]*K4 + x[i+1]*K3 + x[i+2]*K2 + x[i+3]*K1 + x[i+4]*K0;
      yexp[i+2]  = sat(acc);                                // -> RAM[18+i]
    end

    // Release reset, then pulse start for exactly one clock cycle.
    @(negedge clk); reset = 1'b0;
    @(negedge clk); start = 1'b1;
    @(negedge clk); start = 1'b0;

    // Watch done every clock cycle, with a cycle-count guard.
    cyc = 0;
    while (done !== 1'b1 && cyc < 1000) begin
      @(posedge clk);
      cyc = cyc + 1;
    end
    if (done !== 1'b1) begin
      $display("ERROR: done never asserted (timeout after %0d cycles).", cyc);
      $finish;
    end
    $display("done asserted %0d cycles after start.", cyc);

    // RAM[31] commits on the same edge done rises; sample just after it.
    #1;
    for (i = 0; i < 16; i = i + 1) begin
      got = u_sram.RAM[16+i];
      exp = yexp[i][DW-1:0];
      if (got !== exp) begin
        $display("FAIL: RAM[%0d] = %0d, expected %0d", 16+i, got, exp);
        errors = errors + 1;
      end
      else begin
        $display("ok  : RAM[%0d] = %0d", 16+i, got);
      end
    end

    if (errors == 0)
      $display("=== ALL CHECKS PASSED ===");
    else
      $display("=== %0d CHECK(S) FAILED ===", errors);

    $finish;
  end

  // Global safety timeout, in case done never fires.
  initial begin
    #200000;
    $display("GLOBAL TIMEOUT -- simulation did not finish.");
    $finish;
  end

endmodule
