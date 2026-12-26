`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_fft32_spectrum.v
//////////////////////////////////////////////////////////////////////////////////

module tb_fft32_spectrum();

    reg         clk;
    reg         rst_n;
    reg         trig_start;
    reg  [1:0]  sw;

    wire        core_start;
    wire        in_valid;
    wire        load_ready;
    wire signed [15:0] x_re;
    wire signed [15:0] x_im;

    wire        out_valid;
    wire [4:0]  bin_idx;
    wire signed [15:0] X_re;
    wire signed [15:0] X_im;
    wire [15:0] mag_out;
    wire [4:0]  peak_bin;
    wire        fft_done;

    signal_rom_gen u_sig_gen (
        .clk        (clk),
        .rst_n      (rst_n),
        .trig_start (trig_start),
        .sw         (sw),
        .load_ready (load_ready),
        .core_start (core_start),
        .in_valid   (in_valid),
        .x_re       (x_re),
        .x_im       (x_im)
    );

    fft32_spectrum_core u_dut (
        .clk        (clk),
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

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        #50000;
        $display("[ERROR - WATCHDOG TIMEOUT]: Mo phong vuot qua thoi gian cho phep, kiem tra FSM!");
        $finish;
    end

    reg [31:0] golden_tc1 [0:31];
    reg [31:0] golden_tc2 [0:31];
    reg [31:0] golden_tc3 [0:31];

    initial begin
        $readmemh("tc1_golden_ref_q15.hex", golden_tc1);
        $readmemh("tc2_golden_ref_q15.hex", golden_tc2);
        $readmemh("tc3_golden_ref_q15.hex", golden_tc3);
    end

    integer load_sample_cnt;
    integer out_sample_cnt;
    integer total_fail;
    real    sum_sig_pow, sum_err_pow, sqnr_db, max_abs_err;
    real    rtl_re_f, rtl_im_f, rtl_mag_f;
    real    ref_re_f, ref_im_f, err_re_f, err_im_f, bin_err;
    reg signed [15:0] ref_re_q15, ref_im_q15;

    always @(posedge clk) begin
        if (core_start)
            load_sample_cnt <= 0;
        else if (in_valid && load_ready)
            load_sample_cnt <= load_sample_cnt + 1;
    end

    always @(posedge clk) begin
        if (core_start) begin
            out_sample_cnt = 0;
            sum_sig_pow    = 0.0;
            sum_err_pow    = 0.0;
            max_abs_err    = 0.0;
        end else if (out_valid) begin
            out_sample_cnt = out_sample_cnt + 1;
            case (sw)
                2'b00: {ref_re_q15, ref_im_q15} = golden_tc1[bin_idx];
                2'b01: {ref_re_q15, ref_im_q15} = golden_tc2[bin_idx];
                default: {ref_re_q15, ref_im_q15} = golden_tc3[bin_idx];
            endcase

            rtl_re_f  = $itor(X_re) / 32768.0;
            rtl_im_f  = $itor(X_im) / 32768.0;
            rtl_mag_f = $itor(mag_out) / 32768.0;

            ref_re_f  = $itor(ref_re_q15) / 32768.0;
            ref_im_f  = $itor(ref_im_q15) / 32768.0;

            err_re_f  = rtl_re_f - ref_re_f;
            err_im_f  = rtl_im_f - ref_im_f;
            bin_err   = $sqrt(err_re_f*err_re_f + err_im_f*err_im_f);

            if (bin_err > max_abs_err)
                max_abs_err = bin_err;

            sum_sig_pow = sum_sig_pow + (ref_re_f*ref_re_f + ref_im_f*ref_im_f);
            sum_err_pow = sum_err_pow + (err_re_f*err_re_f + err_im_f*err_im_f);

            $display("Bin k=%2d | RTL=(%9.6f, %9.6f) | Ref=(%9.6f, %9.6f) | |E[k]|=%9.6f | |X[k]|=%9.6f",
                     bin_idx, rtl_re_f, rtl_im_f, ref_re_f, ref_im_f, bin_err, rtl_mag_f);
        end
    end

    task run_test_case(input [1:0] tc_sw, input [4:0] exp_peak, input [8*40:1] tc_name);
        begin
            $display("===================================================================================");
            $display(" KICH BAN %0d: %0s", tc_sw + 1, tc_name);
            $display("===================================================================================");
            sw = tc_sw;
            @(posedge clk); trig_start <= 1'b1;
            @(posedge clk); trig_start <= 1'b0;

            wait (fft_done == 1'b1);
            @(posedge clk);

            if (sum_err_pow == 0.0)
                sqnr_db = 99.99;
            else
                sqnr_db = 10.0 * $log10(sum_sig_pow / sum_err_pow);

            $display("-----------------------------------------------------------------------------------");
            $display("  + So mau nap vao RAM (Handshake) : %0d / 32 mau", load_sample_cnt);
            $display("  + So bin pho xuat ra (out_valid) : %0d / 32 bin", out_sample_cnt);
            $display("  + Sai so phuc lon nhat max|E[k]| : %9.6f", max_abs_err);
            $display("  + Chi so SQNR dat duoc           : %6.2f dB (Tieu chi: >= 65.00 dB)", sqnr_db);
            $display("  + Peak Bin tim duoc              : k = %0d (Ky vong: k = %0d)", peak_bin, exp_peak);

            if (load_sample_cnt == 32 && out_sample_cnt == 32 && peak_bin == exp_peak && sqnr_db >= 65.0) begin
                $display("  ==> KET LUAN KICH BAN %0d: [PASS]\n", tc_sw + 1);
            end else begin
                $display("  ==> KET LUAN KICH BAN %0d: [FAIL]\n", tc_sw + 1);
                total_fail = total_fail + 1;
            end
            #50;
        end
    endtask

    initial begin
        rst_n      = 1'b0;
        trig_start = 1'b0;
        sw         = 2'b00;
        total_fail = 0;
        #50;
        rst_n      = 1'b1;
        #20;

        run_test_case(2'b00, 5'd3, "Tin hieu da tan chuan (DC + 3kHz + 10kHz)");
        run_test_case(2'b01, 5'd4, "Tin hieu lech bin 3.5kHz + Cua so Hamming");
        run_test_case(2'b10, 5'd6, "Tin hieu 6kHz tron nhieu trang AWGN");

        $display("===================================================================================");
        if (total_fail == 0)
            $display("   TONG KET KIEM CHUNG SELF-CHECKING TESTBENCH: [ALL 3 TEST CASES PASSED!]");
        else
            $display("   TONG KET KIEM CHUNG SELF-CHECKING TESTBENCH: [FAILED VOI %0d LOI]", total_fail);
        $display("===================================================================================");
        #50;
        $finish;
    end

endmodule
