## ============================================================================
## XSCT Script: Program ZedBoard and Run Project 2 (128x128 DMA Accelerator)
## ============================================================================
## Run from Vitis XSCT console or command line:
##   E:\Vivado\Vitis\2023.2\bin\xsct.bat E:\Vivado\Project\project_2\program_zedboard.tcl
## ============================================================================

set bit_file "E:/Vivado/Project/project_2/vivado_project/project_2.runs/impl_1/design_1_wrapper.bit"
set xsa_file "E:/Vivado/Project/project_2/vitis_export/sparse_tensor_dma_wrapper.xsa"
set elf_file "E:/Vivado/Project/project_2/vitis_unified_workspace/sparse_tensor_app/build/sparse_tensor_app.elf"
set ps7_tcl  "E:/Vivado/Project/project_2/vitis_unified_workspace/sparse_tensor_app/_ide/psinit/ps7_init.tcl"

puts "============================================================"
puts " PROGRAMMING ZEDBOARD - PROJECT 2: 128x128 DMA ACCELERATOR"
puts " Bitstream: $bit_file"
puts " ELF:       $elf_file"
puts "============================================================"

## Connect to target
puts "\n>>> Connecting to target..."
connect

## Reset the system
puts "\n>>> Resetting system..."
targets -set -filter {name =~ "APU*"}
rst -system
after 1000

## Select Cortex-A9 Core 0
puts "\n>>> Selecting Cortex-A9 #0..."
targets -set -filter {name =~ "*A9*#0"}

## Program FPGA
puts "\n>>> Programming FPGA with bitstream..."
fpga -file $bit_file

## Load hardware description
puts "\n>>> Loading hardware description..."
loadhw -hw $xsa_file -mem-ranges [list {0x40000000 0xBFFFFFFF}]

## Enable forced memory access for PS init
configparams force-mem-access 1

## Run PS7 initialization
puts "\n>>> Running PS7 initialization..."
source $ps7_tcl
ps7_init
ps7_post_config

## Disable forced memory access
configparams force-mem-access 0

## Download the application ELF
puts "\n>>> Downloading application ELF..."
dow $elf_file

## Run the application
puts "\n>>> Running application..."
con

puts ""
puts "============================================================"
puts " APPLICATION RUNNING ON ZEDBOARD!"
puts " Check serial terminal (COM port, 115200 baud) for output."
puts "============================================================"

