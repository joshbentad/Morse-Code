`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/13/2026 03:26:54 PM
// Design Name: 
// Module Name: morese_decoder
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

module morse_decoder #(
    parameter TIMER_FINAL_VALUE = 5_000_000 - 1
)(
    input  wire       clk,
    input  wire       reset_n,
    input  wire       btn_in,       // Raw push button from FPGA (e.g., BTNC)
    output wire [6:0] seg,          // 7-segment cathodes
    output wire [7:0] an            // 7-segment anodes
);

    // 1. Debounce raw button
    wire b_clean;
    button btn_unit (
        .clk(clk),
        .reset_n(reset_n),
        .noisy(btn_in),
        .debounced(b_clean),
        .p_edge(),
        .n_edge(),
        ._edge()
    );

    // 2. 50 ms Unit Timer Instance
    wire tick;
    reg  timer_enable;

    timer_parameter #(.FINAL_VALUE(TIMER_FINAL_VALUE)) unit_timer (
        .clk(clk),
        .reset_n(reset_n),
        .enable(timer_enable),
        .done(tick)
    );

    // 3. Unit Counter (counts 50 ms ticks)
    reg [3:0] unit_cnt;
    reg       cnt_clr;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            unit_cnt <= 4'd0;
        else if (cnt_clr)
            unit_cnt <= 4'd0;
        else if (tick)
            unit_cnt <= unit_cnt + 4'd1;
    end

    // 4. Decoder FSM States & Logic
    localparam [2:0] IDLE       = 3'd0,
                     PRESSED    = 3'd1,
                     GAP_LETTER = 3'd2,
                     GAP_WORD   = 3'd3;

    reg [2:0] state_reg, state_next;
    reg       dot, dash, lg, wg;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            state_reg <= IDLE;
        else
            state_reg <= state_next;
    end

    always @(*) begin
        state_next   = state_reg;
        timer_enable = 1'b0;
        cnt_clr      = 1'b0;
        dot          = 1'b0;
        dash         = 1'b0;
        lg           = 1'b0;
        wg           = 1'b0;

        case (state_reg)
            IDLE: begin
                cnt_clr = 1'b1;
                if (b_clean) state_next = PRESSED;
            end

            PRESSED: begin
                timer_enable = 1'b1;
                if (!b_clean) begin
                    if (unit_cnt < 4'd3) dot = 1'b1;
                    else                 dash = 1'b1;
                    cnt_clr    = 1'b1;
                    state_next = GAP_LETTER;
                end
            end

            GAP_LETTER: begin
                timer_enable = 1'b1;
                if (b_clean) begin
                    cnt_clr    = 1'b1;
                    state_next = PRESSED;
                end else if (unit_cnt == 4'd3) begin
                    lg         = 1'b1;
                    state_next = GAP_WORD;
                end
            end

            GAP_WORD: begin
                timer_enable = 1'b1;
                if (b_clean) begin
                    cnt_clr    = 1'b1;
                    state_next = PRESSED;
                end else if (unit_cnt == 4'd7) begin
                    wg         = 1'b1;
                    cnt_clr    = 1'b1;
                    state_next = IDLE;
                end
            end

            default: state_next = IDLE;
        endcase
    end

    // 5. Shift Control & 5-bit Shift Register
    wire shift_en = dot | dash;
    reg [4:0] shift_reg;
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            shift_reg <= 5'b00000;
        else if (shift_en)
            shift_reg <= {shift_reg[3:0], dash};
    end

    // 6. 3-bit UDL Counter
    wire [2:0] sym_count;
    wire       load_counter = (sym_count == 3'd5);

    udl_counter #(.BITS(3)) count_unit (
        .clk(clk),
        .reset_n(reset_n),
        .enable(shift_en),
        .up(1'b1),
        .load(load_counter),
        .D(3'd0),
        .Q(sym_count)
    );

    // 7. 7-Segment Multiplexing
    reg [19:0] ref_cnt;
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) ref_cnt <= 20'd0;
        else          ref_cnt <= ref_cnt + 1'b1;
    end
    wire [2:0] active_digit = ref_cnt[19:17];

    reg [3:0] digit_val;
    reg       digit_on;

    always @(*) begin
        digit_on = 1'b1;
        case (active_digit)
            3'd0: digit_val = {3'b000, shift_reg[0]};
            3'd1: digit_val = {3'b000, shift_reg[1]};
            3'd2: digit_val = {3'b000, shift_reg[2]};
            3'd3: digit_val = {3'b000, shift_reg[3]};
            3'd4: digit_val = {3'b000, shift_reg[4]};
            3'd7: digit_val = {1'b0, sym_count};
            default: begin digit_val = 4'd0; digit_on = 1'b0; end
        endcase
    end

    assign an = ~(digit_on ? (8'b1 << active_digit) : 8'b00000000);

    reg [6:0] cathodes;
    always @(*) begin
        case (digit_val)
            4'h0: cathodes = 7'b1000000; // '0'
            4'h1: cathodes = 7'b1111001; // '1'
            4'h2: cathodes = 7'b0100100; // '2'
            4'h3: cathodes = 7'b0110000; // '3'
            4'h4: cathodes = 7'b0011001; // '4'
            4'h5: cathodes = 7'b0010010; // '5'
            default: cathodes = 7'b1111111;
        endcase
    end
    assign seg = cathodes;

endmodule
