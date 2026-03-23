`timescale 1ns/1ps // set simulation time unit and jitter

module hw1_tb;

localparam N_TEST = 3; // number of test samples.

reg  [15:0] A, B, C_true;
reg         op, err_true;

reg  [15:0] TD_A[0:N_TEST-1]   = { 16'h1234, 16'h1C34, 16'h1000 };
reg  [15:0] TD_B[0:N_TEST-1]   = { 16'h1000, 16'hD0A0, 16'h1234 };
reg  [15:0] TD_C[0:N_TEST-1]   = {16'h00EA, 16'hCCCC, 16'hFF16};
reg         TD_op[0:N_TEST-1]  = { 1'b1, 1'b0, 1'b1 };
reg         TD_err[0:N_TEST-1] = { 1'b0, 1'b1, 1'b0 };

wire        err;
wire [15:0] C;
reg         test = 0;
integer     idx;

// Instantiate the UUT circuit block.
bcd_calc UUT(.op(op), .A(A), .B(B), .err(err), .C(C));

initial begin // Input generator block.
    $dumpfile("waveform.vcd");
    $dumpvars(0, hw1_tb);

    for (idx = 0; idx < N_TEST; idx = idx + 1) begin
      #2; // Wait 2 time units.
      A = TD_A[idx]; B = TD_B[idx]; op = TD_op[idx];
      C_true = TD_C[idx];
      err_true = TD_err[idx];

      #1; test = 1; // Enable the verification logic.
      #1; test = 0; // Disable the verification logic.
      #1;
    end

    #2; $finish;
end

always @(posedge test) begin // Test result verification block.
    if (test == 1) begin
      if (err == 0)
        if (C != C_true || err != err_true) $display("Incorrect!");
        else $display("Correct.");
      else begin // err == 1
        $display("Input format error!");
        if (C != C_true) $display("C output error!");
      end
    end
end
endmodule

