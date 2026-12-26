`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 5: butterfly_pe.v (T?i ?u Pipeline 2 t?ng h?p th? tr?c ti?p vào DSP48E1)
// Ch?c n?ng: Nhân ph?c 33-bit có làm tròn (+16384) & c?ng/tr? cánh b??m (+1, >>> 1).
//////////////////////////////////////////////////////////////////////////////////

module butterfly_pe (
    input  wire        clk,
    input  wire        latch_ab,
    input  wire signed [15:0] A_re,
    input  wire signed [15:0] A_im,
    input  wire signed [15:0] B_re,
    input  wire signed [15:0] B_im,
    input  wire signed [15:0] W_re,
    input  wire signed [15:0] W_im,
    
    output reg  signed [15:0] A_next_re,
    output reg  signed [15:0] A_next_im,
    output reg  signed [15:0] B_next_re,
    output reg  signed [15:0] B_next_im
);

    // T?ng 0 (BF_READ): Ch?t toán h?ng ??u vào A, B, W
    reg signed [15:0] reg_A_re, reg_A_im;
    reg signed [15:0] reg_B_re, reg_B_im;
    reg signed [15:0] reg_W_re, reg_W_im;

    always @(posedge clk) begin
        if (latch_ab) begin
            reg_A_re <= A_re;
            reg_A_im <= A_im;
            reg_B_re <= B_re;
            reg_B_im <= B_im;
            reg_W_re <= W_re;
            reg_W_im <= W_im;
        end
    end

    // T?ng 1 (BF_MULT): 4 b? nhân 16x16-bit có thanh ghi ra (Vivado gom vào MREG/PREG DSP48E1)
    reg signed [31:0] mult_BR_WR, mult_BI_WI, mult_BR_WI, mult_BI_WR;
    reg signed [15:0] reg_A_d1_re, reg_A_d1_im;

    always @(posedge clk) begin
        mult_BR_WR  <= reg_B_re * reg_W_re;
        mult_BI_WI  <= reg_B_im * reg_W_im;
        mult_BR_WI  <= reg_B_re * reg_W_im;
        mult_BI_WR  <= reg_B_im * reg_W_re;
        reg_A_d1_re <= reg_A_re;
        reg_A_d1_im <= reg_A_im;
    end

    // T?ng 2 (BF_ADD): M? r?ng 33-bit, làm tròn (+16384), c?ng/tr? cánh b??m (+1) và ch?t k?t qu?
    wire signed [32:0] prod_re_full = $signed({mult_BR_WR[31], mult_BR_WR}) - $signed({mult_BI_WI[31], mult_BI_WI}) + 33'sd16384;
    wire signed [32:0] prod_im_full = $signed({mult_BR_WI[31], mult_BR_WI}) + $signed({mult_BI_WR[31], mult_BI_WR}) + 33'sd16384;

    wire signed [17:0] P_re = prod_re_full >>> 15;
    wire signed [17:0] P_im = prod_im_full >>> 15;

    wire signed [17:0] sum_re  = $signed({{2{reg_A_d1_re[15]}}, reg_A_d1_re}) + P_re + 18'sd1;
    wire signed [17:0] sum_im  = $signed({{2{reg_A_d1_im[15]}}, reg_A_d1_im}) + P_im + 18'sd1;
    wire signed [17:0] diff_re = $signed({{2{reg_A_d1_re[15]}}, reg_A_d1_re}) - P_re + 18'sd1;
    wire signed [17:0] diff_im = $signed({{2{reg_A_d1_im[15]}}, reg_A_d1_im}) - P_im + 18'sd1;

    always @(posedge clk) begin
        A_next_re <= sum_re[16:1];
        A_next_im <= sum_im[16:1];
        B_next_re <= diff_re[16:1];
        B_next_im <= diff_im[16:1];
    end

endmodule