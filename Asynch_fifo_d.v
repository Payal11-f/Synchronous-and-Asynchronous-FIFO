`timescale 1ns / 1ps
// Asynchronous FIFO: write side uses wclk, read side uses rclk.
// DEPTH must be a power of 2 and at least 4.

// ---------------------------------------------------------------
// Two flip-flop synchronizer: brings a Gray pointer into clk's domain
// ---------------------------------------------------------------
module synchronizer #(
    parameter WIDTH = 5
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire [WIDTH-1:0] d_in,
    output wire [WIDTH-1:0] d_out
);
    // ASYNC_REG tells Vivado to keep these flip-flops close together
    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] q1, q2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q1 <= 0;
            q2 <= 0;
        end else begin
            q1 <= d_in;   // may go metastable
            q2 <= q1;     // has had a full cycle to settle
        end
    end

    assign d_out = q2;
endmodule

// ---------------------------------------------------------------
// Write pointer handler (wclk domain): makes b_wptr, g_wptr, full
// ---------------------------------------------------------------
module wptr_handler #(
    parameter PTR_WIDTH = 4
)(
    input  wire                 wclk,
    input  wire                 wrst_n,
    input  wire                 w_en,
    input  wire [PTR_WIDTH:0]   g_rptr_sync,
    output reg  [PTR_WIDTH:0]   b_wptr,
    output reg  [PTR_WIDTH:0]   g_wptr,
    output reg                  full
);
    wire [PTR_WIDTH:0] b_wptr_next = b_wptr + (w_en && !full);
    wire [PTR_WIDTH:0] g_wptr_next = (b_wptr_next >> 1) ^ b_wptr_next;

    // Full in Gray code: top two bits differ, the rest match
    wire full_next = (g_wptr_next == {~g_rptr_sync[PTR_WIDTH:PTR_WIDTH-1],
                                       g_rptr_sync[PTR_WIDTH-2:0]});

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            b_wptr <= 0;
            g_wptr <= 0;
            full   <= 1'b0;
        end else begin
            b_wptr <= b_wptr_next;
            g_wptr <= g_wptr_next;
            full   <= full_next;
        end
    end
endmodule

// ---------------------------------------------------------------
// Read pointer handler (rclk domain): makes b_rptr, g_rptr, empty
// ---------------------------------------------------------------
module rptr_handler #(
    parameter PTR_WIDTH = 4
)(
    input  wire                 rclk,
    input  wire                 rrst_n,
    input  wire                 r_en,
    input  wire [PTR_WIDTH:0]   g_wptr_sync,
    output reg  [PTR_WIDTH:0]   b_rptr,
    output reg  [PTR_WIDTH:0]   g_rptr,
    output reg                  empty
);
    wire [PTR_WIDTH:0] b_rptr_next = b_rptr + (r_en && !empty);
    wire [PTR_WIDTH:0] g_rptr_next = (b_rptr_next >> 1) ^ b_rptr_next;

    // Empty: the read pointer has caught up with the write pointer
    wire empty_next = (g_rptr_next == g_wptr_sync);

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            b_rptr <= 0;
            g_rptr <= 0;
            empty  <= 1'b1;
        end else begin
            b_rptr <= b_rptr_next;
            g_rptr <= g_rptr_next;
            empty  <= empty_next;
        end
    end
endmodule

// ---------------------------------------------------------------
// Dual-port memory: write on wclk, read on rclk
// ---------------------------------------------------------------
module fifo_mem #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16,
    parameter PTR_WIDTH  = 4
)(
    input  wire                  wclk,
    input  wire                  w_en,
    input  wire                  full,
    input  wire [PTR_WIDTH-1:0]  waddr,
    input  wire [DATA_WIDTH-1:0] data_in,
    input  wire                  rclk,
    input  wire                  r_en,
    input  wire                  empty,
    input  wire [PTR_WIDTH-1:0]  raddr,
    output reg  [DATA_WIDTH-1:0] data_out
);
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    always @(posedge wclk)
        if (w_en && !full)
            mem[waddr] <= data_in;

    always @(posedge rclk)
        if (r_en && !empty)
            data_out <= mem[raddr];
endmodule

// ---------------------------------------------------------------
// Top module: connects the four parts
// ---------------------------------------------------------------
module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16
)(
    input  wire                  wclk,
    input  wire                  wrst_n,
    input  wire                  w_en,
    input  wire [DATA_WIDTH-1:0] data_in,
    output wire                  full,

    input  wire                  rclk,
    input  wire                  rrst_n,
    input  wire                  r_en,
    output wire [DATA_WIDTH-1:0] data_out,  // valid one rclk after a read
    output wire                  empty
);
    localparam PTR_WIDTH = $clog2(DEPTH);

    wire [PTR_WIDTH:0] b_wptr, g_wptr, g_wptr_sync;
    wire [PTR_WIDTH:0] b_rptr, g_rptr, g_rptr_sync;

    // Write pointer into the read domain
    synchronizer #(.WIDTH(PTR_WIDTH+1)) sync_wptr (
        .clk(rclk), .rst_n(rrst_n), .d_in(g_wptr), .d_out(g_wptr_sync)
    );

    // Read pointer into the write domain
    synchronizer #(.WIDTH(PTR_WIDTH+1)) sync_rptr (
        .clk(wclk), .rst_n(wrst_n), .d_in(g_rptr), .d_out(g_rptr_sync)
    );

    wptr_handler #(.PTR_WIDTH(PTR_WIDTH)) wptr_h (
        .wclk(wclk), .wrst_n(wrst_n), .w_en(w_en),
        .g_rptr_sync(g_rptr_sync),
        .b_wptr(b_wptr), .g_wptr(g_wptr), .full(full)
    );

    rptr_handler #(.PTR_WIDTH(PTR_WIDTH)) rptr_h (
        .rclk(rclk), .rrst_n(rrst_n), .r_en(r_en),
        .g_wptr_sync(g_wptr_sync),
        .b_rptr(b_rptr), .g_rptr(g_rptr), .empty(empty)
    );

    fifo_mem #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH), .PTR_WIDTH(PTR_WIDTH)) mem_i (
        .wclk(wclk), .w_en(w_en), .full(full),
        .waddr(b_wptr[PTR_WIDTH-1:0]), .data_in(data_in),
        .rclk(rclk), .r_en(r_en), .empty(empty),
        .raddr(b_rptr[PTR_WIDTH-1:0]), .data_out(data_out)
    );
endmodule
