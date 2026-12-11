`timescale 1ns / 1ps

module morse_to_ascii_uart_top #(
    parameter [10:0] BAUD_TIMER_FINAL  = 11'd650,      // 9600 bps at 100 MHz[cite: 1]
    parameter        MORSE_TIMER_FINAL = 26'd9_999_999 // ~100 ms per Morse unit (faster)
)(
    input  wire       clk,
    input  wire       reset_n,
    input  wire       btn_morse,
    output wire       uart_txd,
    output wire       led_tx_full,
    output wire [6:0] seg,
    output wire [7:0] an
);

    // Debounced Morse button input
    wire morse_btn_db;

    button db_morse (
        .clk(clk),
        .reset_n(reset_n),
        .noisy(btn_morse),
        .debounced(morse_btn_db),
        .p_edge(),
        .n_edge(),
        ._edge()
    );

    // Morse Decoder
    wire dot, dash, lg, wg;

    morse_decoder_2 #(
        .TIMER_FINAL_VALUE(MORSE_TIMER_FINAL)
    ) decoder_inst (
        .clk(clk),
        .reset_n(reset_n),
        .b(morse_btn_db),
        .dot(dot),
        .dash(dash),
        .lg(lg),
        .wg(wg)
    );

    // Control signals from schematic[cite: 1]
    wire sym_shift_en = dot | dash;
    wire sym_clr      = lg | wg;

    // 3-bit UDL Counter (En = dot | dash, reset = lg | wg, D = 0, Load when count == 5)[cite: 1]
    wire [2:0] symbol_count;
    wire       load_5 = (symbol_count == 3'd5);

    udl_counter #(.BITS(3)) sym_counter (
        .clk(clk),
        .reset_n(reset_n & ~sym_clr),
        .enable(sym_shift_en),
        .up(1'b1),
        .load(load_5),
        .D(3'd0),
        .Q(symbol_count)
    );

    // 5-bit Shift Register (shift = dot | dash, SI = dash, reset = lg | wg)[cite: 1]
    reg [4:0] symbol_reg;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            symbol_reg <= 5'b00000;
        end else if (sym_clr) begin
            symbol_reg <= 5'b00000;
        end else if (sym_shift_en) begin
            symbol_reg <= {symbol_reg[3:0], dash};
        end
    end

    // D Flip-Flop for wg_delayed[cite: 1]
    reg wg_delayed;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            wg_delayed <= 1'b0;
        else
            wg_delayed <= wg;
    end

    // Mux: I0 = {symbol_count, symbol_reg}, I1 = 8'b1110_0000, sel = wg[cite: 1]
    wire [7:0] rom_addr = wg ? 8'b1110_0000 : {symbol_count, symbol_reg};
    wire [7:0] rom_data;

    synch_rom lut_rom (
        .clk(clk),
        .addr(rom_addr),
        .data(rom_data)
    );

    // UART write enable: ~full & (lg | wg | wg_delayed)[cite: 1]
    wire tx_full;
    wire wr_uart_sig = (~tx_full) & (lg | wg | wg_delayed);

    uart #(
        .DBIT(8),
        .SB_TICK(16)
    ) uart_inst (
        .clk(clk),
        .reset_n(reset_n),
        .r_data(),
        .rd_uart(1'b0),
        .rx_empty(),
        .rx(1'b1),
        .w_data(rom_data),
        .wr_uart(wr_uart_sig),
        .tx_full(tx_full),
        .tx(uart_txd),
        .TIMER_FINAL_VALUE(BAUD_TIMER_FINAL)
    );

    assign led_tx_full = tx_full;

    // Active-low segments {seg[6], seg[5], seg[4], seg[3], seg[2], seg[1], seg[0]}
    // '0' -> 7'b100_0000, '1' -> 7'b111_1001
    reg       last_was_dash;
    reg       has_symbol;
    reg [6:0] seg_reg;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            last_was_dash <= 1'b0;
            has_symbol    <= 1'b0;
        end else if (dash) begin
            last_was_dash <= 1'b1;
            has_symbol    <= 1'b1;
        end else if (dot) begin
            last_was_dash <= 1'b0;
            has_symbol    <= 1'b1;
        end
    end

    always @(*) begin
        if (!has_symbol)
            seg_reg = 7'b111_1111; // blank until first dot or dash
        else if (last_was_dash)
            seg_reg = 7'b111_1001; // '1' for dash
        else
            seg_reg = 7'b100_0000; // '0' for dot
    end

    assign an  = 8'b1111_1110; // turn on AN0 only (active-low)
    assign seg = seg_reg;

endmodule