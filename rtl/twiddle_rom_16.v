`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module 4: twiddle_rom_16.v
// Ch?c n?ng: B?ng ROM l?u 16 h? s? quay W_32^r chu?n Q1.15.
//////////////////////////////////////////////////////////////////////////////////

module twiddle_rom_16 (
    input  wire [3:0]         tw_addr,
    output reg  signed [15:0] W_re,
    output reg  signed [15:0] W_im
);

    always @(*) begin
        case (tw_addr)
            4'd0:  begin W_re = 16'sh7FFF; W_im = 16'sh0000; end
            4'd1:  begin W_re = 16'sh7D8A; W_im = -16'sh18F9; end
            4'd2:  begin W_re = 16'sh7642; W_im = -16'sh30FC; end
            4'd3:  begin W_re = 16'sh6A6E; W_im = -16'sh471D; end
            4'd4:  begin W_re = 16'sh5A82; W_im = -16'sh5A82; end
            4'd5:  begin W_re = 16'sh471D; W_im = -16'sh6A6E; end
            4'd6:  begin W_re = 16'sh30FC; W_im = -16'sh7642; end
            4'd7:  begin W_re = 16'sh18F9; W_im = -16'sh7D8A; end
            4'd8:  begin W_re = 16'sh0000; W_im = -16'sh8000; end
            4'd9:  begin W_re = -16'sh18F9; W_im = -16'sh7D8A; end
            4'd10: begin W_re = -16'sh30FC; W_im = -16'sh7642; end
            4'd11: begin W_re = -16'sh471D; W_im = -16'sh6A6E; end
            4'd12: begin W_re = -16'sh5A82; W_im = -16'sh5A82; end
            4'd13: begin W_re = -16'sh6A6E; W_im = -16'sh471D; end
            4'd14: begin W_re = -16'sh7642; W_im = -16'sh30FC; end
            4'd15: begin W_re = -16'sh7D8A; W_im = -16'sh18F9; end
        endcase
    end

endmodule
