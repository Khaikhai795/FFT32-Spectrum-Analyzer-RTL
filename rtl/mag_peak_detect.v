`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 6: mag_peak_detect.v (T?i ?u Pipeline 4 t?ng ??t Timing > 150 MHz)
//////////////////////////////////////////////////////////////////////////////////

module mag_peak_detect (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start_clear,
    input  wire        mag_en,
    input  wire [4:0]  mag_cnt,
    input  wire signed [15:0] cur_re,
    input  wire signed [15:0] cur_im,
    
    output reg         out_valid,
    output reg  [4:0]  bin_idx,
    output reg  signed [15:0] X_re,
    output reg  signed [15:0] X_im,
    output reg  [15:0] mag_out,
    output reg  [4:0]  peak_bin
);

    // T?ng 1: Ch?t d? li?u ngay sau khi ??c t? Distributed LUTRAM
    reg               s1_valid;
    reg  [4:0]        s1_bin;
    reg  signed [15:0] s1_re, s1_im;

    // T?ng 2: Tính tr? tuy?t ??i và tìm Max/Min trên d? li?u t?ng 1
    wire signed [16:0] ext_re  = $signed({s1_re[15], s1_re});
    wire signed [16:0] ext_im  = $signed({s1_im[15], s1_im});
    wire [15:0]        abs_re  = ext_re[16] ? (-ext_re[15:0]) : ext_re[15:0];
    wire [15:0]        abs_im  = ext_im[16] ? (-ext_im[15:0]) : ext_im[15:0];
    wire [15:0]        val_max = (abs_re >= abs_im) ? abs_re : abs_im;
    wire [15:0]        val_min = (abs_re >= abs_im) ? abs_im : abs_re;

    reg               s2_valid;
    reg  [4:0]        s2_bin;
    reg  signed [15:0] s2_re, s2_im;
    reg  [15:0]       s2_max, s2_min;

    // T?ng 3: X?p x? biên ?? Alpha Max + Beta Min
    wire [15:0]       mag_est = s2_max + (s2_min >> 2) + (s2_min >> 3);

    // Thanh ghi l?u biên ?? c?c ??i cho T?ng 4
    reg  [15:0]       max_mag;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s1_valid  <= 1'b0;
            s1_bin    <= 5'd0;
            s1_re     <= 16'sd0;
            s1_im     <= 16'sd0;

            s2_valid  <= 1'b0;
            s2_bin    <= 5'd0;
            s2_re     <= 16'sd0;
            s2_im     <= 16'sd0;
            s2_max    <= 16'd0;
            s2_min    <= 16'd0;

            out_valid <= 1'b0;
            bin_idx   <= 5'd0;
            X_re      <= 16'sd0;
            X_im      <= 16'sd0;
            mag_out   <= 16'd0;

            max_mag   <= 16'd0;
            peak_bin  <= 5'd0;
        end else begin
            // T?ng 1
            s1_valid <= mag_en;
            s1_bin   <= mag_cnt;
            s1_re    <= cur_re;
            s1_im    <= cur_im;

            // T?ng 2
            s2_valid <= s1_valid;
            s2_bin   <= s1_bin;
            s2_re    <= s1_re;
            s2_im    <= s1_im;
            s2_max   <= val_max;
            s2_min   <= val_min;

            // T?ng 3: Xu?t ph? ??u ra
            out_valid <= s2_valid;
            if (s2_valid) begin
                bin_idx <= s2_bin;
                X_re    <= s2_re;
                X_im    <= s2_im;
                mag_out <= mag_est;
            end

            // T?ng 4: Tìm ??nh ph? tr?c ti?p t? thanh ghi mag_out c?a T?ng 3
            if (start_clear) begin
                max_mag  <= 16'd0;
                peak_bin <= 5'd0;
            end else if (out_valid && (bin_idx >= 5'd1) && (bin_idx <= 5'd15)) begin
                if (mag_out > max_mag) begin
                    max_mag  <= mag_out;
                    peak_bin <= bin_idx;
                end
            end
        end
    end

endmodule