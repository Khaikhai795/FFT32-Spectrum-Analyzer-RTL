# FFT 32 điểm phân tích phổ tín hiệu (MATLAB Golden Model & Verilog RTL)

Đề tài môn **Thực tập cơ sở 2** — **Học viện Kỹ thuật Mật mã (KMA)**, Khoa Điện tử - Vi mạch.

- **Sinh viên thực hiện:** Phạm Quang Khải (`DT070223`)
- **Giảng viên hướng dẫn:** ThS. Nguyễn Thanh Ngọc
- **Công cụ sử dụng:** MATLAB, Xilinx Vivado 2022.2 (`xsim`, Synthesis/Implementation)
- **Chip FPGA mục tiêu:** Xilinx Artix-7 `xc7a35ticsg324-1L` (Digilent Arty A7-35T)

---

## 1. Tổng quan kiến trúc

Thiết kế hiện thực hóa bộ phân tích phổ **FFT 32 điểm** bằng kiến trúc **lặp tại chỗ (In-place Iterative)** theo thuật toán **Cooley–Tukey Radix-2 DIT**:

- **Độ dài FFT:** `N = 32` điểm (`5` tầng, `16` cánh bướm/tầng = `80` phép cánh bướm, giảm `92,2%` phép nhân phức so với DFT trực tiếp).
- **Tần số lấy mẫu quy ước:** `fs = 32 kHz` → độ phân giải tần số `Δf = 1 kHz/bin`.
- **Số học dấu phẩy tĩnh:** Q1.15 bù 2 (16-bit), tích trung gian mở rộng **33-bit**, làm tròn **`+16384`** trước `>>> 15` và làm tròn **`+1`** trước khi chia 2 ở mỗi tầng.
- **Ước lượng biên độ phổ:** Alpha-Max + Beta-Min (`max + (min >> 2) + (min >> 3)`), không tốn DSP; tìm đỉnh `peak_bin` trên dải tần dương `k ∈ [1, 15]`.
- **Độ trễ cố định:** **468 chu kỳ** (`4,68 µs` tại xung nhịp `100 MHz`).

---

## 2. Cấu trúc thư mục

```text
FFT32-Spectrum-Analyzer-RTL/
├── matlab/
│   ├── fft32_golden_model_v2.m      # Golden Model MATLAB (float64 & bit-accurate Q1.15)
│   ├── tc1_input_q15.hex            # 32 mẫu đầu vào Q1.15 (DC + 3 kHz + 10 kHz)
│   ├── tc2_input_q15.hex            # 32 mẫu đầu vào Q1.15 (3,5 kHz + cửa sổ Hamming)
│   ├── tc3_input_q15.hex            # 32 mẫu đầu vào Q1.15 (6 kHz + nhiễu trắng AWGN)
│   ├── tc{1,2,3}_golden_ref_q15.hex # Phổ tham chiếu chuẩn {Re, Im} Q1.15 từ MATLAB
│   └── tc{1,2,3}_golden_rtl_q15.hex # Phổ tham chiếu bit-accurate Q1.15
├── rtl/
│   ├── signal_rom_gen.v             # Module 1: ROM 3 bộ mẫu Q1.15 & bắt tay Handshake
│   ├── control_fsm_addr.v           # Module 2: FSM 11 trạng thái, đảo bit & sinh địa chỉ
│   ├── data_ram_32x32.v             # Module 3: Distributed LUTRAM 32×32-bit (1W/2R)
│   ├── twiddle_rom_16.v             # Module 4: ROM 16 hệ số quay W_32^{0..15} Q1.15
│   ├── butterfly_pe.v               # Module 5: Pipeline 2 tầng (4 DSP48E1), 33-bit làm tròn
│   ├── mag_peak_detect.v            # Module 6: Pipeline 4 tầng αMax+βMin & tìm peak_bin
│   ├── fft32_spectrum_core.v        # Module 7: Đóng gói 5 module lõi FFT
│   └── fft32_fpga_top.v             # Module 8: Top-level (nút nhấn, xung 0,5 s, LED)
├── sim/
│   └── tb_fft32_spectrum.v          # Self-checking Testbench (Watchdog 50 000 ns)
├── constraints/
│   └── arty_a7_35t_fft32.xdc        # Ràng buộc 100 MHz và chân I/O (đã bỏ phần ILA)
├── media/
│   ├── images/                      # 10 ảnh sản phẩm (MATLAB, Vivado XSIM, Synthesis/Timing)
│   └── videos/
│       └── FFT32_Demo_SanPham_Final.mp4 # Video demo sản phẩm hoàn chỉnh (1080p, 30 fps, 03:51, 18,05 MB)
├── report/
│   └── DT070223-Phạm Quang Khải.pdf # Báo cáo hoàn chỉnh (40 trang)
├── .gitignore
└── README.md
```

---

## 3. Kết quả kiểm chứng & tổng hợp

### 3.1. MATLAB Golden Model V2 (so với `float64`)

| Kịch bản kiểm thử | SQNR cắt bit | SQNR làm tròn V2 | Peak Bin | Sai số Alpha-Max cực đại |
|---|---:|---:|---:|---:|
| TC1 (DC + 3 kHz + 10 kHz) | 67,81 dB | **69,91 dB** (+2,10 dB) | 3 | 0,000013 (0,00%) |
| TC2 (3,5 kHz + Hamming) | 65,22 dB | **66,66 dB** (+1,44 dB) | 4 | 0,003254 (3,52%) |
| TC3 (6 kHz + AWGN, `rng(42)`) | 64,77 dB | **67,13 dB** (+2,36 dB) | 6 | 0,006689 (6,24%) |

### 3.2. Self-checking Testbench trên Vivado XSIM (`tb_fft32_spectrum.v`)

Hoàn tất cả 3 kịch bản tại **`14 375 ns`**, **0 lỗi**:

| Kịch bản | Mẫu nạp | Bin xuất | `max\|E[k]\|` | SQNR (dB) | Peak Bin | Kết luận |
|---|---:|---:|---:|---:|---:|---|
| TC1 (Đa tần chuẩn) | 32/32 | 32/32 | 0,000043 | **69,91** | 3 (kỳ vọng 3) | **PASS** |
| TC2 (3,5 kHz + Hamming) | 32/32 | 32/32 | 0,000068 | **65,90** | 4 (kỳ vọng 4) | **PASS** |
| TC3 (6 kHz + AWGN) | 32/32 | 32/32 | 0,000043 | **66,49** | 6 (kỳ vọng 6) | **PASS** |

### 3.3. Tổng hợp & phân tích định thời (`xc7a35ticsg324-1L`, 100 MHz, chưa thêm lõi ILA)

| Thông số | Kết quả |
|---|---:|
| Slice LUTs (tổng hợp `synth_1`) | **441 / 20 800** (`2,12%` — 393 Logic, 48 Distributed RAM) |
| Slice Registers (Flip-Flops) | **377 / 41 600** (`0,91%`, 0 Latch) |
| Block RAM Tile (BRAM) | **0 / 50** (`0,00%`) |
| DSP48E1 Slice | **4 / 90** (`4,44%`) |
| Bonded IOB | 9 / 210 (`4,29%`) |
| BUFGCTRL | 1 / 32 (`3,13%`) |
| Post-Synthesis Timing (`synth_1`) | `WNS = +3,407 ns`, `WHS = +0,139 ns`, `WPWS = +3,750 ns` (`Fmax,synth ≈ 151,68 MHz` ước lượng) |
| Post-Route Timing (`impl_1`) | `WNS = +1,809 ns`, `WHS = +0,016 ns`, `WPWS = +3,750 ns` (`Fmax,route ≈ 122,09 MHz` ước lượng STA) |
| Total On-Chip Power (ước lượng *vectorless*) | **`0,088 W`** (Dynamic `0,027 W`, Static `0,062 W`*; lõi FFT động `0,015 W`) |

---

## 4. Hướng dẫn chạy nhanh

### Chạy MATLAB Golden Model
Mở MATLAB tại thư mục `matlab/` và chạy:
```matlab
fft32_golden_model_v2
```

### Mô phỏng kiểm chứng trên Vivado 2022.2
1. Tạo project Vivado chọn chip `xc7a35ticsg324-1L`.
2. Thêm toàn bộ 8 file trong `rtl/` vào **Design Sources**.
3. Thêm `sim/tb_fft32_spectrum.v` và 3 file `matlab/tc*_golden_ref_q15.hex` vào **Simulation Sources**.
4. Thêm `constraints/arty_a7_35t_fft32.xdc` vào **Constraints** (nếu chạy Synthesis/Implementation).
5. Chạy **Run Simulation → Run Behavioral Simulation** để quan sát log `[ALL 3 TEST CASES PASSED!]` trên Tcl Console.

### Xem báo cáo
- Xem hoặc tải trực tiếp bản PDF hoàn chỉnh (40 trang): [report/DT070223-Phạm Quang Khải.pdf](report/DT070223-Ph%E1%BA%A1m%20Quang%20Kh%E1%BA%A3i.pdf)

---

## 5. Ảnh & Video sản phẩm của đề tài

### 5.1. Kết quả mô phỏng MATLAB Golden Model

- **Kịch bản TC1 (`DC + 3 kHz + 10 kHz`, đỉnh `k = 3`):**  
  *(Lưu ý: ảnh dưới minh họa nhánh cắt cụt bit `SQNR = 67,80 dB`; nhánh làm tròn V2 giữ nguyên dạng phổ và đỉnh `k = 3`, nâng SQNR phổ phức lên `69,91 dB`.)*

  ![Kết quả MATLAB TC1](media/images/matlab_tc1.png)

- **Kịch bản TC2 (`3,5 kHz` + cửa sổ Hamming, đỉnh `k = 4`):**

  ![Kết quả MATLAB TC2](media/images/matlab_tc2.png)

- **Kịch bản TC3 (`6 kHz` + nhiễu trắng AWGN, đỉnh `k = 6`):**

  ![Kết quả MATLAB TC3](media/images/matlab_tc3.png)

- **So sánh tác dụng giảm rò rỉ phổ khi có và không có cửa sổ Hamming (`3,5 kHz`):**

  ![So sánh cửa sổ Hamming](media/images/matlab_hamming_comparison.png)

### 5.2. Kết quả mô phỏng RTL trên Vivado XSIM

- **Giản đồ xung bắt tay Handshake (`core_start`, `in_valid`, `load_ready`) nạp đủ 32 mẫu theo địa chỉ đảo bit:**

  ![Waveform bắt tay Handshake](media/images/sim_wave_handshake.png)

- **Giản đồ xung toàn trình 3 kịch bản TC1, TC2, TC3 (`peak_bin = 3, 4, 6`):**

  ![Waveform toàn trình TC1 TC2 TC3](media/images/sim_wave_tc1_tc2_tc3.png)

- **Kết quả kiểm chứng tự động trên Tcl Console (`ALL 3 TEST CASES PASSED!`):**

  ![Kết quả Tcl Console](media/images/sim_console_log.png)

### 5.3. Kết quả tổng hợp & phân tích định thời lõi FFT thuần (`synth_1`)

- **Bảng tổng hợp tài nguyên (`441 LUT`, `48 LUTRAM`, `377 FF`, `0 BRAM`, `4 DSP48E1`, `9 IO`):**

  ![Tổng hợp tài nguyên synth_1](media/images/vivado_util_summary.png)

- **Phân bố tài nguyên theo phân cấp (`u_fft32_spectrum_core`: `359 LUT / 338 FF / 4 DSP`, `u_signal_rom_gen`: `46 LUT / 9 FF`, `dbg_hub` & `u_ila_0`: `0`):**

  ![Phân cấp tài nguyên synth_1](media/images/vivado_util_hierarchy.png)

- **Báo cáo định thời sau tổng hợp (`WNS = +3,407 ns`, `WHS = +0,139 ns`, `WPWS = +3,750 ns`, `0/1 352` điểm cuối vi phạm):**

  ![Báo cáo định thời synth_1](media/images/vivado_timing_summary.png)

### 5.4. Video minh họa sản phẩm

- **Xem trực tiếp trên YouTube:** https://youtu.be/sX0o6JZVPV8
- **Xem / tải trên GitHub:** [FFT32_Demo_SanPham_Final.mp4 (`1080p`, `30 fps`, `03:51`, `18,05 MB`)](media/videos/FFT32_Demo_SanPham_Final.mp4)
- **Liên kết tải trực tiếp (raw):** https://github.com/Khaikhai795/FFT32-Spectrum-Analyzer-RTL/raw/main/media/videos/FFT32_Demo_SanPham_Final.mp4

[![Xem video demo sản phẩm FFT 32 điểm trên YouTube](https://img.youtube.com/vi/sX0o6JZVPV8/hqdefault.jpg)](https://youtu.be/sX0o6JZVPV8)

| Khoảng thời gian | Nội dung chính |
| :---: | :--- |
| **`00:00 – 00:04`** | Intro đề tài & thông tin Học viện Kỹ thuật Mật mã |
| **`00:04 – 00:23`** | Tổng quan kho mã nguồn GitHub |
| **`00:23 – 01:27`** | MATLAB Golden Model V2 (TC1, TC2 + Hamming, TC3 + AWGN & xuất `.hex`) |
| **`01:27 – 03:20`** | Vivado 2022.2 (8 module RTL, Tcl Console `ALL 3 TEST CASES PASSED!`, Waveform Handshake & `MAG_OUT`) |
| **`03:20 – 03:47`** | Demo thực tế trên Kit Digilent Arty A7-35T (`SW[1:0]` → 4 LED `LD7..LD4` hiển thị `peak_bin`: `3 → 4 → 6 → 3`) |
| **`03:47 – 03:51`** | Outro tổng kết kết quả |


