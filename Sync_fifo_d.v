`timescale 1ns / 1ps
// Synchronous FIFO: write and read use the same clock.
// DEPTH must be a power of 2 (4, 8, 16, ...).
module sync_fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16
)(
    input  wire                  clk,
    input  wire                  rst_n,     // active-low reset
    input  wire                  w_en,
    input  wire                  r_en,
    input  wire [DATA_WIDTH-1:0] data_in,
    output reg  [DATA_WIDTH-1:0] data_out,  // valid one clock after a read
    output wire                  full,
    output wire                  empty
);
    localparam ADDR_WIDTH = $clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // One extra bit (the MSB) tells "full" apart from "empty"
    reg [ADDR_WIDTH:0] wptr, rptr;

    // Empty: pointers are identical
    assign empty = (wptr == rptr);

    // Full: same address, but the writer has wrapped one more time
    assign full  = (wptr[ADDR_WIDTH]     != rptr[ADDR_WIDTH]) &&
                   (wptr[ADDR_WIDTH-1:0] == rptr[ADDR_WIDTH-1:0]);

    // Memory write (no reset, so it can map to FPGA RAM)
    always @(posedge clk) begin
        if (w_en && !full)
            mem[wptr[ADDR_WIDTH-1:0]] <= data_in;
    end

    // Write pointer
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            wptr <= 0;
        else if (w_en && !full)
            wptr <= wptr + 1'b1;
    end

    // Read pointer
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rptr <= 0;
        else if (r_en && !empty)
            rptr <= rptr + 1'b1;
    end

    // Registered read data
    always @(posedge clk) begin
        if (r_en && !empty)
            data_out <= mem[rptr[ADDR_WIDTH-1:0]];
    end
endmodule
