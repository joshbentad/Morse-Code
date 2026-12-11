`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 01:51:17 PM
// Design Name: 
// Module Name: morse_ascii_uart_tb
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



module morse_ascii_uart_tb;

    reg        clk;
    reg        reset_n;
    reg        btn_morse;
    reg        btn_pop_uart;
    wire       uart_txd;
    wire       led_empty;
    wire [6:0] seg;
    wire [7:0] an;

    // Scale TIMER_FINAL_VALUE and BAUD_RATE for fast behavioral simulation
    morse_ascii_uart_top #(
        .CLK_FREQ(100_000_000),
        .BAUD_RATE(1_000_000),    // 100 clocks/bit (1000 ns) in sim
        .TIMER_FINAL_VALUE(9),
        .FIFO_DEPTH(16)
    ) uut (
        .clk(clk),
        .reset_n(reset_n),
        .btn_morse(btn_morse),
        .btn_pop_uart(btn_pop_uart),
        .uart_txd(uart_txd),
        .led_empty(led_empty),
        .seg(seg),
        .an(an)
    );

    // 100 MHz clock (10 ns period)
    always #5 clk = ~clk;

    // Helper task to press and release the Morse button for N time units
    task send_pulse(input integer units);
        begin
            btn_morse = 1'b1;
            #(units * 100);
            btn_morse = 1'b0;
        end
    endtask

    initial begin
        clk          = 1'b0;
        reset_n      = 1'b0;
        btn_morse    = 1'b0;
        btn_pop_uart = 1'b0;

        // Hold reset low briefly, then release
        #40;
        reset_n = 1'b1;
        #100;

        // 1. Send Morse for 'A' (dot = 1 unit, gap = 1 unit, dash = 3 units)
        send_pulse(1);
        #100;
        send_pulse(3);

        // 2. Pause for letter gap ('lg')
        #350;

        // 3. Pause longer for word gap ('wg' + 'wg_delayed' -> space in LUT)
        #450;

        // 4. Pop a byte from the FIFO to trigger UART TX
        #200;
        btn_pop_uart = 1'b1;
        #200;
        btn_pop_uart = 1'b0;

        // Let UART finish shifting out start + 8 data + stop bits
        #12000;
        $stop;
    end

endmodule
