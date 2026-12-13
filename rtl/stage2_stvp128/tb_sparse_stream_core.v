// ============================================================================
// tb_sparse_stream_core.v
// Testbench for 4-PE Parallel Streaming Dot Product Core
// ============================================================================
`timescale 1ns / 1ps

module tb_sparse_stream_core;

    reg clk;
    reg rst_n;
    reg start;
    reg clear;
    reg [15:0] vector_length;
    wire busy;
    wire done;

    reg [31:0] s_tdata;
    reg        s_tvalid;
    wire       s_tready;
    reg        s_tlast;

    wire signed [31:0] dot_result;
    wire [31:0] nonzero_total;
    wire [31:0] zero_skip_total;
    wire [31:0] cycle_total;

    sparse_stream_core uut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .clear(clear),
        .vector_length(vector_length),
        .busy(busy),
        .done(done),
        .s_tdata(s_tdata),
        .s_tvalid(s_tvalid),
        .s_tready(s_tready),
        .s_tlast(s_tlast),
        .dot_result(dot_result),
        .nonzero_total(nonzero_total),
        .zero_skip_total(zero_skip_total),
        .cycle_total(cycle_total)
    );

    // 100 MHz clock (10 ns period)
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst_n = 0;
        start = 0;
        clear = 0;
        vector_length = 16'd8; // Test 8 elements
        s_tdata = 32'd0;
        s_tvalid = 0;
        s_tlast = 0;

        #30 rst_n = 1;
        #20;

        // Start computation
        $display("[TB] Starting 8-element test...");
        start = 1;
        #10 start = 0;

        // Stream beat 0 (Phase 0: elem 0, 1)
        // elem 0: act=10, wt=2 -> 20
        // elem 1: act=0,  wt=5 -> 0 (skipped)
        // beat 0: {wt1, act1, wt0, act0} = {8'd5, 8'd0, 8'd2, 8'd10} = 0x0500020A
        wait(s_tready);
        s_tvalid = 1;
        s_tdata  = 32'h0500020A;
        #10;

        // Stream beat 1 (Phase 1: elem 2, 3)
        // elem 2: act=3,  wt=4 -> 12
        // elem 3: act=0,  wt=1 -> 0 (skipped)
        // beat 1: {wt3, act3, wt2, act2} = {8'd1, 8'd0, 8'd4, 8'd3} = 0x01000403
        s_tdata  = 32'h01000403;
        #10;

        // Stream beat 2 (Phase 0: elem 4, 5)
        // elem 4: act=20, wt=3 -> 60
        // elem 5: act=15, wt=2 -> 30
        // beat 2: {wt5, act5, wt4, act4} = {8'd2, 8'd15, 8'd3, 8'd20} = 0x020F0314
        s_tdata  = 32'h020F0314;
        #10;

        // Stream beat 3 (Phase 1: elem 6, 7) - with tlast
        // elem 6: act=0,  wt=0 -> 0 (skipped)
        // elem 7: act=5,  wt=5 -> 25
        // beat 3: {wt7, act7, wt6, act6} = {8'd5, 8'd5, 8'd0, 8'd0} = 0x05050000
        s_tdata  = 32'h05050000;
        s_tlast  = 1;
        #10;

        s_tvalid = 0;
        s_tlast  = 0;

        // Wait for done
        wait(done);
        #10;

        $display("[TB] Test Complete!");
        $display("[TB] Expected Dot Product: 20 + 0 + 12 + 0 + 60 + 30 + 0 + 25 = 147");
        $display("[TB] HW Dot Result: %0d", dot_result);
        $display("[TB] HW Nonzero Count: %0d (Expected 5)", nonzero_total);
        $display("[TB] HW Zero-Skip Count: %0d (Expected 3)", zero_skip_total);
        $display("[TB] HW Total Cycles: %0d", cycle_total);

        if (dot_result == 147 && nonzero_total == 5 && zero_skip_total == 3) begin
            $display("[TB] *** ALL CHECKS PASSED ***");
        end else begin
            $display("[TB] *** TEST FAILED ***");
        end

        #50 $finish;
    end

endmodule

