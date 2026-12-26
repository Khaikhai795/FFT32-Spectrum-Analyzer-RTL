`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 1: signal_rom_gen.v
// Ch?c n?ng: B? phát 32 m?u tín hi?u ki?m th? chu?n Q1.15.
//            - ?ã s?a c? ch? Handshake: Khi có trig_start, phát xung core_start tr??c,
//              ch?t giá tr? sw_latched[1:0], ??i load_ready == 1 t? FSM m?i t?ng
//              sample_idx t? 0 ??n 31 -> ??m b?o m?u 0 luôn ???c ghi chính xác vào RAM.
//////////////////////////////////////////////////////////////////////////////////

module signal_rom_gen (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        trig_start,
    input  wire [1:0]  sw,
    input  wire        load_ready,
    
    output reg         core_start,
    output reg         in_valid,
    output reg  signed [15:0] x_re,
    output wire signed [15:0] x_im
);

    assign x_im = 16'sh0000;

    reg       feeding;
    reg [4:0] sample_idx;
    reg [1:0] sw_latched;

    reg signed [15:0] rom_tc1, rom_tc2, rom_tc3;

    always @(*) begin
        case (sample_idx)
            5'd0 : rom_tc1 = 16'sh6000; 5'd1 : rom_tc1 = 16'sh72C7;
            5'd2 : rom_tc1 = 16'sh21DD; 5'd3 : rom_tc1 = 16'sh0745;
            5'd4 : rom_tc1 = 16'sh12BF; 5'd5 : rom_tc1 = 16'shD4FC;
            5'd6 : rom_tc1 = 16'shCE3F; 5'd7 : rom_tc1 = 16'sh1A02;
            5'd8 : rom_tc1 = 16'sh2000; 5'd9 : rom_tc1 = 16'sh25FE;
            5'd10: rom_tc1 = 16'sh71C1; 5'd11: rom_tc1 = 16'sh6B04;
            5'd12: rom_tc1 = 16'sh2D41; 5'd13: rom_tc1 = 16'sh38BB;
            5'd14: rom_tc1 = 16'sh1E23; 5'd15: rom_tc1 = 16'shCD39;
            5'd16: rom_tc1 = 16'shE000; 5'd17: rom_tc1 = 16'sh085A;
            5'd18: rom_tc1 = 16'shF0E1; 5'd19: rom_tc1 = 16'sh203D;
            5'd20: rom_tc1 = 16'sh6D41; 5'd21: rom_tc1 = 16'sh5286;
            5'd22: rom_tc1 = 16'sh4480; 5'd23: rom_tc1 = 16'sh611F;
            5'd24: rom_tc1 = 16'sh2000; 5'd25: rom_tc1 = 16'shDEE1;
            5'd26: rom_tc1 = 16'shFB80; 5'd27: rom_tc1 = 16'shED7A;
            5'd28: rom_tc1 = 16'shD2BF; 5'd29: rom_tc1 = 16'sh1FC3;
            5'd30: rom_tc1 = 16'sh4F1F; 5'd31: rom_tc1 = 16'sh37A6;
        endcase
    end

    always @(*) begin
        case (sample_idx)
            5'd0 : rom_tc2 = 16'sh0831; 5'd1 : rom_tc2 = 16'sh0714;
            5'd2 : rom_tc2 = 16'sh0258; 5'd3 : rom_tc2 = 16'shF829;
            5'd4 : rom_tc2 = 16'shEAE5; 5'd5 : rom_tc2 = 16'shE2EE;
            5'd6 : rom_tc2 = 16'shEA5E; 5'd7 : rom_tc2 = 16'sh04B9;
            5'd8 : rom_tc2 = 16'sh28CA; 5'd9 : rom_tc2 = 16'sh42C8;
            5'd10: rom_tc2 = 16'sh3F3A; 5'd11: rom_tc2 = 16'sh186C;
            5'd12: rom_tc2 = 16'shDD29; 5'd13: rom_tc2 = 16'shAAE9;
            5'd14: rom_tc2 = 16'sh9DB0; 5'd15: rom_tc2 = 16'shBF31;
            5'd16: rom_tc2 = 16'sh0000; 5'd17: rom_tc2 = 16'sh3F97;
            5'd18: rom_tc2 = 16'sh5EA1; 5'd19: rom_tc2 = 16'sh5049;
            5'd20: rom_tc2 = 16'sh2032; 5'd21: rom_tc2 = 16'shE9ED;
            5'd22: rom_tc2 = 16'shC835; 5'd23: rom_tc2 = 16'shC699;
            5'd24: rom_tc2 = 16'shDDF2; 5'd25: rom_tc2 = 16'shFC2F;
            5'd26: rom_tc2 = 16'sh10E1; 5'd27: rom_tc2 = 16'sh15DC;
            5'd28: rom_tc2 = 16'sh0F5E; 5'd29: rom_tc2 = 16'sh05A9;
            5'd30: rom_tc2 = 16'shFE37; 5'd31: rom_tc2 = 16'shF9AB;
        endcase
    end

    always @(*) begin
        case (sample_idx)
            5'd0 : rom_tc3 = 16'sh386C; 5'd1 : rom_tc3 = 16'sh24B4;
            5'd2 : rom_tc3 = 16'shE07D; 5'd3 : rom_tc3 = 16'shC99F;
            5'd4 : rom_tc3 = 16'shF1FA; 5'd5 : rom_tc3 = 16'sh33C3;
            5'd6 : rom_tc3 = 16'sh1AFD; 5'd7 : rom_tc3 = 16'shF46D;
            5'd8 : rom_tc3 = 16'shC27D; 5'd9 : rom_tc3 = 16'shF224;
            5'd10: rom_tc3 = 16'sh24ED; 5'd11: rom_tc3 = 16'sh5519;
            5'd12: rom_tc3 = 16'sh1995; 5'd13: rom_tc3 = 16'shC321;
            5'd14: rom_tc3 = 16'shC31C; 5'd15: rom_tc3 = 16'sh0EE8;
            5'd16: rom_tc3 = 16'sh4033; 5'd17: rom_tc3 = 16'sh17A7;
            5'd18: rom_tc3 = 16'shC970; 5'd19: rom_tc3 = 16'shC92E;
            5'd20: rom_tc3 = 16'shFA3E; 5'd21: rom_tc3 = 16'sh2914;
            5'd22: rom_tc3 = 16'sh293E; 5'd23: rom_tc3 = 16'shE699;
            5'd24: rom_tc3 = 16'shCE16; 5'd25: rom_tc3 = 16'shDC3A;
            5'd26: rom_tc3 = 16'sh2E8C; 5'd27: rom_tc3 = 16'sh3EFC;
            5'd28: rom_tc3 = 16'shE1F6; 5'd29: rom_tc3 = 16'shCA8F;
            5'd30: rom_tc3 = 16'shC540; 5'd31: rom_tc3 = 16'sh13E6;
        endcase
    end

    always @(*) begin
        case (sw_latched)
            2'b00:   x_re = rom_tc1;
            2'b01:   x_re = rom_tc2;
            default: x_re = rom_tc3;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            feeding    <= 1'b0;
            sample_idx <= 5'd0;
            sw_latched <= 2'b00;
            core_start <= 1'b0;
            in_valid   <= 1'b0;
        end else begin
            core_start <= 1'b0;
            if (trig_start && !feeding) begin
                feeding    <= 1'b1;
                sample_idx <= 5'd0;
                sw_latched <= sw;
                core_start <= 1'b1;
                in_valid   <= 1'b1;
            end else if (feeding && in_valid && load_ready) begin
                if (sample_idx == 5'd31) begin
                    feeding    <= 1'b0;
                    in_valid   <= 1'b0;
                    sample_idx <= 5'd0;
                end else begin
                    sample_idx <= sample_idx + 5'd1;
                end
            end
        end
    end

endmodule
