`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 01:25:15 PM
// Design Name: 
// Module Name: fifo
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


module fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16
)(
    input  wire                  clk,
    input  wire                  reset_n,
    input  wire                  we,
    input  wire                  re,
    input  wire [DATA_WIDTH-1:0] din,
    output wire [DATA_WIDTH-1:0] dout,
    output wire                  empty,
    output wire                  full
);

    localparam ADDR_W = $clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_W-1:0]     w_ptr, r_ptr;
    reg [ADDR_W:0]       count;

    assign empty = (count == 0);
    assign full  = (count == DEPTH);
    assign dout  = mem[r_ptr];

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            w_ptr <= {ADDR_W{1'b0}};
            r_ptr <= {ADDR_W{1'b0}};
            count <= {(ADDR_W+1){1'b0}};
        end else begin
            if (we && !full) begin
                mem[w_ptr] <= din;
                w_ptr      <= w_ptr + 1'b1;
            end

            if (re && !empty) begin
                r_ptr <= r_ptr + 1'b1;
            end

            case ({we && !full, re && !empty})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule
