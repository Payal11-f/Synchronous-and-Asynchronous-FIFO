`timescale 1ns / 1ps
// Self-checking testbench for async_fifo.
// Each side's inputs change on the falling edge of its own clock.
module async_fifo_tb;
    localparam DATA_WIDTH = 8;
    localparam DEPTH      = 16;

    reg                   wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0;
    reg                   w_en = 0, r_en = 0;
    reg  [DATA_WIDTH-1:0] data_in = 0;
    wire [DATA_WIDTH-1:0] data_out;
    wire                  full, empty;

    async_fifo #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) dut (
        .wclk(wclk), .wrst_n(wrst_n), .w_en(w_en), .data_in(data_in), .full(full),
        .rclk(rclk), .rrst_n(rrst_n), .r_en(r_en), .data_out(data_out), .empty(empty)
    );

    // Half periods are variables so the clock speeds can be swapped
    real w_half = 5.0;     // 100 MHz
    real r_half = 13.7;    // about 36 MHz, unrelated to wclk
    always #(w_half) wclk = ~wclk;
    always #(r_half) rclk = ~rclk;

    // Reference model: remembers every accepted word, in order
    reg [DATA_WIDTH-1:0] model [0:8191];
    integer wr_count = 0, rd_count = 0, errors = 0;
    integer i, j, wr_start, rd_start;
    reg                  check = 0;
    reg [DATA_WIDTH-1:0] expected = 0;

    always @(posedge wclk) if (wrst_n && w_en && !full) begin
        if (wr_count - rd_count >= DEPTH) begin
            errors = errors + 1;
            $display("ERROR %0t: overflow", $time);
        end
        model[wr_count] = data_in;
        wr_count = wr_count + 1;
    end

    always @(posedge rclk) begin
        check <= 0;
        if (rrst_n && r_en && !empty) begin
            if (rd_count >= wr_count) begin
                errors = errors + 1;
                $display("ERROR %0t: underflow", $time);
            end
            expected <= model[rd_count];
            rd_count = rd_count + 1;
            check   <= 1;
        end
    end

    always @(negedge rclk) if (check && data_out !== expected) begin
        errors = errors + 1;
        $display("ERROR %0t: data_out=%h expected=%h", $time, data_out, expected);
    end

    // Random traffic on both sides at once, then drain
    task random_traffic;
        begin
            fork
                begin
                    for (i = 0; i < 2000; i = i + 1) begin
                        @(negedge wclk); w_en = $random; data_in = $random;
                    end
                    @(negedge wclk); w_en = 0;
                end
                begin
                    for (j = 0; j < 1000; j = j + 1) begin
                        @(negedge rclk); r_en = $random;
                    end
                end
            join
            @(negedge rclk); r_en = 1;
            repeat (DEPTH + 8) @(negedge rclk);
            r_en = 0;
            @(negedge rclk);
            if (wr_count != rd_count || !empty) begin
                errors = errors + 1;
                $display("ERROR: %0d words in, %0d words out", wr_count, rd_count);
            end
        end
    endtask

    // Record waveforms for EPWave or GTKWave
    initial begin
        $dumpfile("async_fifo.vcd");
        $dumpvars(0, async_fifo_tb);
    end

    initial begin
        repeat (3) @(negedge rclk);
        @(negedge wclk) wrst_n = 1;
        @(negedge rclk) rrst_n = 1;
        repeat (3) @(negedge rclk);
        if (!empty || full) begin
            errors = errors + 1;
            $display("ERROR: wrong flags after reset");
        end

        $display("Test 1: fill the FIFO and try 4 extra writes");
        for (i = 0; i < DEPTH + 4; i = i + 1) begin
            @(negedge wclk); w_en = 1; data_in = $random;
        end
        @(negedge wclk); w_en = 0;
        if (!full || wr_count != DEPTH) begin
            errors = errors + 1;
            $display("ERROR: full=%b after %0d writes", full, wr_count);
        end

        $display("Test 2: empty the FIFO and try extra reads");
        repeat (4) @(negedge rclk);
        r_en = 1;
        repeat (DEPTH + 4) @(negedge rclk);
        r_en = 0;
        @(negedge rclk);
        if (!empty || rd_count != DEPTH) begin
            errors = errors + 1;
            $display("ERROR: empty=%b after %0d reads", empty, rd_count);
        end

        $display("Test 3: random traffic, fast writer and slow reader");
        random_traffic;

        $display("Test 4: random traffic, slow writer and fast reader");
        w_half = 13.7; r_half = 5.0;
        random_traffic;

        $display("Words written: %0d, words read: %0d", wr_count, rd_count);
        if (errors == 0) $display("ASYNC FIFO: ALL TESTS PASSED");
        else             $display("ASYNC FIFO: FAILED with %0d errors", errors);
        $finish;
    end
endmodule
