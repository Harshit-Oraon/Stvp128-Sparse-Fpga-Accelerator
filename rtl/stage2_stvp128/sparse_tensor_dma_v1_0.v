// ============================================================================
// sparse_tensor_dma_v1_0.v
// Top IP Wrapper: Unified Sparse Tensor & Vision Processor (STVP-128)
// ============================================================================
// Interfaces:
//   - s00_axi: AXI4-Lite Slave (Control & Status)
//   - s_axis:  AXI4-Stream Slave (DMA MM2S Input - DDR3 Read)
//   - m_axis:  AXI4-Stream Master (DMA S2MM Output - DDR3 Write-Back)
//   - irq:     Interrupt output asserted on completion
// ============================================================================
`timescale 1 ns / 1 ps

module sparse_tensor_dma_v1_0 #
(
    parameter integer C_S00_AXI_DATA_WIDTH = 32,
    parameter integer C_S00_AXI_ADDR_WIDTH = 5
)
(
    // AXI4-Lite Slave Interface (Control & Status)
    input  wire                                    s00_axi_aclk,
    input  wire                                    s00_axi_aresetn,
    input  wire [C_S00_AXI_ADDR_WIDTH-1 : 0]       s00_axi_awaddr,
    input  wire [2 : 0]                            s00_axi_awprot,
    input  wire                                    s00_axi_awvalid,
    output wire                                    s00_axi_awready,
    input  wire [C_S00_AXI_DATA_WIDTH-1 : 0]       s00_axi_wdata,
    input  wire [(C_S00_AXI_DATA_WIDTH/8)-1 : 0]   s00_axi_wstrb,
    input  wire                                    s00_axi_wvalid,
    output wire                                    s00_axi_wready,
    output wire [1 : 0]                            s00_axi_bresp,
    output wire                                    s00_axi_bvalid,
    input  wire                                    s00_axi_bready,
    input  wire [C_S00_AXI_ADDR_WIDTH-1 : 0]       s00_axi_araddr,
    input  wire [2 : 0]                            s00_axi_arprot,
    input  wire                                    s00_axi_arvalid,
    output wire                                    s00_axi_arready,
    output wire [C_S00_AXI_DATA_WIDTH-1 : 0]       s00_axi_rdata,
    output wire [1 : 0]                            s00_axi_rresp,
    output wire                                    s00_axi_rvalid,
    input  wire                                    s00_axi_rready,

    // AXI4-Stream Slave Interface (High-Speed Input from DMA MM2S)
    input  wire                                    s_axis_aclk,
    input  wire                                    s_axis_aresetn,
    input  wire [31 : 0]                           s_axis_tdata,
    input  wire [3 : 0]                            s_axis_tkeep,
    input  wire                                    s_axis_tlast,
    input  wire                                    s_axis_tvalid,
    output wire                                    s_axis_tready,

    // AXI4-Stream Master Interface (High-Speed Output to DMA S2MM)
    input  wire                                    m_axis_aclk,
    input  wire                                    m_axis_aresetn,
    output wire [31 : 0]                           m_axis_tdata,
    output wire [3 : 0]                            m_axis_tkeep,
    output wire                                    m_axis_tlast,
    output wire                                    m_axis_tvalid,
    input  wire                                    m_axis_tready,

    // Interrupt output to PS7
    output wire                                    irq
);

    wire        core_start;
    wire        core_clear;
    wire        core_mode;
    wire [15:0] core_vector_length;
    wire        core_busy;
    wire        core_done;
    wire signed [31:0] core_dot_result;
    wire [31:0] core_nonzero_total;
    wire [31:0] core_zero_skip_total;
    wire [31:0] core_cycle_total;

    // Instantiate AXI4-Lite Slave
    sparse_tensor_dma_v1_0_S00_AXI # (
        .C_S_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
        .C_S_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
    ) sparse_tensor_dma_v1_0_S00_AXI_inst (
        .core_start         (core_start),
        .core_clear         (core_clear),
        .core_mode          (core_mode),
        .core_vector_length (core_vector_length),
        .core_busy          (core_busy),
        .core_done          (core_done),
        .core_dot_result    (core_dot_result),
        .core_nonzero_total (core_nonzero_total),
        .core_zero_skip_total(core_zero_skip_total),
        .core_cycle_total   (core_cycle_total),
        .irq                (irq),

        .S_AXI_ACLK         (s00_axi_aclk),
        .S_AXI_ARESETN      (s00_axi_aresetn),
        .S_AXI_AWADDR       (s00_axi_awaddr),
        .S_AXI_AWPROT       (s00_axi_awprot),
        .S_AXI_AWVALID      (s00_axi_awvalid),
        .S_AXI_AWREADY      (s00_axi_awready),
        .S_AXI_WDATA        (s00_axi_wdata),
        .S_AXI_WSTRB        (s00_axi_wstrb),
        .S_AXI_WVALID       (s00_axi_wvalid),
        .S_AXI_WREADY       (s00_axi_wready),
        .S_AXI_BRESP        (s00_axi_bresp),
        .S_AXI_BVALID       (s00_axi_bvalid),
        .S_AXI_BREADY       (s00_axi_bready),
        .S_AXI_ARADDR       (s00_axi_araddr),
        .S_AXI_ARPROT       (s00_axi_arprot),
        .S_AXI_ARVALID      (s00_axi_arvalid),
        .S_AXI_ARREADY      (s00_axi_arready),
        .S_AXI_RDATA        (s00_axi_rdata),
        .S_AXI_RRESP        (s00_axi_rresp),
        .S_AXI_RVALID       (s00_axi_rvalid),
        .S_AXI_RREADY       (s00_axi_rready)
    );

    // Instantiate 16-PE Multi-Mode Compute Engine
    sparse_stream_core sparse_stream_core_inst (
        .clk             (s_axis_aclk),
        .rst_n           (s_axis_aresetn),

        .start           (core_start),
        .clear           (core_clear),
        .mode            (core_mode),
        .vector_length   (core_vector_length),

        .busy            (core_busy),
        .done            (core_done),

        // Stream Slave (Input)
        .s_tdata         (s_axis_tdata),
        .s_tvalid        (s_axis_tvalid),
        .s_tready        (s_axis_tready),
        .s_tlast         (s_axis_tlast),

        // Stream Master (Output)
        .m_tdata         (m_tdata),
        .m_tvalid        (m_tvalid),
        .m_tready        (m_axis_tready),
        .m_tlast         (m_tlast),
        .m_tkeep         (m_axis_tkeep),

        .dot_result      (core_dot_result),
        .nonzero_total   (core_nonzero_total),
        .zero_skip_total (core_zero_skip_total),
        .cycle_total     (core_cycle_total)
    );

endmodule
