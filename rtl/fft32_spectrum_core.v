`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 7 (Core Wrapper): fft32_spectrum_core.v
//////////////////////////////////////////////////////////////////////////////////

module fft32_spectrum_core (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire        in_valid,
    input  wire signed [15:0] x_re,
    input  wire signed [15:0] x_im,
    
    output wire        load_ready,
    output wire        out_valid,
    output wire [4:0]  bin_idx,
    output wire signed [15:0] X_re,
    output wire signed [15:0] X_im,
    output wire [15:0] mag_out,
    output wire [4:0]  peak_bin,
    output wire        fft_done
);

    wire        ram_we_load, ram_we_a, ram_we_b, latch_ab, mag_en;
    wire [4:0]  bitrev_addr, addr_p, addr_q, mag_cnt;
    wire [3:0]  tw_addr;

    wire signed [15:0] rdata_a_re, rdata_a_im, rdata_b_re, rdata_b_im;
    wire signed [15:0] W_re, W_im;
    wire signed [15:0] A_next_re, A_next_im, B_next_re, B_next_im;

    // G?p 1 c?ng ghi duy nh?t và chia s? c?ng ??c A gi?a Butterfly (addr_p) và Mag (mag_cnt)
    wire               ram_we       = ram_we_load | ram_we_a | ram_we_b;
    wire [4:0]         ram_waddr    = ram_we_load ? bitrev_addr : (ram_we_a ? addr_p : addr_q);
    wire signed [15:0] ram_wdata_re = ram_we_load ? x_re : (ram_we_a ? A_next_re : B_next_re);
    wire signed [15:0] ram_wdata_im = ram_we_load ? x_im : (ram_we_a ? A_next_im : B_next_im);
    wire [4:0]         ram_raddr_a  = mag_en ? mag_cnt : addr_p;

    control_fsm_addr u_control_fsm_addr (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (start),
        .in_valid    (in_valid),
        .load_ready  (load_ready),
        .ram_we_load (ram_we_load),
        .ram_we_a    (ram_we_a),
        .ram_we_b    (ram_we_b),
        .latch_ab    (latch_ab),
        .bitrev_addr (bitrev_addr),
        .addr_p      (addr_p),
        .addr_q      (addr_q),
        .tw_addr     (tw_addr),
        .mag_en      (mag_en),
        .mag_cnt     (mag_cnt),
        .fft_done    (fft_done)
    );

    data_ram_32x32 u_data_ram_32x32 (
        .clk        (clk),
        .ram_we     (ram_we),
        .waddr      (ram_waddr),
        .wdata_re   (ram_wdata_re),
        .wdata_im   (ram_wdata_im),
        .raddr_a    (ram_raddr_a),
        .raddr_b    (addr_q),
        .rdata_a_re (rdata_a_re),
        .rdata_a_im (rdata_a_im),
        .rdata_b_re (rdata_b_re),
        .rdata_b_im (rdata_b_im)
    );

    twiddle_rom_16 u_twiddle_rom_16 (
        .tw_addr (tw_addr),
        .W_re    (W_re),
        .W_im    (W_im)
    );

    butterfly_pe u_butterfly_pe (
        .clk       (clk),
        .latch_ab  (latch_ab),
        .A_re      (rdata_a_re),
        .A_im      (rdata_a_im),
        .B_re      (rdata_b_re),
        .B_im      (rdata_b_im),
        .W_re      (W_re),
        .W_im      (W_im),
        .A_next_re (A_next_re),
        .A_next_im (A_next_im),
        .B_next_re (B_next_re),
        .B_next_im (B_next_im)
    );

    mag_peak_detect u_mag_peak_detect (
        .clk         (clk),
        .rst_n       (rst_n),
        .start_clear (start),
        .mag_en      (mag_en),
        .mag_cnt     (mag_cnt),
        .cur_re      (rdata_a_re),
        .cur_im      (rdata_a_im),
        .out_valid   (out_valid),
        .bin_idx     (bin_idx),
        .X_re        (X_re),
        .X_im        (X_im),
        .mag_out     (mag_out),
        .peak_bin    (peak_bin)
    );

endmodule