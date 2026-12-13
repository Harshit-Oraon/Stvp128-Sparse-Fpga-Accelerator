# ==============================================================================
# create_project.tcl - Unified STVP-128 Accelerator (128x128 @ 100 MHz)
# Features: 16-PE SIMD + Bi-Directional DMA (MM2S & S2MM) + 2D Spatial Conv
# ==============================================================================

set proj_dir   "E:/Vivado/Project/project_2/vivado_project"
set ip_repo    "E:/Vivado/Project/project_2/ip_repo"
set rpt_dir    "E:/Vivado/Project/project_2/report"
set xsa_dir    "E:/Vivado/Project/project_2/vitis_export"

file mkdir $rpt_dir
file mkdir $xsa_dir

file delete -force $proj_dir

puts "============================================================"
puts " CREATING UNIFIED STVP-128 PROJECT (ZedBoard xc7z020clg484-1)"
puts "============================================================"

create_project project_2 $proj_dir -part xc7z020clg484-1

# Add IP repository
set_property ip_repo_paths [list $ip_repo] [current_project]
update_ip_catalog -rebuild

# Create Block Design
puts "\n>>> Creating Block Design: design_1..."
create_bd_design "design_1"

# 1. Processing System 7
puts "\n>>> Adding Zynq PS7..."
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0

if {[catch {
    apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
        -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} \
        [get_bd_cells processing_system7_0]
} err]} {
    puts "Applying manual PS preset: $err"
    set_property -dict [list CONFIG.preset {ZedBoard}] [get_bd_cells processing_system7_0]
    make_bd_intf_pins_external [get_bd_intf_pins processing_system7_0/DDR]
    make_bd_intf_pins_external [get_bd_intf_pins processing_system7_0/FIXED_IO]
}

set_property -dict [list \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} \
    CONFIG.PCW_USE_M_AXI_GP0 {1} \
    CONFIG.PCW_USE_S_AXI_HP0 {1} \
    CONFIG.PCW_USE_FABRIC_INTERRUPT {1} \
    CONFIG.PCW_IRQ_F2P_INTR {1} \
    CONFIG.PCW_EN_CLK0_PORT {1} \
    CONFIG.PCW_EN_RST0_PORT {1} \
] [get_bd_cells processing_system7_0]

# 2. Bi-Directional AXI DMA (MM2S Read + S2MM Write-Back)
puts "\n>>> Adding Bi-Directional AXI DMA (MM2S + S2MM)..."
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list \
    CONFIG.c_include_sg {0} \
    CONFIG.c_include_mm2s {1} \
    CONFIG.c_include_s2mm {1} \
    CONFIG.c_m_axis_mm2s_tdata_width {32} \
    CONFIG.c_s_axis_s2mm_tdata_width {32} \
    CONFIG.c_m_axi_mm2s_data_width {32} \
    CONFIG.c_m_axi_s2mm_data_width {32} \
    CONFIG.c_mm2s_burst_size {16} \
    CONFIG.c_s2mm_burst_size {16} \
    CONFIG.c_sg_length_width {23} \
] [get_bd_cells axi_dma_0]

# 3. Custom STVP-128 Accelerator IP
puts "\n>>> Adding Custom STVP-128 IP..."
create_bd_cell -type ip -vlnv user.org:user:sparse_tensor_dma:1.0 sparse_tensor_dma_0

# 4. Processor System Reset
puts "\n>>> Adding Reset Generator..."
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_ps7_0_100M

# 5. AXI Interconnect for GP0 (Control Path)
puts "\n>>> Adding GP0 AXI Interconnect..."
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_gp0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {2}] [get_bd_cells axi_interconnect_gp0]

# 6. SmartConnect for HP0 (High-Speed Data Path: 2 DMA Masters -> 1 HP0 Port)
puts "\n>>> Adding HP0 SmartConnect (2 Slaves -> 1 Master)..."
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 axi_smc_hp0
set_property -dict [list CONFIG.NUM_SI {2}] [get_bd_cells axi_smc_hp0]

# 7. Interrupt Concatenator (3 inputs)
puts "\n>>> Adding Interrupt Concat..."
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {3}] [get_bd_cells xlconcat_0]

# 8. Interface Connections
puts "\n>>> Connecting AXI Interfaces..."

# GP0 -> Interconnect
connect_bd_intf_net [get_bd_intf_pins processing_system7_0/M_AXI_GP0] [get_bd_intf_pins axi_interconnect_gp0/S00_AXI]

# Interconnect M00 -> DMA S_AXI_LITE
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_gp0/M00_AXI] [get_bd_intf_pins axi_dma_0/S_AXI_LITE]

# Interconnect M01 -> Custom IP s00_axi
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_gp0/M01_AXI] [get_bd_intf_pins sparse_tensor_dma_0/s00_axi]

# DMA MM2S (Read) -> SmartConnect S00
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins axi_smc_hp0/S00_AXI]

# DMA S2MM (Write) -> SmartConnect S01
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins axi_smc_hp0/S01_AXI]

# SmartConnect M00 -> PS7 HP0
connect_bd_intf_net [get_bd_intf_pins axi_smc_hp0/M00_AXI] [get_bd_intf_pins processing_system7_0/S_AXI_HP0]

# DMA MM2S Stream -> Custom IP s_axis (Input Stream)
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins sparse_tensor_dma_0/s_axis]

# Custom IP m_axis -> DMA S2MM Stream (Output Stream)
connect_bd_intf_net [get_bd_intf_pins sparse_tensor_dma_0/m_axis] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

# 9. Clock & Reset Connections
puts "\n>>> Connecting Clocks and Resets..."
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK] \
    [get_bd_pins processing_system7_0/S_AXI_HP0_ACLK] \
    [get_bd_pins rst_ps7_0_100M/slowest_sync_clk] \
    [get_bd_pins axi_interconnect_gp0/ACLK] \
    [get_bd_pins axi_interconnect_gp0/S00_ACLK] \
    [get_bd_pins axi_interconnect_gp0/M00_ACLK] \
    [get_bd_pins axi_interconnect_gp0/M01_ACLK] \
    [get_bd_pins axi_dma_0/s_axi_lite_aclk] \
    [get_bd_pins axi_dma_0/m_axi_mm2s_aclk] \
    [get_bd_pins axi_dma_0/m_axi_s2mm_aclk] \
    [get_bd_pins axi_smc_hp0/aclk] \
    [get_bd_pins sparse_tensor_dma_0/s00_axi_aclk] \
    [get_bd_pins sparse_tensor_dma_0/s_axis_aclk] \
    [get_bd_pins sparse_tensor_dma_0/m_axis_aclk]

connect_bd_net [get_bd_pins processing_system7_0/FCLK_RESET0_N] [get_bd_pins rst_ps7_0_100M/ext_reset_in]
connect_bd_net [get_bd_pins rst_ps7_0_100M/interconnect_aresetn] [get_bd_pins axi_interconnect_gp0/ARESETN]

connect_bd_net [get_bd_pins rst_ps7_0_100M/peripheral_aresetn] \
    [get_bd_pins axi_interconnect_gp0/S00_ARESETN] \
    [get_bd_pins axi_interconnect_gp0/M00_ARESETN] \
    [get_bd_pins axi_interconnect_gp0/M01_ARESETN] \
    [get_bd_pins axi_dma_0/axi_resetn] \
    [get_bd_pins axi_smc_hp0/aresetn] \
    [get_bd_pins sparse_tensor_dma_0/s00_axi_aresetn] \
    [get_bd_pins sparse_tensor_dma_0/s_axis_aresetn] \
    [get_bd_pins sparse_tensor_dma_0/m_axis_aresetn]

# 10. Interrupts
puts "\n>>> Connecting Interrupts..."
connect_bd_net [get_bd_pins axi_dma_0/mm2s_introut] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins axi_dma_0/s2mm_introut] [get_bd_pins xlconcat_0/In1]
connect_bd_net [get_bd_pins sparse_tensor_dma_0/irq] [get_bd_pins xlconcat_0/In2]
connect_bd_net [get_bd_pins xlconcat_0/dout] [get_bd_pins processing_system7_0/IRQ_F2P]

# 11. Address Assignment & Validation
puts "\n>>> Assigning Addresses & Validating..."
assign_bd_address
validate_bd_design
save_bd_design

# 12. Create HDL Wrapper
puts "\n>>> Generating HDL Wrapper..."
make_wrapper -files [get_files design_1.bd] -top
add_files -norecurse "$proj_dir/project_2.srcs/sources_1/bd/design_1/hdl/design_1_wrapper.v"
update_compile_order -fileset sources_1
set_property top design_1_wrapper [current_fileset]

generate_target all [get_files design_1.bd]

# 13. Area & Timing Optimization
puts "\n>>> Configuring Optimization Strategies..."
set_property strategy Flow_AreaOptimized_high [get_runs synth_1]
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]

# 14. Launch Implementation to Bitstream
puts "\n>>> Launching Implementation to Bitstream..."
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

set impl_status [get_property STATUS [get_runs impl_1]]
puts "\n============================================================"
puts " IMPLEMENTATION STATUS: $impl_status"
puts "============================================================"

# 15. Export Hardware XSA
puts "\n>>> Exporting Hardware Platform (.xsa)..."
write_hw_platform -fixed -include_bit -force -file "$xsa_dir/sparse_tensor_dma_wrapper.xsa"
puts "Exported XSA: $xsa_dir/sparse_tensor_dma_wrapper.xsa"

# 16. Generate Reports
puts "\n>>> Generating Reports..."
open_run impl_1
report_timing_summary -delay_type min_max -report_unconstrained -check_timing_verbose -max_paths 10 -input_pins -routable_nets -file "$rpt_dir/timing_summary.rpt"
report_utilization -file "$rpt_dir/utilization_summary.rpt"
report_power -file "$rpt_dir/power_summary.rpt"

puts "============================================================"
puts " UNIFIED STVP-128 BUILD COMPLETE!"
puts "============================================================"
