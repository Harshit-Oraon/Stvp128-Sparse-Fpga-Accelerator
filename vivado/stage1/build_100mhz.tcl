# ==============================================================================
# build_100mhz.tcl - Force Fresh Re-Synthesis for 100 MHz & Minimal Resources
# ==============================================================================

set proj_file "E:/Vivado/Project/project_1/project_1.xpr"
set rpt_dir   "E:/Vivado/Project/project_1/report/report_100mhz"
set xsa_file  "E:/Vivado/Project/project_1/vitis_export/design_1_wrapper.xsa"

puts "============================================================"
puts " OPENING VIVADO PROJECT: $proj_file"
puts "============================================================"
open_project $proj_file

# Clear IP cache to ensure no stale netlists are reused
puts "\n>>> Clearing IP Cache..."
config_ip_cache -clear_output_repo

# Update IP Catalog with the new version 1.1 (Pipelined + Distributed RAM)
puts "\n>>> Updating IP Catalog..."
update_ip_catalog -rebuild

# Open Block Design
puts "\n>>> Opening Block Design..."
open_bd_design [get_files design_1.bd]

# Set PS Clock to 100 MHz
puts "\n>>> Ensuring PS FCLK_CLK0 is 100 MHz..."
set_property -dict [list CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100}] [get_bd_cells processing_system7_0]

# Upgrade IP instances
puts "\n>>> Upgrading IP instances to v1.1..."
set ips_to_upgrade [get_ips -filter {UPGRADE_VERSIONS != ""}]
if {[llength $ips_to_upgrade] > 0} {
    puts "Upgrading IPs: $ips_to_upgrade"
    upgrade_ip $ips_to_upgrade
} else {
    puts "Forcing update on sparse_dot_product_axi_0..."
    catch { upgrade_ip [get_ips design_1_sparse_dot_product_axi_0_0] }
}

# Validate and Save BD
puts "\n>>> Validating Block Design..."
validate_bd_design
save_bd_design

# Reset and Regenerate BD targets
puts "\n>>> Resetting and Regenerating Block Design Targets..."
reset_target all [get_files design_1.bd]
generate_target all [get_files design_1.bd]

# Reset runs
puts "\n>>> Resetting Synthesis & Implementation runs..."
reset_run synth_1
reset_run impl_1

# Launch Implementation with Area Optimization
puts "\n>>> Launching Area-Optimized Synthesis and Implementation (100 MHz)..."
set_property strategy Flow_AreaOptimized_high [get_runs synth_1]
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]

launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1

# Check implementation status
set impl_status [get_property STATUS [get_runs impl_1]]
puts "\n============================================================"
puts " IMPLEMENTATION STATUS: $impl_status"
puts "============================================================"

# Open implemented design to generate timing, utilization, and power reports
open_run impl_1

puts "\n>>> Generating 100 MHz Timing Report..."
report_timing_summary -delay_type min_max -report_unconstrained -check_timing_verbose -max_paths 10 -input_pins -routable_nets -file "$rpt_dir/timing_100mhz.rpt"

puts "\n>>> Generating 100 MHz Utilization Report..."
report_utilization -file "$rpt_dir/utilization_100mhz.rpt"

puts "\n>>> Generating 100 MHz Power Report..."
report_power -file "$rpt_dir/power_100mhz.rpt"

# Export Hardware XSA
puts "\n>>> Exporting 100 MHz Hardware Platform (.xsa)..."
write_hw_platform -fixed -include_bit -force -file $xsa_file

puts "\n============================================================"
puts " 100 MHz IMPLEMENTATION & EXPORT COMPLETE!"
puts " Bitstream: E:/Vivado/Project/project_1/project_1.runs/impl_1/design_1_wrapper.bit"
puts " XSA:       $xsa_file"
puts " Reports:   $rpt_dir"
puts "============================================================"

close_project
