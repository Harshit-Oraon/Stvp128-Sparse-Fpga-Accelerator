## ============================================================================
## XSCT TCL SCRIPT 3: RUN REAL AUDIO PROCESSING (SPOKEN DIGIT '7' ZERO-GATING)
## ============================================================================
## Usage:
##   E:\Vivado\Vitis\2023.2\bin\xsct.bat E:\Vivado\Project\project_2\run_audio.tcl
## ============================================================================

set bit_file "E:/Vivado/Project/project_2/vivado_project/project_2.runs/impl_1/design_1_wrapper.bit"
set elf_file "E:/Vivado/Project/project_2/vitis_unified_workspace/sparse_tensor_app/build/sparse_tensor_app.elf"
set ps7_tcl  "E:/Vivado/Project/project_2/vitis_unified_workspace/sparse_tensor_app/_ide/psinit/ps7_init.tcl"
set py_cmd   "C:/Users/HARSHIT ORAON/AppData/Local/Programs/Python/Python312/python.exe"
set gui_py   "E:/Vivado/Project/project_2/gui/gui_audio_viewer.py"

puts "\n================================================================================"
puts "  XSCT DEMO 3: REAL VOICE AUDIO AI RECOGNITION (DIGIT '7' ZERO-GATING)"
puts "  Bitstream : $bit_file"
puts "  Executable: $elf_file"
puts "================================================================================"

## 1. Connect
puts "\n>>> (1/6) Connecting to ZedBoard JTAG target..."
connect
catch {targets 1; rst -srst; after 1000}

## 2. Reset APU
puts "\n>>> (2/6) Resetting system..."
targets -set -filter {name =~ "APU*"}
rst -system
after 1000

## 3. Stop Core 0
puts "\n>>> (3/6) Stopping Cortex-A9 Core 0..."
targets -set -filter {name =~ "*A9*#0"}
stop

## 4. Program FPGA Bitstream
puts "\n>>> (4/6) Programming FPGA with bitstream..."
fpga -file $bit_file

## 5. Initialize PS7 Clocks, DDR, and MIO UART
puts "\n>>> (5/6) Initializing PS7 subsystem..."
source $ps7_tcl
ps7_init
ps7_post_config

## 6. Download ELF and run Mode 3
puts "\n>>> (6/6) Downloading ELF and setting Mode 3 (AUDIO PROCESSING)..."
dow $elf_file

## Set Mailbox at 0x10000000 to Mode 3 (Audio)
mwr 0x10000000 3

## Resume processor execution
puts "\n>>> Starting target execution on Cortex-A9 #0..."
con

puts "\n================================================================================"
puts {  [SUCCESS] Mode 3 (Real Audio Voice AI) is running on ZedBoard!}
puts {  Check PuTTY (115200 baud) for detailed Input -> Process -> Output -> Table.}
puts {  Now opening Before vs After Audio Waveform & Spectrogram GUI...}
puts "================================================================================"

## Launch Audio GUI Viewer using System Python 3.12 (asynchronous background process)
set env(TCL_LIBRARY) "C:/Users/HARSHIT ORAON/AppData/Local/Programs/Python/Python312/tcl/tcl8.6"
set env(TK_LIBRARY)  "C:/Users/HARSHIT ORAON/AppData/Local/Programs/Python/Python312/tcl/tk8.6"
exec $py_cmd $gui_py &
puts ">>> GUI Before/After Audio Window launched successfully!"
