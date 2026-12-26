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
├── report/
│   ├── main.pdf                     # Báo cáo hoàn chỉnh (40 trang, biên dịch XeLaTeX)
│   ├── main.tex                     # Tệp nguồn chính của báo cáo LaTeX
│   ├── .latexmkrc                   # Cấu hình biên dịch tự động
│   ├── .vscode/settings.json        # Cấu hình VS Code LaTeX Workshop
│   ├── chapters/                    # Trang bìa, nhận xét, lời cảm ơn, 3 chương & kết luận
│   ├── images/                      # 13 hình ảnh sử dụng trong báo cáo
│   └── ref/ref.bib                  # Tài liệu tham khảo (12 mục IEEEtran)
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

### Xem hoặc biên dịch báo cáo LaTeX
- Xem trực tiếp bản PDF đã biên dịch: [report/main.pdf](report/main.pdf) (40 trang).
- Biên dịch lại từ mã nguồn trong thư mục `report/` bằng **XeLaTeX**:
  ```bash
  xelatex main.tex && bibtex main && xelatex main.tex && xelatex main.tex
  ```
