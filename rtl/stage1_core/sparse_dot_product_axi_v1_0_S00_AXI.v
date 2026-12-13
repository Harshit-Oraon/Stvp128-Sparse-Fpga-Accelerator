`timescale 1 ns / 1 ps

module sparse_dot_product_axi_v1_0_S00_AXI #
(
    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 9
)
(
    input wire  S_AXI_ACLK,
    input wire  S_AXI_ARESETN,

    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_AWADDR,
    input wire [2:0] S_AXI_AWPROT,
    input wire S_AXI_AWVALID,
    output wire S_AXI_AWREADY,

    input wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_WDATA,
    input wire [(C_S_AXI_DATA_WIDTH/8)-1:0] S_AXI_WSTRB,
    input wire S_AXI_WVALID,
    output wire S_AXI_WREADY,

    output wire [1:0] S_AXI_BRESP,
    output wire S_AXI_BVALID,
    input wire S_AXI_BREADY,

    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_ARADDR,
    input wire [2:0] S_AXI_ARPROT,
    input wire S_AXI_ARVALID,
    output wire S_AXI_ARREADY,

    output wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_RDATA,
    output wire [1:0] S_AXI_RRESP,
    output wire S_AXI_RVALID,
    input wire S_AXI_RREADY
);

    // ============================================================
    // AXI WRITE CHANNEL REGISTERS
    // ============================================================

    reg [C_S_AXI_ADDR_WIDTH-1:0] awaddr_reg;
    reg [C_S_AXI_DATA_WIDTH-1:0] wdata_reg;
    reg [(C_S_AXI_DATA_WIDTH/8)-1:0] wstrb_reg;

    reg aw_pending;
    reg w_pending;

    reg axi_bvalid;
    reg [1:0] axi_bresp;

    // ============================================================
    // AXI READ CHANNEL REGISTERS
    // ============================================================

    reg [C_S_AXI_DATA_WIDTH-1:0] axi_rdata;
    reg axi_rvalid;
    reg [1:0] axi_rresp;

    // ============================================================
    // AXI WRITE/READ READY
    // ============================================================

    assign S_AXI_AWREADY =
        !aw_pending && !axi_bvalid;

    assign S_AXI_WREADY =
        !w_pending && !axi_bvalid;

    assign S_AXI_BVALID = axi_bvalid;
    assign S_AXI_BRESP  = axi_bresp;

    assign S_AXI_RVALID = axi_rvalid;
    assign S_AXI_RRESP  = axi_rresp;
    assign S_AXI_RDATA  = axi_rdata;

    assign S_AXI_ARREADY =
        !axi_rvalid;

    // ============================================================
    // VECTOR MEMORY (Dual-Port Distributed RAM for Minimal Resources)
    // 64 words of 12-bit {weight[3:0], activation[7:0]}
    // Inferred into 12 LUT6 cells (RAM64X1D) instead of 768 Flip-Flops!
    // ============================================================

    (* ram_style = "distributed" *) reg [11:0] vec_mem [0:63];

    integer init_i;
    initial begin
        for (init_i = 0; init_i < 64; init_i = init_i + 1) begin
            vec_mem[init_i] = 12'd0;
        end
    end

    // ============================================================
    // ACCELERATOR CONTROL
    // ============================================================

    reg start_cmd;
    reg done_latched;

    reg [5:0] vector_index;
    integer i;

    wire accelerator_busy;
    wire accelerator_done;

    wire accelerator_in_valid;
    wire accelerator_in_ready;

    wire signed [7:0] accelerator_activation;
    wire signed [3:0] accelerator_weight;

    wire signed [31:0] accelerator_result;
    wire [6:0] accelerator_nonzero_count;

    // ============================================================
    // ACCELERATOR INPUT CONNECTIONS
    // ============================================================

    assign accelerator_in_valid = accelerator_busy;

    wire [11:0] current_vec_entry = vec_mem[vector_index];

    assign accelerator_activation = current_vec_entry[7:0];
    assign accelerator_weight     = current_vec_entry[11:8];

    // ============================================================
    // ACCELERATOR INSTANCE
    // ============================================================

    sparse_dot_product_64_final dut (
        .clk           (S_AXI_ACLK),
        .rst           (~S_AXI_ARESETN),

        .start         (start_cmd),

        .busy          (accelerator_busy),
        .done          (accelerator_done),

        .in_valid      (accelerator_in_valid),
        .in_ready      (accelerator_in_ready),

        .activation    (accelerator_activation),
        .weight        (accelerator_weight),

        .result        (accelerator_result),
        .nonzero_count (accelerator_nonzero_count)
    );

    // ============================================================
    // AXI WRITE TRANSACTION COMPLETE
    // ============================================================

    wire write_transaction =
        aw_pending && w_pending && !axi_bvalid;

    // ============================================================
    // AXI WRITE ADDRESS/DATA CAPTURE
    // ============================================================

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            awaddr_reg <= 9'd0;
            wdata_reg  <= 32'd0;
            wstrb_reg  <= 4'd0;

            aw_pending <= 1'b0;
            w_pending  <= 1'b0;

        end
        else begin

            // Capture AXI write address
            if (S_AXI_AWVALID && S_AXI_AWREADY) begin

                awaddr_reg <= S_AXI_AWADDR;
                aw_pending <= 1'b1;

            end

            // Capture AXI write data
            if (S_AXI_WVALID && S_AXI_WREADY) begin

                wdata_reg <= S_AXI_WDATA;
                wstrb_reg <= S_AXI_WSTRB;
                w_pending <= 1'b1;

            end

            // After the transaction is consumed
            if (write_transaction) begin

                aw_pending <= 1'b0;
                w_pending  <= 1'b0;

            end
        end
    end

    // ============================================================
    // AXI WRITE RESPONSE
    // ============================================================

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            axi_bvalid <= 1'b0;
            axi_bresp  <= 2'b00;

        end
        else begin

            if (write_transaction) begin

                axi_bvalid <= 1'b1;
                axi_bresp  <= 2'b00;

            end
            else if (axi_bvalid && S_AXI_BREADY) begin

                axi_bvalid <= 1'b0;

            end
        end
    end

    // ============================================================
    // AXI WRITE DATA -> ACCELERATOR REGISTERS
    // ============================================================

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            start_cmd    <= 1'b0;
            done_latched <= 1'b0;
            vector_index <= 6'd0;

        end
        else begin

            // START is a one-cycle pulse
            start_cmd <= 1'b0;

            // Accelerator has completed
            if (accelerator_done) begin

                done_latched <= 1'b1;

            end

            // ----------------------------------------------------
            // AXI write transaction
            // ----------------------------------------------------

            if (write_transaction) begin

                // ------------------------------------------------
                // 0x000 - 0x0FC
                // Vector entries 0 to 63 (Packed: [7:0]=act, [11:8]=wt)
                // ------------------------------------------------

                if (awaddr_reg[8:2] < 7'd64) begin

                    if (wstrb_reg[0] && wstrb_reg[1]) begin
                        vec_mem[awaddr_reg[8:2]] <= wdata_reg[11:0];
                    end
                    else if (wstrb_reg[0]) begin
                        vec_mem[awaddr_reg[8:2]][7:0] <= wdata_reg[7:0];
                    end
                    else if (wstrb_reg[1]) begin
                        vec_mem[awaddr_reg[8:2]][11:8] <= wdata_reg[11:8];
                    end

                end

                // ------------------------------------------------
                // 0x100 CONTROL
                // bit 0 = START
                // ------------------------------------------------

                else if (awaddr_reg[8:2] == 7'd64) begin

                    if (wstrb_reg[0] &&
                        wdata_reg[0] &&
                        !accelerator_busy) begin

                        start_cmd    <= 1'b1;
                        vector_index <= 6'd0;
                        done_latched <= 1'b0;

                    end

                end
            end

            // ----------------------------------------------------
            // Accelerator vector sequencing
            // ----------------------------------------------------

            if (accelerator_busy &&
                accelerator_in_valid &&
                accelerator_in_ready) begin

                if (vector_index != 6'd63) begin

                    vector_index <= vector_index + 6'd1;

                end
            end
        end
    end

    // ============================================================
    // AXI READ DATA MUX
    // ============================================================

    reg [31:0] read_data_mux;

    always @(*) begin

        read_data_mux = 32'd0;

        // --------------------------------------------------------
        // 0x000 - 0x0FC
        // Read activation + weight (Packed in bits [11:0])
        // --------------------------------------------------------

        if (S_AXI_ARADDR[8:2] < 7'd64) begin

            read_data_mux = {20'd0, vec_mem[S_AXI_ARADDR[8:2]]};

        end

        // --------------------------------------------------------
        // 0x100 CONTROL
        // --------------------------------------------------------

        else if (S_AXI_ARADDR[8:2] == 7'd64) begin

            read_data_mux = 32'd0;

        end

        // --------------------------------------------------------
        // 0x104 STATUS
        //
        // bit 0 = BUSY
        // bit 1 = DONE
        // --------------------------------------------------------

        else if (S_AXI_ARADDR[8:2] == 7'd65) begin

            read_data_mux = 32'd0;

            read_data_mux[0] = accelerator_busy;
            read_data_mux[1] = done_latched;

        end

        // --------------------------------------------------------
        // 0x108 RESULT
        // --------------------------------------------------------

        else if (S_AXI_ARADDR[8:2] == 7'd66) begin

            read_data_mux =
                accelerator_result;

        end

        // --------------------------------------------------------
        // 0x10C NONZERO COUNT
        // --------------------------------------------------------

        else if (S_AXI_ARADDR[8:2] == 7'd67) begin

            read_data_mux = 32'd0;

            read_data_mux[6:0] =
                accelerator_nonzero_count;

        end

        else begin

            read_data_mux = 32'd0;

        end
    end

    // ============================================================
    // AXI READ RESPONSE
    // ============================================================

    always @(posedge S_AXI_ACLK) begin

        if (!S_AXI_ARESETN) begin

            axi_rvalid <= 1'b0;
            axi_rresp  <= 2'b00;
            axi_rdata  <= 32'd0;

        end
        else begin

            // Accept a read address
            if (S_AXI_ARVALID && S_AXI_ARREADY) begin

                axi_rdata  <= read_data_mux;
                axi_rresp  <= 2'b00;
                axi_rvalid <= 1'b1;

            end
            // Master has accepted read data
            else if (axi_rvalid && S_AXI_RREADY) begin

                axi_rvalid <= 1'b0;

            end
        end
    end

endmodule