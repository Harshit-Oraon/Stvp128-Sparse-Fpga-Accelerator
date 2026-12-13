# ==============================================================================
# package_ip.tcl - Package Sparse Tensor DMA Accelerator IP
# ==============================================================================
set ip_dir  "E:/Vivado/Project/project_2/ip_repo/sparse_tensor_dma_v1_0"
set prj_dir "E:/Vivado/Project/project_2/ip_pack_temp"

file delete -force $prj_dir

create_project ip_pack_temp $prj_dir -part xc7z020clg484-1

add_files [list \
    "$ip_dir/hdl/sparse_stream_core.v" \
    "$ip_dir/hdl/sparse_tensor_dma_v1_0_S00_AXI.v" \
    "$ip_dir/hdl/sparse_tensor_dma_v1_0.v" \
]

set_property top sparse_tensor_dma_v1_0 [current_fileset]
update_compile_order -fileset sources_1

# Package IP
ipx::package_project -root_dir $ip_dir -vendor user.org -library user -taxonomy /UserIP -force

set_property name "sparse_tensor_dma" [ipx::current_core]
set_property version "1.0" [ipx::current_core]
set_property display_name "Sparse Tensor DMA Accelerator (128x128)" [ipx::current_core]
set_property description "4-PE Parallel Sparse Tensor Accelerator with AXI-DMA Streaming" [ipx::current_core]

# Infer bus interfaces if not already inferred
ipx::infer_bus_interfaces xilinx.com:interface:aximm_rtl:1.0 [ipx::current_core]
ipx::infer_bus_interfaces xilinx.com:interface:axis_rtl:1.0 [ipx::current_core]

ipx::create_xgui_files [ipx::current_core]
ipx::update_checksums [ipx::current_core]
ipx::save_core [ipx::current_core]

puts "============================================================"
puts " IP PACKAGING SUCCESSFUL: $ip_dir/component.xml"
puts "============================================================"

close_project
file delete -force $prj_dir

