`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 3: data_ram_32x32.v
// Ch?c n?ng: B? nh? 1 c?ng ghi ??ng b?, 2 c?ng ??c (32 x 32-bit Th?c/?o)
//            Ánh x? tr?c ti?p thành Distributed LUTRAM (RAM32M) trên Artix-7.
//////////////////////////////////////////////////////////////////////////////////

module data_ram_32x32 (
    input  wire        clk,
    input  wire        ram_we,
    input  wire [4:0]  waddr,
    input  wire signed [15:0] wdata_re,
    input  wire signed [15:0] wdata_im,
    
    input  wire [4:0]  raddr_a,
    input  wire [4:0]  raddr_b,
    
    output wire signed [15:0] rdata_a_re,
    output wire signed [15:0] rdata_a_im,
    output wire signed [15:0] rdata_b_re,
    output wire signed [15:0] rdata_b_im
);

    (* ram_style = "distributed" *) reg signed [15:0] ram_re [0:31];
    (* ram_style = "distributed" *) reg signed [15:0] ram_im [0:31];

    always @(posedge clk) begin
        if (ram_we) begin
            ram_re[waddr] <= wdata_re;
            ram_im[waddr] <= wdata_im;
        end
    end

    assign rdata_a_re = ram_re[raddr_a];
    assign rdata_a_im = ram_im[raddr_a];
    assign rdata_b_re = ram_re[raddr_b];
    assign rdata_b_im = ram_im[raddr_b];

endmodule