## ============================================================================
## XSCT Script: Program ZedBoard and Run Application
## ============================================================================
## Run from Vitis XSCT console or command line:
##   xsct E:/Vivado/Project/project_1/program_zedboard.tcl
## ============================================================================
## PREREQUISITES:
##   1. ZedBoard connected via USB-JTAG (PROG)
##   2. USB-UART connected, serial terminal open (115200, 8N1)
##   3. Boot mode jumpers set to JTAG (MIO[6:2] = 00000)
## ============================================================================

set bit_file "E:/Vivado/Project/project_1/project_1.runs/impl_1/design_1_wrapper.bit"
set xsa_file "E:/Vivado/Project/project_1/vitis_export/design_1_wrapper.xsa"

# Select the newest ELF between Unified and Classic
set unified_elf "E:/Vivado/Project/project_1/vitis_unified_workspace/sparse_dp_app/build/sparse_dp_app.elf"
set classic_elf "E:/Vivado/Project/project_1/vitis_workspace/sparse_dp_app/Debug/sparse_dp_app.elf"

set elf_file ""
if {[file exists $unified_elf] && [file exists $classic_elf]} {
    if {[file mtime $unified_elf] >= [file mtime $classic_elf]} {
        set elf_file $unified_elf
        puts "Using Vitis Unified ELF (newer): $elf_file"
    } else {
        set elf_file $classic_elf
        puts "Using Vitis Classic ELF (newer): $elf_file"
    }
} elseif {[file exists $unified_elf]} {
    set elf_file $unified_elf
    puts "Using Vitis Unified ELF: $elf_file"
} elseif {[file exists $classic_elf]} {
    set elf_file $classic_elf
    puts "Using Vitis Classic ELF: $elf_file"
} else {
    error "No ELF file found in either workspace!"
}

# Locate ps7_init.tcl
set ps7_tcl "E:/Vivado/Project/project_1/vitis_workspace/sparse_dp_platform/hw/ps7_init.tcl"
if {![file exists $ps7_tcl]} {
    set ps7_tcl "E:/Vivado/Project/project_1/vitis_unified_workspace/sparse_dp_platform/hw/ps7_init.tcl"
}

puts "============================================================"
puts " PROGRAMMING ZEDBOARD"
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

## Select the first A9 core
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
puts " Check serial terminal (115200 baud) for output."
puts "============================================================"
