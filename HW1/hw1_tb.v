`timescale 1ns/1ps

module hw1_tb;

reg         op, test;
reg  [15:0] A, B;
wire        err, err_true = 0;
wire [15:0] C, C_true = 16'h00EA;

bcd_calc UUT(.op(op), .A(A), .B(B), .err(err), .C(C));

initial begin // Input generator block.
    $dumpfile("waveform.vcd");
    $dumpvars(0, hw1_tb);

    #5; // Wait 5 time units.
    A = 16'h1234; B = 16'h1000; op = 1;

    #5; // Delay another 5 time units.
    A = 16'h0; B = 16'h0; op = 0;
end

always @(*) begin // Test result verification block.
    #6; // Wait for the result.
    test <= (C != C_true || err != err_true);
    if (test == 1) $display("incorrect!");
    else $display("correct");
    #10; // Delay another 10 time units.
    $finish; // We only perform the test once, then quit the simulator.
end
endmodule
