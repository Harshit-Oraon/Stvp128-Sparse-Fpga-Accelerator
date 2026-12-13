`timescale 1ns / 1ps

module sparse_dot_product_64_final (
    input  logic clk,
    input  logic rst,

    // Transaction control
    input  logic start,
    output logic busy,
    output logic done,

    // Input handshake
    input  logic in_valid,
    output logic in_ready,

    // Input data
    input  logic signed [7:0] activation,
    input  logic signed [3:0] weight,

    // Output
    output logic signed [31:0] result,
    output logic [6:0] nonzero_count
);

    // =====================================================
    // 1. PIPELINE INPUT REGISTERS (Breaks timing path for 100MHz+)
    // =====================================================
    logic signed [7:0] act_r;
    logic signed [3:0] wt_r;
    logic pipe_valid;

    always_ff @(posedge clk) begin
        if (rst) begin
            act_r      <= 8'sd0;
            wt_r       <= 4'sd0;
            pipe_valid <= 1'b0;
        end else begin
            act_r      <= activation;
            wt_r       <= weight;
            pipe_valid <= busy && in_valid;
        end
    end

    // =====================================================
    // 2. SPARSE OPERAND ISOLATION (ON REGISTERED INPUTS)
    // =====================================================
    logic activation_is_zero;
    logic multiplier_enable;

    assign activation_is_zero = (act_r == 8'sd0);
    assign multiplier_enable  = pipe_valid && !activation_is_zero;

    logic signed [7:0] activation_gated;
    logic signed [3:0] weight_gated;

    assign activation_gated = multiplier_enable ? act_r : 8'sd0;
    assign weight_gated     = multiplier_enable ? wt_r  : 4'sd0;

    // =====================================================
    // 3. MULTIPLICATION & SIGN EXTENSION
    // =====================================================
    logic signed [11:0] product;
    assign product = $signed(activation_gated) * $signed(weight_gated);

    logic signed [31:0] product_ext;
    assign product_ext = {{20{product[11]}}, product};

    logic signed [31:0] accumulator;
    logic signed [31:0] accumulator_next;
    assign accumulator_next = accumulator + product_ext;

    assign in_ready = busy;

    // Counts processed elements in accumulator (0 to 64)
    logic [6:0] accum_count;

    // =====================================================
    // 4. SEQUENTIAL CONTROL
    // =====================================================
    always_ff @(posedge clk) begin
        if (rst) begin
            busy          <= 1'b0;
            done          <= 1'b0;
            accum_count   <= 7'd0;
            nonzero_count <= 7'd0;
            accumulator   <= 32'sd0;
            result        <= 32'sd0;
        end else begin
            done <= 1'b0;

            if (start && !busy) begin
                busy          <= 1'b1;
                accum_count   <= 7'd0;
                nonzero_count <= 7'd0;
                accumulator   <= 32'sd0;
            end else if (busy) begin
                if (pipe_valid) begin
                    accumulator <= accumulator_next;
                    if (!activation_is_zero) begin
                        nonzero_count <= nonzero_count + 7'd1;
                    end
                    accum_count <= accum_count + 7'd1;

                    // When 64th element has been accumulated
                    if (accum_count == 7'd63) begin
                        result <= accumulator_next;
                        busy   <= 1'b0;
                        done   <= 1'b1;
                    end
                end
            end
        end
    end

endmodule
