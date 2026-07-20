`timescale 1ns/1ps
//
// Verilog HW#4: Convolution of data in memory.
//
// A synchronous sequential circuit that:
//   1. reads sixteen signed integers from RAM[0..15] of an external SRAM,
//   2. convolves them with the fixed 1x5 kernel K_UP = {-12, 7, -3, 13, 4}
//      using the HW#2 convolution definition (Eq.1, flipped kernel:
//          Y[i] = sum_{j=0..4} X[i+j] * K_UP[4-j]),
//   3. saturates each result into the signed DATA_WIDTH range, and
//   4. writes the twelve outputs back to RAM[18..29], storing zeros in
//      RAM[16], RAM[17], RAM[30] and RAM[31].
//
// The SRAM read port is synchronous (one-cycle read latency): the data for
// an address issued on cycle T appears on data_i on cycle T+1.
//
module conv #(parameter DATA_WIDTH = 16, ADDR_WIDTH = 5)
 (input  clk,
  input  reset,
  input  start,
  output done,
  output en,
  output we,
  output [ADDR_WIDTH-1 : 0] addr,
  input  [DATA_WIDTH-1 : 0] data_i,
  output [DATA_WIDTH-1 : 0] data_o);

  // ------------------------------------------------------------------
  // Accumulator width. A single product is |X|*|K| < 2^(DATA_WIDTH+4);
  // summing five of them still fits with margin in DATA_WIDTH+8 bits,
  // so the exact value is held before the saturation test.
  // ------------------------------------------------------------------
  localparam integer AW = DATA_WIDTH + 8;

  // FSM states
  localparam [1:0] IDLE  = 2'd0,
                   READ  = 2'd1,
                   WRITE = 2'd2;

  // ------------------------------------------------------------------
  // Kernel weights K_UP[0..4] = {-12, 7, -3, 13, 4} as 8-bit signed
  // constants, then explicitly sign-extended to the accumulator width.
  // ------------------------------------------------------------------
  localparam signed [7:0] KW0 = -8'sd12;
  localparam signed [7:0] KW1 =  8'sd7;
  localparam signed [7:0] KW2 = -8'sd3;
  localparam signed [7:0] KW3 =  8'sd13;
  localparam signed [7:0] KW4 =  8'sd4;

  localparam signed [AW-1:0] KE0 = {{(AW-8){KW0[7]}}, KW0};
  localparam signed [AW-1:0] KE1 = {{(AW-8){KW1[7]}}, KW1};
  localparam signed [AW-1:0] KE2 = {{(AW-8){KW2[7]}}, KW2};
  localparam signed [AW-1:0] KE3 = {{(AW-8){KW3[7]}}, KW3};
  localparam signed [AW-1:0] KE4 = {{(AW-8){KW4[7]}}, KW4};

  // ------------------------------------------------------------------
  // Saturation bounds for signed DATA_WIDTH numbers, as AW-bit signed:
  //   SAT_MAX =  2^(DATA_WIDTH-1) - 1  =  0..0 1..1  (DATA_WIDTH-1 ones)
  //   SAT_MIN = -2^(DATA_WIDTH-1)      =  1..1 0..0  (DATA_WIDTH-1 zeros)
  // ------------------------------------------------------------------
  localparam signed [AW-1:0] SAT_MAX =
      {{(AW-DATA_WIDTH+1){1'b0}}, {(DATA_WIDTH-1){1'b1}}};
  localparam signed [AW-1:0] SAT_MIN =
      {{(AW-DATA_WIDTH+1){1'b1}}, {(DATA_WIDTH-1){1'b0}}};

  // ------------------------------------------------------------------
  // State + datapath registers
  // ------------------------------------------------------------------
  reg [1:0]            state;
  reg [5:0]            issue;   // next read address to issue (0..16)
  reg [5:0]            cap;     // next input slot to capture  (0..16)
  reg                  cap_en;  // read-capture pipeline primed
  reg [5:0]            wi;      // write index over RAM[16..31] (0..16)

  reg [DATA_WIDTH-1:0] mem [0:15];   // captured input sequence X[0..15]

  reg                  en_r, we_r, done_r;
  reg [ADDR_WIDTH-1:0] addr_r;
  reg [DATA_WIDTH-1:0] data_o_r;

  assign en     = en_r;
  assign we     = we_r;
  assign done   = done_r;
  assign addr   = addr_r;
  assign data_o = data_o_r;

  // ------------------------------------------------------------------
  // Combinational convolution + saturation for the current write index.
  // For wi in [2..13] the value is Y[wi-2]; otherwise it is zero, which
  // covers the RAM[16],[17],[30],[31] zero cells automatically.
  // ------------------------------------------------------------------
  reg signed [AW-1:0]  acc, xi;
  reg [3:0]            i0, i1, i2, i3, i4;
  reg [DATA_WIDTH-1:0] wval;

  always @(*) begin
    // Window indices X[oi..oi+4] where oi = wi-2.
    i0 = wi[3:0] - 4'd2;
    i1 = wi[3:0] - 4'd1;
    i2 = wi[3:0];
    i3 = wi[3:0] + 4'd1;
    i4 = wi[3:0] + 4'd2;

    acc = {AW{1'b0}};
    xi  = {AW{1'b0}};

    if (wi >= 6'd2 && wi <= 6'd13) begin
      // Eq.1 (flipped kernel): X[oi]*K_UP[4] + ... + X[oi+4]*K_UP[0].
      // Each operand is sign-extended to AW bits and kept signed so the
      // products and the running sum stay at AW bits (no width warnings).
      xi = {{(AW-DATA_WIDTH){mem[i0][DATA_WIDTH-1]}}, mem[i0]}; acc = acc + xi * KE4;
      xi = {{(AW-DATA_WIDTH){mem[i1][DATA_WIDTH-1]}}, mem[i1]}; acc = acc + xi * KE3;
      xi = {{(AW-DATA_WIDTH){mem[i2][DATA_WIDTH-1]}}, mem[i2]}; acc = acc + xi * KE2;
      xi = {{(AW-DATA_WIDTH){mem[i3][DATA_WIDTH-1]}}, mem[i3]}; acc = acc + xi * KE1;
      xi = {{(AW-DATA_WIDTH){mem[i4][DATA_WIDTH-1]}}, mem[i4]}; acc = acc + xi * KE0;
    end

    if (acc > SAT_MAX)
      wval = SAT_MAX[DATA_WIDTH-1:0];
    else if (acc < SAT_MIN)
      wval = SAT_MIN[DATA_WIDTH-1:0];
    else
      wval = acc[DATA_WIDTH-1:0];
  end

  integer bi;

  always @(posedge clk) begin
    if (reset) begin
      state    <= IDLE;
      issue    <= 6'd0;
      cap      <= 6'd0;
      cap_en   <= 1'b0;
      wi       <= 6'd0;
      en_r     <= 1'b0;
      we_r     <= 1'b0;
      done_r   <= 1'b0;
      addr_r   <= {ADDR_WIDTH{1'b0}};
      data_o_r <= {DATA_WIDTH{1'b0}};
      for (bi = 0; bi < 16; bi = bi + 1)
        mem[bi] <= {DATA_WIDTH{1'b0}};
    end
    else begin
      done_r <= 1'b0;  // default: done is a one-cycle pulse

      case (state)
        // ----------------------------------------------------------
        IDLE: begin
          en_r <= 1'b0;
          we_r <= 1'b0;
          if (start) begin
            // Issue the first read address (0) and arm the pipeline.
            state  <= READ;
            en_r   <= 1'b1;
            we_r   <= 1'b0;
            addr_r <= {ADDR_WIDTH{1'b0}};
            issue  <= 6'd1;
            cap    <= 6'd0;
            cap_en <= 1'b0;
          end
        end

        // ----------------------------------------------------------
        // Stream read addresses 0..15. The SRAM read latency is one
        // cycle, so captured data lags the issued address by one cycle;
        // cap_en delays the first capture until valid data has arrived.
        READ: begin
          if (issue <= 6'd15) begin
            addr_r <= issue[ADDR_WIDTH-1:0];
            issue  <= issue + 6'd1;
          end

          cap_en <= 1'b1;
          if (cap_en) begin
            mem[cap[3:0]] <= data_i;
            cap           <= cap + 6'd1;
            if (cap == 6'd15) begin
              // Capturing the last element (X[15]) this cycle -> write.
              state <= WRITE;
              wi    <= 6'd0;
            end
          end
        end

        // ----------------------------------------------------------
        // Write RAM[16..31]: zeros at 16,17,30,31; Y[wi-2] at 18..29.
        WRITE: begin
          if (wi < 6'd16) begin
            en_r     <= 1'b1;
            we_r     <= 1'b1;
            addr_r   <= 5'd16 + wi[ADDR_WIDTH-1:0];
            data_o_r <= wval;
            wi       <= wi + 6'd1;
          end
          else begin
            en_r   <= 1'b0;
            we_r   <= 1'b0;
            done_r <= 1'b1;   // one-cycle completion pulse
            state  <= IDLE;
          end
        end

        default: state <= IDLE;
      endcase
    end
  end

endmodule
