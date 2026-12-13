# ==============================================================================
# rebuild_unified.tcl - Re-implement STVP-128 with Pipelined Vision Engine
# ==============================================================================

set proj_file "E:/Vivado/Project/project_2/vivado_project/project_2.xpr"
set rpt_dir   "E:/Vivado/Project/project_2/report"
set xsa_dir   "E:/Vivado/Project/project_2/vitis_export"

open_project $proj_file
config_ip_cache -clear_output_repo
update_ip_catalog -rebuild
open_bd_design [get_files design_1.bd]

set ips_to_upgrade [get_ips -filter {UPGRADE_VERSIONS != ""}]
if {[llength $ips_to_upgrade] > 0} {
    upgrade_ip $ips_to_upgrade
}

validate_bd_design
save_bd_design

reset_target all [get_files design_1.bd]
generate_target all [get_files design_1.bd]

reset_run synth_1
reset_run impl_1

set_property strategy Flow_AreaOptimized_high [get_runs synth_1]
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]

launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

set impl_status [get_property STATUS [get_runs impl_1]]
puts "\n============================================================"
puts " IMPLEMENTATION STATUS: $impl_status"
puts "============================================================"

write_hw_platform -fixed -include_bit -force -file "$xsa_dir/sparse_tensor_dma_wrapper.xsa"
puts "Exported XSA: $xsa_dir/sparse_tensor_dma_wrapper.xsa"

open_run impl_1
report_timing_summary -delay_type min_max -report_unconstrained -check_timing_verbose -max_paths 10 -input_pins -routable_nets -file "$rpt_dir/timing_summary.rpt"
report_utilization -file "$rpt_dir/utilization_summary.rpt"
report_power -file "$rpt_dir/power_summary.rpt"

puts "============================================================"
puts " STVP-128 RE-IMPLEMENTATION COMPLETE!"
puts "============================================================"

