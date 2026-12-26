`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 8 (Top-Level): fft32_fpga_top.v
//////////////////////////////////////////////////////////////////////////////////

module fft32_fpga_top (
    input  wire       clk_100mhz,
    input  wire       rst_btn,
    input  wire       start_btn,
    input  wire [1:0] sw,
    output wire [3:0] led
);

    wire rst_n = ~rst_btn;

    reg [2:0] start_sync;
    always @(posedge clk_100mhz or negedge rst_n) begin
        if (!rst_n)
            start_sync <= 3'b000;
        else
            start_sync <= {start_sync[1:0], start_btn};
    end
    wire start_btn_pulse = start_sync[1] & ~start_sync[2];

    reg [25:0] auto_trig_cnt;
    reg        trig_start;
    always @(posedge clk_100mhz or negedge rst_n) begin
        if (!rst_n) begin
            auto_trig_cnt <= 26'd0;
            trig_start    <= 1'b0;
        end else begin
            if (auto_trig_cnt >= 26'd49_999_999) begin
                auto_trig_cnt <= 26'd0;
                trig_start    <= 1'b1;
            end else begin
                auto_trig_cnt <= auto_trig_cnt + 26'd1;
                trig_start    <= start_btn_pulse;
            end
        end
    end

    wire        core_start;
    wire        in_valid;
    wire        load_ready;
    wire signed [15:0] x_re;
    wire signed [15:0] x_im;

    (* mark_debug = "true" *) wire        out_valid;
    (* mark_debug = "true" *) wire [4:0]  bin_idx;
    (* mark_debug = "true" *) wire signed [15:0] X_re;
    (* mark_debug = "true" *) wire signed [15:0] X_im;
    (* mark_debug = "true" *) wire [15:0] mag_out;
    (* mark_debug = "true" *) wire [4:0]  peak_bin;
    (* mark_debug = "true" *) wire        fft_done;

    signal_rom_gen u_signal_rom_gen (
        .clk        (clk_100mhz),
        .rst_n      (rst_n),
        .trig_start (trig_start),
        .sw         (sw),
        .load_ready (load_ready),
        .core_start (core_start),
        .in_valid   (in_valid),
        .x_re       (x_re),
        .x_im       (x_im)
    );

    fft32_spectrum_core u_fft32_spectrum_core (
        .clk        (clk_100mhz),
        .rst_n      (rst_n),
        .start      (core_start),
        .in_valid   (in_valid),
        .x_re       (x_re),
        .x_im       (x_im),
        .load_ready (load_ready),
        .out_valid  (out_valid),
        .bin_idx    (bin_idx),
        .X_re       (X_re),
        .X_im       (X_im),
        .mag_out    (mag_out),
        .peak_bin   (peak_bin),
        .fft_done   (fft_done)
    );

    assign led = peak_bin[3:0];

endmodule
