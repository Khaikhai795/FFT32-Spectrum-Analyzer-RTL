`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 2: control_fsm_addr.v (B? sung 2 nh?p x? pipeline MAG_FLUSH1/2)
//////////////////////////////////////////////////////////////////////////////////

module control_fsm_addr (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start,
    input  wire       in_valid,
    
    output wire       load_ready,
    output wire       ram_we_load,
    output wire       ram_we_a,
    output wire       ram_we_b,
    output wire       latch_ab,
    output wire [4:0] bitrev_addr,
    output reg  [4:0] addr_p,
    output reg  [4:0] addr_q,
    output reg  [3:0] tw_addr,
    output wire       mag_en,
    output reg  [4:0] mag_cnt,
    output reg        fft_done
);

    localparam IDLE        = 4'd0;
    localparam LOAD_BITREV = 4'd1;
    localparam BF_READ     = 4'd2;
    localparam BF_MULT     = 4'd3;
    localparam BF_ADD      = 4'd4;
    localparam BF_WRITE_A  = 4'd5;
    localparam BF_WRITE_B  = 4'd6;
    localparam MAG_OUT     = 4'd7;
    localparam MAG_FLUSH1  = 4'd8;
    localparam MAG_FLUSH2  = 4'd9;
    localparam DONE_STATE  = 4'd10;

    reg [3:0] state;
    reg [4:0] load_cnt;
    reg [2:0] stage;
    reg [3:0] bf_idx;

    assign bitrev_addr = {load_cnt[0], load_cnt[1], load_cnt[2], load_cnt[3], load_cnt[4]};

    assign load_ready  = (state == LOAD_BITREV);
    assign ram_we_load = (state == LOAD_BITREV) && in_valid;
    assign latch_ab    = (state == BF_READ);
    assign ram_we_a    = (state == BF_WRITE_A);
    assign ram_we_b    = (state == BF_WRITE_B);
    assign mag_en      = (state == MAG_OUT);

    always @(*) begin
        case (stage)
            3'd0: begin
                addr_p  = {bf_idx, 1'b0};
                addr_q  = {bf_idx, 1'b1};
                tw_addr = 4'd0;
            end
            3'd1: begin
                addr_p  = {bf_idx[3:1], 1'b0, bf_idx[0]};
                addr_q  = {bf_idx[3:1], 1'b1, bf_idx[0]};
                tw_addr = {bf_idx[0], 3'b000};
            end
            3'd2: begin
                addr_p  = {bf_idx[3:2], 1'b0, bf_idx[1:0]};
                addr_q  = {bf_idx[3:2], 1'b1, bf_idx[1:0]};
                tw_addr = {bf_idx[1:0], 2'b00};
            end
            3'd3: begin
                addr_p  = {bf_idx[3], 1'b0, bf_idx[2:0]};
                addr_q  = {bf_idx[3], 1'b1, bf_idx[2:0]};
                tw_addr = {bf_idx[2:0], 1'b0};
            end
            default: begin
                addr_p  = {1'b0, bf_idx[3:0]};
                addr_q  = {1'b1, bf_idx[3:0]};
                tw_addr = bf_idx[3:0];
            end
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= IDLE;
            load_cnt <= 5'd0;
            stage    <= 3'd0;
            bf_idx   <= 4'd0;
            mag_cnt  <= 5'd0;
            fft_done <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    fft_done <= 1'b0;
                    load_cnt <= 5'd0;
                    if (start)
                        state <= LOAD_BITREV;
                end

                LOAD_BITREV: begin
                    if (in_valid) begin
                        if (load_cnt == 5'd31) begin
                            load_cnt <= 5'd0;
                            stage    <= 3'd0;
                            bf_idx   <= 4'd0;
                            state    <= BF_READ;
                        end else begin
                            load_cnt <= load_cnt + 5'd1;
                        end
                    end
                end

                BF_READ:    state <= BF_MULT;
                BF_MULT:    state <= BF_ADD;
                BF_ADD:     state <= BF_WRITE_A;
                BF_WRITE_A: state <= BF_WRITE_B;

                BF_WRITE_B: begin
                    if (bf_idx == 4'd15) begin
                        bf_idx <= 4'd0;
                        if (stage == 3'd4) begin
                            mag_cnt <= 5'd0;
                            state   <= MAG_OUT;
                        end else begin
                            stage <= stage + 3'd1;
                            state <= BF_READ;
                        end
                    end else begin
                        bf_idx <= bf_idx + 4'd1;
                        state  <= BF_READ;
                    end
                end

                MAG_OUT: begin
                    if (mag_cnt == 5'd31) begin
                        state <= MAG_FLUSH1;
                    end else begin
                        mag_cnt <= mag_cnt + 5'd1;
                    end
                end

                MAG_FLUSH1: state <= MAG_FLUSH2;
                MAG_FLUSH2: state <= DONE_STATE;

                DONE_STATE: begin
                    fft_done <= 1'b1;
                    state    <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule