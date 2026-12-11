`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/13/2026 03:32:57 PM
// Design Name: 
// Module Name: morse_decoder_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////



module morse_decoder_tb;

    // Inputs
    reg clk;
    reg reset_n;
    reg btn_in;

    // Outputs
    wire [6:0] seg;
    wire [7:0] an;

    // Instantiate the Unit Under Test (UUT)
    // Override TIMER_FINAL_VALUE to 9 (1 unit = 100ns) for fast simulation
    morse_decoder #(
        .TIMER_FINAL_VALUE(9)
    ) uut (
        .clk(clk),
        .reset_n(reset_n),
        .btn_in(btn_in),
        .seg(seg),
        .an(an)
    );

    // Generate 100 MHz clock (10 ns period)
    always #5 clk = ~clk;

    // Task to simulate a button press for N time units (1 unit = 100 ns)
    task press_button(input integer units);
        begin
            #20;
            btn_in = 1'b1;
            #(units * 100);
            btn_in = 1'b0;
        end
    endtask

    initial begin
        // Initialize signals
        clk = 0;
        reset_n = 0;
        btn_in = 0;

        // Hold reset for 40 ns
        #40;
        reset_n = 1;
        #50;

        $display("--- Starting Morse Decoder Simulation ---");

        // 1. Send a DOT (1 unit high: < 3 units)
        $display("Sending Dot...");
        press_button(1);
        
        // Wait 2 units (total silence = 3 units -> triggers letter gap 'lg')
        #200;

        // 2. Send a DASH (3 units high: >= 3 units)
        $display("Sending Dash...");
        press_button(3);

        // Wait 6 units (total silence = 7 units -> triggers word gap 'wg')
        #600;

        $display("--- Simulation Complete ---");
        $stop;
    end

endmodule
