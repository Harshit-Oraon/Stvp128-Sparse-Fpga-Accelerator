# Open Project
open_project E:/Vivado/Project/project_2/vivado_project/project_2.xpr

# Open BD
open_bd_design [get_files design_1.bd]

# Enable UART 1 on MIO 48-49 for ZedBoard USB-UART (PuTTY)
puts "\n>>> Configuring PS7 UART 1 on MIO 48-49..."
set_property -dict [list \
    CONFIG.PCW_EN_UART1 {1} \
    CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49} \
    CONFIG.PCW_UART1_GRP_FULL_ENABLE {0} \
    CONFIG.PCW_UART_PERIPHERAL_FREQMHZ {50} \
    CONFIG.PCW_UART_PERIPHERAL_VALID {1} \
] [get_bd_cells processing_system7_0]

# Validate & Save
validate_bd_design
save_bd_design

# Generate targets
puts "\n>>> Generating BD targets..."
generate_target all [get_files design_1.bd]

# Reset runs and re-run synthesis & implementation to bitstream
puts "\n>>> Launching Implementation to Bitstream..."
reset_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

puts "\n>>> Checking implementation run status..."
set run_status [get_property STATUS [get_runs impl_1]]
puts "Run Status: $run_status"

if {$run_status == "write_bitstream Complete!"} {
    puts "\n>>> Exporting Updated Hardware Platform (XSA)..."
    file mkdir E:/Vivado/Project/project_2/vitis_export
    write_hw_platform -fixed -include_bit -force -file E:/Vivado/Project/project_2/vitis_export/sparse_tensor_dma_wrapper.xsa
    puts "SUCCESS: XSA exported with UART 1 enabled!"
} else {
    puts "ERROR: Implementation failed with status: $run_status"
}

close_project

