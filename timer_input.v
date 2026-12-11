`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 02:23:43 PM
// Design Name: 
// Module Name: timer_input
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

`timescale 1ns / 1ps

module timer_input #(
    parameter BITS = 11
)(
    input  wire            clk,
    input  wire            reset_n,
    input  wire            enable,
    input  wire [BITS-1:0] FINAL_VALUE,
    output wire            done
);

    reg [BITS-1:0] count_reg;

    assign done = enable && (count_reg == FINAL_VALUE);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            count_reg <= {BITS{1'b0}};
        end else if (enable) begin
            if (count_reg == FINAL_VALUE)
                count_reg <= {BITS{1'b0}};
            else
                count_reg <= count_reg + {{(BITS-1){1'b0}}, 1'b1};
        end
    end

endmodule
