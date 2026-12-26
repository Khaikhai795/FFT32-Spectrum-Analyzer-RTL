## ============================================================================
## FILE RANG BUOC CHAN VAT LY (XDC) CHO DIGILENT ARTY A7-35T (REV E.0)
## De tai: FFT 32 diem phan tich pho tin hieu (Thiet ke muc RTL)
## ============================================================================

## 1. Xung nhip he thong 100 MHz
set_property -dict {PACKAGE_PIN E3 IOSTANDARD LVCMOS33} [get_ports clk_100mhz]
create_clock -period 10.000 -name sys_clk_pin -waveform {0.000 5.000} -add [get_ports clk_100mhz]

## 2. Nut nhan dieu khien (BTN0: Reset | BTN1: Start)
set_property -dict {PACKAGE_PIN D9 IOSTANDARD LVCMOS33} [get_ports rst_btn]
set_property -dict {PACKAGE_PIN C9 IOSTANDARD LVCMOS33} [get_ports start_btn]

## 3. Cong tac gat chon kich ban tin hieu (SW0, SW1)
set_property -dict {PACKAGE_PIN A8 IOSTANDARD LVCMOS33} [get_ports {sw[0]}]
set_property -dict {PACKAGE_PIN C11 IOSTANDARD LVCMOS33} [get_ports {sw[1]}]

## 4. Den LED don hien thi chi so Peak Bin (LD4..LD7)
set_property -dict {PACKAGE_PIN H5 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN J5 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN T9 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN T10 IOSTANDARD LVCMOS33} [get_ports {led[3]}]

## 5. Cau hinh dien ap nap cau hinh & nen bitstream
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
