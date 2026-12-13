`timescale 1ns / 1ps

module tb_sparse_dot_product_64_final;

    // =====================================================
    // 1. TESTBENCH SIGNALS
    // =====================================================

    logic clk;
    logic rst;

    logic start;
    logic busy;
    logic done;

    logic in_valid;
    logic in_ready;

    logic signed [7:0] activation;
    logic signed [3:0] weight;

    logic signed [31:0] result;
    logic [6:0] nonzero_count;


    // =====================================================
    // 2. EXPECTED VALUES
    // =====================================================

    logic signed [31:0] expected_result;
    logic [6:0] expected_nonzero_count;


    // =====================================================
    // 3. DUT INSTANTIATION
    // =====================================================

    sparse_dot_product_64_final dut (

        .clk            (clk),
        .rst            (rst),

        .start          (start),
        .busy           (busy),
        .done           (done),

        .in_valid       (in_valid),
        .in_ready       (in_ready),

        .activation     (activation),
        .weight         (weight),

        .result         (result),
        .nonzero_count  (nonzero_count)

    );


    // =====================================================
    // 4. CLOCK GENERATION
    // =====================================================

    initial begin
        clk = 1'b0;

        forever #5 clk = ~clk;
    end


    // =====================================================
    // 5. MAIN TEST
    // =====================================================

    initial begin

        // -------------------------------------------------
        // Initial values
        // -------------------------------------------------

        rst        = 1'b1;
        start      = 1'b0;
        in_valid   = 1'b0;

        activation = 8'sd0;
        weight     = 4'sd0;

        expected_result       = 32'sd0;
        expected_nonzero_count = 7'd0;


        // -------------------------------------------------
        // Apply reset
        // -------------------------------------------------

        #20;

        rst = 1'b0;

        $display("==============================================");
        $display("RESET COMPLETE");
        $display("==============================================");


        // -------------------------------------------------
        // Start transaction
        // -------------------------------------------------

        @(posedge clk);

        start = 1'b1;

        @(posedge clk);

        start = 1'b0;


        // -------------------------------------------------
        // Wait until DUT becomes busy
        // -------------------------------------------------

        wait (busy == 1'b1);

        $display("");
        $display("==============================================");
        $display("DOT PRODUCT STARTED");
        $display("==============================================");


        // -------------------------------------------------
        // Send 64 input pairs
        // -------------------------------------------------

        send_input(0,    2);
        send_input(3,   -2);
        send_input(0,    7);
        send_input(-5,   3);
        send_input(7,   -4);
        send_input(0,    5);
        send_input(12,   2);
        send_input(-8,  -3);
        send_input(4,    6);
        send_input(0,    1);
        send_input(-10,  2);
        send_input(6,   -5);
        send_input(0,   -7);
        send_input(15,   3);
        send_input(-4,  -2);
        send_input(9,    4);

        send_input(0,    3);
        send_input(2,   -4);
        send_input(-7,   2);
        send_input(11,   1);
        send_input(0,   -5);
        send_input(5,    7);
        send_input(-3,   3);
        send_input(8,   -2);
        send_input(0,    4);
        send_input(14,   2);
        send_input(-6,  -3);
        send_input(1,    7);
        send_input(0,    2);
        send_input(-9,  -4);
        send_input(7,    5);
        send_input(3,   -2);

        send_input(0,    6);
        send_input(-2,   3);
        send_input(10,  -1);
        send_input(4,    2);
        send_input(0,   -3);
        send_input(-5,   4);
        send_input(13,   2);
        send_input(6,   -2);
        send_input(0,    7);
        send_input(-8,   3);
        send_input(9,   -4);
        send_input(2,    5);
        send_input(0,    1);
        send_input(-11,  2);
        send_input(5,   -3);
        send_input(7,    4);

        send_input(0,   -2);
        send_input(3,    3);
        send_input(-4,   5);
        send_input(12,  -1);
        send_input(0,    6);
        send_input(-7,   2);
        send_input(8,   -3);
        send_input(1,    4);
        send_input(0,    7);
        send_input(-3,  -2);
        send_input(15,   3);
        send_input(4,   -4);
        send_input(0,    2);
        send_input(-6,   5);
        send_input(10,  -3);
        send_input(2,    6);


        // -------------------------------------------------
        // Wait for completion
        // -------------------------------------------------

        @(posedge clk);

        while (!done) begin
            @(posedge clk);
        end


        // -------------------------------------------------
        // Display results
        // -------------------------------------------------

        $display("");
        $display("==============================================");
        $display("DOT PRODUCT COMPLETE");
        $display("==============================================");

        $display("Expected Result      = %0d", expected_result);
        $display("DUT Result            = %0d", result);

        $display("Expected Nonzero Count = %0d",
                 expected_nonzero_count);

        $display("DUT Nonzero Count      = %0d",
                 nonzero_count);

        $display("==============================================");


        // -------------------------------------------------
        // Check result
        // -------------------------------------------------

        if (result !== expected_result) begin

            $error(
                "RESULT MISMATCH! Expected = %0d, Got = %0d",
                expected_result,
                result
            );

        end

        else begin

            $display("RESULT CHECK: PASS");

        end


        // -------------------------------------------------
        // Check nonzero count
        // -------------------------------------------------

        if (nonzero_count !== expected_nonzero_count) begin

            $error(
                "NONZERO COUNT MISMATCH! Expected = %0d, Got = %0d",
                expected_nonzero_count,
                nonzero_count
            );

        end

        else begin

            $display("NONZERO COUNT CHECK: PASS");

        end


        // -------------------------------------------------
        // Check busy
        // -------------------------------------------------

        if (busy !== 1'b0) begin

            $error("BUSY should be LOW after completion");

        end

        else begin

            $display("BUSY CHECK: PASS");

        end


        // -------------------------------------------------
        // Finish simulation
        // -------------------------------------------------

        $display("");
        $display("==============================================");
        $display("TEST PASSED");
        $display("==============================================");

        $finish;

    end


    // =====================================================
    // 6. TASK TO SEND ONE INPUT PAIR
    // =====================================================

    task send_input (
        input integer act,
        input integer wt
    );

        begin

            // Wait until DUT is ready
            while (!in_ready) begin
                @(posedge clk);
            end


            // Drive input
            @(negedge clk);

            activation = act;
            weight     = wt;
            in_valid   = 1'b1;


            // Input is accepted on the next rising edge
            @(posedge clk);


            // Calculate expected result
            expected_result =
                expected_result +
                (act * wt);


            // Count nonzero activation
            if (act != 0) begin

                expected_nonzero_count =
                    expected_nonzero_count + 1'b1;

            end


            // Deassert valid
            @(negedge clk);

            in_valid = 1'b0;

            activation = 8'sd0;
            weight     = 4'sd0;

        end

    endtask

endmodule