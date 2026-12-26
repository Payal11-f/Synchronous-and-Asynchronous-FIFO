`timescale 1ns / 1ps
// Self-checking testbench for sync_fifo.
// Inputs change on the falling edge; the FIFO acts on the rising edge.
module sync_fifo_tb;
    localparam DATA_WIDTH = 8;
    localparam DEPTH      = 16;

    reg                   clk = 0, rst_n = 0, w_en = 0, r_en = 0;
    reg  [DATA_WIDTH-1:0] data_in = 0;
    wire [DATA_WIDTH-1:0] data_out;
    wire                  full, empty;

    sync_fifo #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) dut (
        .clk(clk), .rst_n(rst_n), .w_en(w_en), .r_en(r_en),
        .data_in(data_in), .data_out(data_out), .full(full), .empty(empty)
    );

    always #5 clk = ~clk;   // 100 MHz

    // Reference model: remembers every accepted word, in order
    reg [DATA_WIDTH-1:0] model [0:4095];
    integer wr_count = 0, rd_count = 0, errors = 0, i;
    reg                  check = 0;
    reg [DATA_WIDTH-1:0] expected = 0;

    always @(posedge clk) begin
        check <= 0;
        if (rst_n) begin
            if (w_en && !full) begin
                model[wr_count] = data_in;
                wr_count <= wr_count + 1;
            end
            if (r_en && !empty) begin
                expected <= model[rd_count];
                rd_count <= rd_count + 1;
                check    <= 1;
            end
        end
    end

    // Check data and flags once everything has settled
    always @(negedge clk) if (rst_n) begin
        if (check && data_out !== expected) begin
            errors = errors + 1;
            $display("ERROR %0t: data_out=%h expected=%h", $time, data_out, expected);
        end
        if (empty !== (wr_count == rd_count)) begin
            errors = errors + 1;
            $display("ERROR %0t: empty flag is wrong", $time);
        end
        if (full !== (wr_count - rd_count == DEPTH)) begin
            errors = errors + 1;
            $display("ERROR %0t: full flag is wrong", $time);
        end
    end

    // Record waveforms for EPWave or GTKWave
    initial begin
        $dumpfile("sync_fifo.vcd");
        $dumpvars(0, sync_fifo_tb);
    end

    initial begin
        repeat (3) @(negedge clk);
        rst_n = 1;

        $display("Test 1: fill the FIFO and try 4 extra writes");
        for (i = 0; i < DEPTH + 4; i = i + 1) begin
            @(negedge clk); w_en = 1; data_in = $random;
        end
        @(negedge clk); w_en = 0;
        if (wr_count != DEPTH) begin
            errors = errors + 1;
            $display("ERROR: accepted %0d writes, expected %0d", wr_count, DEPTH);
        end

        $display("Test 2: empty the FIFO and try 4 extra reads");
        r_en = 1;
        repeat (DEPTH + 4) @(negedge clk);
        r_en = 0;
        if (rd_count != DEPTH) begin
            errors = errors + 1;
            $display("ERROR: accepted %0d reads, expected %0d", rd_count, DEPTH);
        end

        $display("Test 3: 2000 cycles of random reads and writes");
        for (i = 0; i < 2000; i = i + 1) begin
            @(negedge clk);
            w_en = $random; r_en = $random; data_in = $random;
        end

        // Drain what is left
        @(negedge clk); w_en = 0; r_en = 1;
        repeat (DEPTH + 2) @(negedge clk);
        r_en = 0;
        @(negedge clk);

        if (wr_count != rd_count) begin
            errors = errors + 1;
            $display("ERROR: %0d words in, %0d words out", wr_count, rd_count);
        end
        $display("Words written: %0d, words read: %0d", wr_count, rd_count);
        if (errors == 0) $display("SYNC FIFO: ALL TESTS PASSED");
        else             $display("SYNC FIFO: FAILED with %0d errors", errors);
        $finish;
    end
      initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, sync_fifo_tb);
    end
endmodule
