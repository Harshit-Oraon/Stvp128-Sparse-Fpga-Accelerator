## ============================================================================
## Vivado TCL Script: Build Sparse Dot Product Accelerator for ZedBoard
## ============================================================================
## This script:
##   1. Opens the existing project
##   2. Configures IP repository and refreshes IP catalog
##   3. Creates a Zynq PS + Custom IP Block Design with DDR & FIXED_IO
##   4. Generates Block Design output products and top wrapper
##   5. Adds constraints
##   6. Runs Synthesis, Implementation, and Bitstream Generation
##   7. Exports hardware (.xsa) for Vitis
## ============================================================================

puts "============================================================"
puts " SPARSE DOT PRODUCT ACCELERATOR - FULL BUILD SCRIPT"
puts " Target: ZedBoard (xc7z020clg484-1)"
puts "============================================================"

## ============================================================================
## 1. OPEN PROJECT
## ============================================================================

puts "\n>>> Opening project..."
open_project E:/Vivado/Project/project_1/project_1.xpr

## ============================================================================
## 2. SET IP REPOSITORY PATH
## ============================================================================

puts "\n>>> Setting IP repository path..."
set_property ip_repo_paths {E:/Vivado/Project/ip_repo/sparse_dot_product_axi_1_0} [current_project]
update_ip_catalog -rebuild

## ============================================================================
## 3. CREATE BLOCK DESIGN
## ============================================================================

puts "\n>>> Preparing Block Design..."

# Close open block design if any
if {[llength [get_bd_designs -quiet design_1]] > 0} {
    close_bd_design [get_bd_designs design_1]
}

# Remove existing BD file from project if present to build fresh
set existing_bd [get_files -quiet *design_1.bd]
if {$existing_bd ne ""} {
    puts "   Removing previous block design to ensure clean build..."
    remove_files $existing_bd
    file delete -force E:/Vivado/Project/project_1/project_1.srcs/sources_1/bd/design_1
    file delete -force E:/Vivado/Project/project_1/project_1.gen/sources_1/bd/design_1
}

# Clear any cached IP output
file delete -force E:/Vivado/Project/project_1/project_1.cache/ip

puts "\n>>> Creating new Block Design: design_1..."
create_bd_design "design_1"

## ============================================================================
## 3a. ADD ZYNQ PROCESSING SYSTEM
## ============================================================================

puts "\n>>> Adding ZYNQ PS..."
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0

# Apply ZedBoard board preset & make DDR and FIXED_IO external
if {[catch {
    apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
        -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} \
        [get_bd_cells processing_system7_0]
} err]} {
    puts "Note on PS automation: $err. Applying manual preset..."
    set_property -dict [list CONFIG.preset {ZedBoard}] [get_bd_cells processing_system7_0]
    make_bd_intf_pins_external [get_bd_intf_pins processing_system7_0/DDR]
    make_bd_intf_pins_external [get_bd_intf_pins processing_system7_0/FIXED_IO]
}

# Ensure AXI Master GP0 and 50MHz fabric clock are enabled
set_property -dict [list \
    CONFIG.PCW_USE_M_AXI_GP0 {1} \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {50} \
    CONFIG.PCW_EN_CLK0_PORT {1} \
    CONFIG.PCW_EN_RST0_PORT {1} \
    CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
] [get_bd_cells processing_system7_0]

## ============================================================================
## 3b. ADD CUSTOM SPARSE DOT PRODUCT AXI IP
## ============================================================================

puts "\n>>> Adding Sparse Dot Product AXI IP..."
create_bd_cell -type ip -vlnv xilinx.com:user:sparse_dot_product_axi:1.0 sparse_dot_product_axi_0
catch {set_property -dict [list CONFIG.FREQ_HZ {50000000}] [get_bd_intf_pins sparse_dot_product_axi_0/S00_AXI]}
catch {set_property -dict [list CONFIG.FREQ_HZ {50000000}] [get_bd_pins sparse_dot_product_axi_0/s00_axi_aclk]}

## ============================================================================
## 3c. ADD AXI INTERCONNECT
## ============================================================================

puts "\n>>> Adding AXI Interconnect..."
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

set_property -dict [list \
    CONFIG.NUM_MI {1} \
    CONFIG.NUM_SI {1} \
] [get_bd_cells axi_interconnect_0]

## ============================================================================
## 3d. ADD PROCESSOR SYSTEM RESET
## ============================================================================

puts "\n>>> Adding Processor System Reset..."
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

## ============================================================================
## 3e. CONNECT CLOCKS AND RESETS
## ============================================================================

puts "\n>>> Connecting clocks and resets..."

# FCLK_CLK0 -> all clock inputs
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins axi_interconnect_0/ACLK]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins axi_interconnect_0/S00_ACLK]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins axi_interconnect_0/M00_ACLK]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins sparse_dot_product_axi_0/s00_axi_aclk]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins proc_sys_reset_0/slowest_sync_clk]

# FCLK_RESET0_N -> proc_sys_reset
connect_bd_net [get_bd_pins processing_system7_0/FCLK_RESET0_N] \
    [get_bd_pins proc_sys_reset_0/ext_reset_in]

# proc_sys_reset interconnect_aresetn -> interconnect
connect_bd_net [get_bd_pins proc_sys_reset_0/interconnect_aresetn] \
    [get_bd_pins axi_interconnect_0/ARESETN]

# proc_sys_reset peripheral_aresetn -> slave + interconnect ports
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] \
    [get_bd_pins sparse_dot_product_axi_0/s00_axi_aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] \
    [get_bd_pins axi_interconnect_0/S00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] \
    [get_bd_pins axi_interconnect_0/M00_ARESETN]

## ============================================================================
## 3f. CONNECT AXI DATA PATH
## ============================================================================

puts "\n>>> Connecting AXI data path..."

# PS GP0 Master -> Interconnect Slave
connect_bd_intf_net [get_bd_intf_pins processing_system7_0/M_AXI_GP0] \
    [get_bd_intf_pins axi_interconnect_0/S00_AXI]

# Interconnect Master -> Custom IP Slave
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] \
    [get_bd_intf_pins sparse_dot_product_axi_0/S00_AXI]

## ============================================================================
## 3g. ASSIGN ADDRESS SPACE
## ============================================================================

puts "\n>>> Assigning address space..."
create_bd_addr_seg -range 0x00001000 -offset 0x43C00000 \
    [get_bd_addr_spaces processing_system7_0/Data] \
    [get_bd_addr_segs sparse_dot_product_axi_0/S00_AXI/S00_AXI_reg] \
    SEG_sparse_dot_product_axi_0_S00_AXI_reg

## ============================================================================
## 3h. VALIDATE AND SAVE BLOCK DESIGN
## ============================================================================

puts "\n>>> Validating Block Design..."
validate_bd_design

puts "\n>>> Saving Block Design..."
save_bd_design

## ============================================================================
## 3i. GENERATE OUTPUT PRODUCTS & TOP HDL WRAPPER
## ============================================================================

puts "\n>>> Generating Block Design target files..."
set bd_file [get_files E:/Vivado/Project/project_1/project_1.srcs/sources_1/bd/design_1/design_1.bd]
generate_target all $bd_file

puts "\n>>> Creating HDL wrapper..."
make_wrapper -files $bd_file -top
set wrapper_file E:/Vivado/Project/project_1/project_1.gen/sources_1/bd/design_1/hdl/design_1_wrapper.v
if {[get_files -quiet *design_1_wrapper.v] eq ""} {
    add_files -norecurse $wrapper_file
}

set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1

## ============================================================================
## 4. ADD CONSTRAINTS FILE
## ============================================================================

puts "\n>>> Adding constraints..."
if {[get_files -quiet *zedboard_constraints.xdc] eq ""} {
    add_files -fileset constrs_1 -norecurse \
        E:/Vivado/Project/project_1/project_1.srcs/constrs_1/new/zedboard_constraints.xdc
}

## ============================================================================
## 5. RUN SYNTHESIS
## ============================================================================

puts "\n>>> Launching Synthesis..."
foreach r [get_runs -quiet design_1*synth_1] {
    reset_run $r
}
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1

if {[get_property STATUS [get_runs synth_1]] ne "synth_design Complete!"} {
    puts "ERROR: Synthesis FAILED!"
    puts "Status: [get_property STATUS [get_runs synth_1]]"
    return -code error "Synthesis failed"
}
puts ">>> Synthesis COMPLETED successfully."

## ============================================================================
## 6. RUN IMPLEMENTATION
## ============================================================================

puts "\n>>> Launching Implementation..."
reset_run impl_1
launch_runs impl_1 -jobs 4
wait_on_run impl_1

set impl_status [get_property STATUS [get_runs impl_1]]
if {![string match "route_design Complete*" $impl_status]} {
    puts "ERROR: Implementation FAILED!"
    puts "Status: $impl_status"
    return -code error "Implementation failed"
}
puts ">>> Implementation COMPLETED successfully ($impl_status)."

## ============================================================================
## 7. GENERATE BITSTREAM
## ============================================================================

puts "\n>>> Generating Bitstream..."
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1

set bit_status [get_property STATUS [get_runs impl_1]]
if {![string match "*write_bitstream Complete*" $bit_status]} {
    puts "ERROR: Bitstream Generation FAILED!"
    puts "Status: $bit_status"
    return -code error "Bitstream generation failed"
}
puts ">>> Bitstream Generation COMPLETED successfully."

## ============================================================================
## 8. EXPORT HARDWARE FOR VITIS (.xsa)
## ============================================================================

puts "\n>>> Exporting hardware platform (.xsa) for Vitis..."

file mkdir E:/Vivado/Project/project_1/vitis_export

write_hw_platform -fixed -include_bit -force \
    E:/Vivado/Project/project_1/vitis_export/design_1_wrapper.xsa

puts ">>> Hardware exported to: E:/Vivado/Project/project_1/vitis_export/design_1_wrapper.xsa"

## ============================================================================
## 9. SUMMARY
## ============================================================================

puts ""
puts "============================================================"
puts " BUILD COMPLETE!"
puts "============================================================"
puts ""
puts " Bitstream:  project_1.runs/impl_1/design_1_wrapper.bit"
puts " XSA File:   vitis_export/design_1_wrapper.xsa"
puts "============================================================"
