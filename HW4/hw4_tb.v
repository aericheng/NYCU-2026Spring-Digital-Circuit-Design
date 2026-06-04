`timescale 1ns / 1ps // Define time tick unit.

module hw4_tb;

    localparam DW = 16, AW = 5;
    localparam RAM_SIZE = 2**AW;

	// System signals
	reg clk = 0;
    reg en, we;
	reg [AW-1 : 0] addr;
	wire signed [DW-1 : 0] data_r;
	reg signed [DW-1 : 0] data_w;

	// Instantiate the Unit Under Test (UUT)
	sram #(.DATA_WIDTH(DW), .ADDR_WIDTH(AW))
	    uut (.clk(clk), .en(en), .we(we), .addr(addr), .data_o(data_r), .data_i(data_w));

    integer idx;

initial begin
    // Setup the signal dump file.
    $dumpfile("hw4_tb.vcd"); // Set the name of the dump file.
    $dumpvars;                 // Save all signals to the dump file.

    // Read and print the memory data.
    $display("\nTest reading of SRAM ...");
    en = 1; we = 0; addr = 0;
    for (idx = 0; idx < RAM_SIZE; idx++) begin
        #10
        $display(" addr = %h, data =%d", addr, data_r);
        addr = addr + 1;
    end

    $display("\nTest writting of SRAM ...");
    en = 1; we = 1; addr = 0; data_w = 0;
    for (idx = 0; idx < RAM_SIZE; idx++) begin
        #10
        $display(" addr = %h, data =%d", addr, data_r);
        addr = addr + 1;
        data_w = data_w + 1;
    end

    #20; $finish; // End the simulation.
end

always #5
    clk <= !clk;

endmodule

