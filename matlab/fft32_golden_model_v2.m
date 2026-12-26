%% ========================================================================
%  MO HINH THAM CHIEU CHUAN (GOLDEN MODEL V2) - FFT 32 DIEM PHAN TICH PHO
%  Sinh vien thuc hien: Pham Quang Khai
%% ========================================================================
clc; clear; close all;

N  = 32;
fs = 32000;
df = fs / N;
n  = 0:(N-1);
k  = 0:(N-1);
SCALE_Q15 = 32768;

r = 0:(N/2 - 1);
W_float  = exp(-1j * 2 * pi * r / N);
W_re_q15 = min(max(round(real(W_float) * SCALE_Q15), -32768), 32767);
W_im_q15 = min(max(round(imag(W_float) * SCALE_Q15), -32768), 32767);

x_tc1_flt = 0.25 + 0.5*cos(2*pi*3*n/N) + 0.25*sin(2*pi*10*n/N);
x_tc1_q15 = min(max(round(x_tc1_flt * SCALE_Q15), -32768), 32767);

x_leak_raw = 0.8 * cos(2*pi*3.5*n/N);
w_hamming  = 0.54 - 0.46 * cos(2*pi*n/(N-1));
x_tc2_flt  = x_leak_raw .* w_hamming;
x_tc2_q15  = min(max(round(x_tc2_flt * SCALE_Q15), -32768), 32767);

rng(42);
x_tc3_flt = 0.5 * cos(2*pi*6*n/N) + 0.11 * randn(1, N);
x_tc3_flt = min(max(x_tc3_flt, -0.95), 0.95);
x_tc3_q15 = min(max(round(x_tc3_flt * SCALE_Q15), -32768), 32767);

tc_inputs = {x_tc1_q15, x_tc2_q15, x_tc3_q15};
tc_names  = {'TC1 (Da tan chuan)', 'TC2 (Lech bin + Hamming)', 'TC3 (Nhieu trang AWGN)'};

fprintf('========================================================================================\n');
fprintf(' BANG TONG HOP KET QUA KIEM CHUNG SQNR & SAI SO ALPHA-MAX TREN CA 3 KICH BAN\n');
fprintf('========================================================================================\n');
fprintf('Kich ban                 | SQNR (Cut bit) | SQNR (Round V2) | Peak Bin | Max Err AlphaMax\n');
fprintf('----------------------------------------------------------------------------------------\n');

for tc = 1:3
    x_q15 = tc_inputs{tc};
    X_ref = fft(double(x_q15) / SCALE_Q15, N) / N;
    
    [re_cut, im_cut, ~, ~]          = run_fft32_rtl_v2(x_q15, zeros(1,N), W_re_q15, W_im_q15, false);
    [re_rnd, im_rnd, mag_rnd, pk_b] = run_fft32_rtl_v2(x_q15, zeros(1,N), W_re_q15, W_im_q15, true);
    
    X_rtl_cut = (double(re_cut) + 1j*double(im_cut)) / SCALE_Q15;
    X_rtl_rnd = (double(re_rnd) + 1j*double(im_rnd)) / SCALE_Q15;
    
    sqnr_cut = 10 * log10(sum(abs(X_ref).^2) / sum(abs(X_ref - X_rtl_cut).^2));
    sqnr_rnd = 10 * log10(sum(abs(X_ref).^2) / sum(abs(X_ref - X_rtl_rnd).^2));
    
    mag_exact   = abs(X_rtl_rnd);
    mag_approx  = double(mag_rnd) / SCALE_Q15;
    max_mag_err = max(abs(mag_exact - mag_approx));
    
    fprintf('%-24s |    %6.2f dB   |     %6.2f dB   |  k = %2d  |     %.6f\n', ...
        tc_names{tc}, sqnr_cut, sqnr_rnd, pk_b, max_mag_err);
    
    save_hex16(sprintf('tc%d_input_q15.hex', tc), x_q15);
    ref_re_q15 = min(max(round(real(X_ref) * SCALE_Q15), -32768), 32767);
    ref_im_q15 = min(max(round(imag(X_ref) * SCALE_Q15), -32768), 32767);
    save_hex32_complex(sprintf('tc%d_golden_ref_q15.hex', tc), ref_re_q15, ref_im_q15);
end
fprintf('========================================================================================\n');

function [X_re_out, X_im_out, mag_out, peak_bin] = run_fft32_rtl_v2(x_re_in, x_im_in, W_re, W_im, use_rounding)
    N = 32;
    ram_re = int64(zeros(1, N));
    ram_im = int64(zeros(1, N));

    for n_idx = 0:(N-1)
        rev_addr = bitget(n_idx,1)*16 + bitget(n_idx,2)*8 + bitget(n_idx,3)*4 + bitget(n_idx,4)*2 + bitget(n_idx,5);
        ram_re(rev_addr + 1) = int64(x_re_in(n_idx + 1));
        ram_im(rev_addr + 1) = int64(x_im_in(n_idx + 1));
    end

    for stage = 0:4
        for bf_idx = 0:15
            switch stage
                case 0, addr_p = bf_idx*2; addr_q = bf_idx*2 + 1; tw_addr = 0;
                case 1, hb = floor(bf_idx/2); lb = mod(bf_idx,2); addr_p = hb*4+lb; addr_q = hb*4+2+lb; tw_addr = lb*8;
                case 2, hb = floor(bf_idx/4); lb = mod(bf_idx,4); addr_p = hb*8+lb; addr_q = hb*8+4+lb; tw_addr = lb*4;
                case 3, hb = floor(bf_idx/8); lb = mod(bf_idx,8); addr_p = hb*16+lb; addr_q = hb*16+8+lb; tw_addr = lb*2;
                case 4, addr_p = bf_idx; addr_q = bf_idx + 16; tw_addr = bf_idx;
            end

            Ar = ram_re(addr_p+1); Ai = ram_im(addr_p+1);
            Br = ram_re(addr_q+1); Bi = ram_im(addr_q+1);
            Wr = int64(W_re(tw_addr+1)); Wi = int64(W_im(tw_addr+1));

            if use_rounding
                Pr = floor(double(Br*Wr - Bi*Wi + 16384) / 32768);
                Pi = floor(double(Br*Wi + Bi*Wr + 16384) / 32768);
                ram_re(addr_p+1) = floor(double(Ar + Pr + 1) / 2);
                ram_im(addr_p+1) = floor(double(Ai + Pi + 1) / 2);
                ram_re(addr_q+1) = floor(double(Ar - Pr + 1) / 2);
                ram_im(addr_q+1) = floor(double(Ai - Pi + 1) / 2);
            else
                Pr = floor(double(Br*Wr - Bi*Wi) / 32768);
                Pi = floor(double(Br*Wi + Bi*Wr) / 32768);
                ram_re(addr_p+1) = floor(double(Ar + Pr) / 2);
                ram_im(addr_p+1) = floor(double(Ai + Pi) / 2);
                ram_re(addr_q+1) = floor(double(Ar - Pr) / 2);
                ram_im(addr_q+1) = floor(double(Ai - Pi) / 2);
            end
        end
    end

    X_re_out = int16(ram_re);
    X_im_out = int16(ram_im);
    mag_out  = uint16(zeros(1, N));
    max_mag  = 0; peak_bin = 0;

    for idx = 0:(N-1)
        abs_r = abs(int64(X_re_out(idx+1)));
        abs_i = abs(int64(X_im_out(idx+1)));
        val_max = max(abs_r, abs_i);
        val_min = min(abs_r, abs_i);
        mag_est = val_max + floor(double(val_min)/4) + floor(double(val_min)/8);
        mag_out(idx+1) = uint16(mag_est);
        if (idx >= 1 && idx <= 15) && (mag_est > max_mag)
            max_mag  = mag_est;
            peak_bin = idx;
        end
    end
end

function save_hex16(filename, data_q15)
    fid = fopen(filename, 'w');
    for i = 1:length(data_q15)
        fprintf(fid, '%04X\n', typecast(int16(data_q15(i)), 'uint16'));
    end
    fclose(fid);
end

function save_hex32_complex(filename, re_q15, im_q15)
    fid = fopen(filename, 'w');
    for i = 1:length(re_q15)
        fprintf(fid, '%04X%04X\n', typecast(int16(re_q15(i)), 'uint16'), typecast(int16(im_q15(i)), 'uint16'));
    end
    fclose(fid);
end
