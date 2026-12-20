// Copyright (c) 2026 2026NSCSCC contributors
// 2026NSCSCC is licensed under Mulan PSL v2.
// You can use this software according to the terms and conditions of the Mulan PSL v2.
// You may obtain a copy of Mulan PSL v2 at:
//             http://license.coscl.org.cn/MulanPSL2
// THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
// See the Mulan PSL v2 for more details.

`include "icache_way.v"
module icache #(
    parameter TAG_WIDTH = 20,       //32 - 8 - 4 (offset) = 20
    parameter DATA_WIDTH_CACHE = 128,     //16 bytes per line (4instructions) so WIDTH = 16B * 8 = 128 bits
    parameter INDEX_WIDTH = 8       //16KB  /16B (line) / 4 (way) = 256 lines = 8 bits

) (
    input          Aclk,
    input          Aresetn,

    //AXI interface
    //Read Address Channel
    output [ 3:0] Ic_arid,      //set to 0
    output [31:0] Ic_araddr,
    output [ 7:0] Ic_arlen,     //set to h03 (4 beats)
    output [ 2:0] Ic_arsize,    //set to h02 (32 bits)
    output [ 1:0] Ic_arburst,   //set to h01 (INCR)
    output [ 1:0] Ic_arlock,    //set to h00 (NORMAL)
    output [ 3:0] Ic_arcache,   //set to h00 (BYPASS)
    output [ 2:0] Ic_arprot,    //set to h00 (SECURE)
    output        Ic_arvalid,
    input         Ic_arready,

    //Read Data Channel
    input  [ 3:0] Ic_rid,
    input  [31:0] Ic_rdata,
    input  [ 1:0] Ic_rresp,
    input         Ic_rlast,
    input         Ic_rvalid,
    output        Ic_rready,

    //Write AXI Channel Z


    //read by fetch
    /* verilator lint_off UNUSEDSIGNAL */
    input  [31:0]                       Pc_fetch, //只是还没想好offset咋写，所以先把警告去了
    /* verilator lint_off UNUSEDSIGNAL */
    input                               Valid_fetch,
    output reg [DATA_WIDTH_CACHE-1:0]   Inst_fetch,       // once 4 inst
    output                              Valid_inst_fetch  // should be first pull up then fetch can expired the inst
);

    //way veribles
    wire [TAG_WIDTH-1:0] Tag_way0;
    wire [TAG_WIDTH-1:0] Tag_way1;
    wire [TAG_WIDTH-1:0] Tag_way2;
    wire [TAG_WIDTH-1:0] Tag_way3;
    wire [3:0] Valid_tag;
    wire [DATA_WIDTH_CACHE-1:0] Data_way0;
    wire [DATA_WIDTH_CACHE-1:0] Data_way1;
    wire [DATA_WIDTH_CACHE-1:0] Data_way2;
    wire [DATA_WIDTH_CACHE-1:0] Data_way3;
    reg [3:0] Valid_data;
    wire [3:0] Valid_out;
    wire [3:0] Valid_mem;
    reg [DATA_WIDTH_CACHE-1:0] line_buffer; // 128-bit fill buffer


    //Icache way instances
    icache_way way0 (
        .Clk(Aclk),

        .Index(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_index(Valid_fetch),

        .Tag_out(Tag_way0),
        .Valid_tag(Valid_tag[0]),

        .Index_read(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_data(Valid_data[0]),

        .Data_out(Data_way0),
        .Valid_out(Valid_out[0]),

        .Valid_mem(Valid_mem[0]),
        .Tag_mem(Pc_fetch[31:INDEX_WIDTH+4]),
        .Data_mem(line_buffer),
        .Index_mem(Pc_fetch[INDEX_WIDTH+4-1:4])
        //mem channel
    );
    icache_way way1 (
        .Clk(Aclk),

        .Index(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_index(Valid_fetch),

        .Tag_out(Tag_way1),
        .Valid_tag(Valid_tag[1]),

        .Index_read(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_data(Valid_data[1]),

        .Data_out(Data_way1),
        .Valid_out(Valid_out[1]),

        .Valid_mem(Valid_mem[1]),
        .Tag_mem(Pc_fetch[31:INDEX_WIDTH+4]),
        .Data_mem(line_buffer),
        .Index_mem(Pc_fetch[INDEX_WIDTH+4-1:4])
        //mem channel
    );
    icache_way way2 (
        .Clk(Aclk),

        .Index(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_index(Valid_fetch),

        .Tag_out(Tag_way2),
        .Valid_tag(Valid_tag[2]),

        .Index_read(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_data(Valid_data[2]),

        .Data_out(Data_way2),
        .Valid_out(Valid_out[2]),

        .Valid_mem(Valid_mem[2]),
        .Tag_mem(Pc_fetch[31:INDEX_WIDTH+4]),
        .Data_mem(line_buffer),
        .Index_mem(Pc_fetch[INDEX_WIDTH+4-1:4])
        //mem channel
    );
    icache_way way3 (
        .Clk(Aclk),

        .Index(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_index(Valid_fetch),

        .Tag_out(Tag_way3),
        .Valid_tag(Valid_tag[3]),

        .Index_read(Pc_fetch[INDEX_WIDTH+4-1:4]),
        .Valid_data(Valid_data[3]),

        .Data_out(Data_way3),
        .Valid_out(Valid_out[3]),

        .Valid_mem(Valid_mem[3]),
        .Tag_mem(Pc_fetch[31:INDEX_WIDTH+4]),
        .Data_mem(line_buffer),
        .Index_mem(Pc_fetch[INDEX_WIDTH+4-1:4])
        //mem channel
    );
    //logic for tag comparison && hit/miss(now miss)
    wire [TAG_WIDTH-1:0] Tag_ways [3:0];
    assign Tag_ways[0] = Tag_way0;
    assign Tag_ways[1] = Tag_way1;
    assign Tag_ways[2] = Tag_way2;
    assign Tag_ways[3] = Tag_way3;

    wire [DATA_WIDTH_CACHE-1:0] Data_ways [3:0];
    assign Data_ways[0] = Data_way0;
    assign Data_ways[1] = Data_way1;
    assign Data_ways[2] = Data_way2;
    assign Data_ways[3] = Data_way3;

    reg miss;
    reg [TAG_WIDTH-1:0] requested_tag;
    always @(*) begin
        miss = 1'b1;
        requested_tag = Pc_fetch[31:INDEX_WIDTH+4];
        for (integer i = 0; i < 4; i = i + 1) begin
            if (Valid_tag[i] && (Tag_ways[i] == requested_tag)) begin
                Valid_data[i] = 1;
                miss = 1'b0;
            end
            else begin
                Valid_data[i] = 0;
            end
        end
    end

    //logic for output data selection and valid signal generation
    reg out_valid;
    always @(*) begin
        Inst_fetch = {DATA_WIDTH_CACHE{1'b0}};
        out_valid = 1'b0;
        for (integer i = 0; i < 4; i = i + 1) begin
            if (Valid_out[i]) begin
                Inst_fetch = Data_ways[i];
                out_valid = 1'b1;
            end
        end
    end

    assign Valid_inst_fetch = out_valid;

    //logic for miss and replacement now is round-robin


    //state machine for AXI read request and data handling
    localparam IDLE    = 3'b000;
    localparam LOOKUP  = 3'b100; // 等待一拍让 BRAM 读出 Tag
    localparam AR_REQ  = 3'b001; // Send read address request
    localparam R_WAIT  = 3'b010; // Wait and receive burst data
    localparam FILL_OK = 3'b011; // Buffer filled, ready to write to way

    reg [2:0] state;
    reg [1:0] r_cnt;             // counter for 4 beats (0-3)

    // AXI static signals
    assign Ic_arid    = 4'h0;
    assign Ic_arlen   = 8'h03;   // 4 beats
    assign Ic_arsize  = 3'b010;  // 4 bytes per beat
    assign Ic_arburst = 2'b01;   // INCR mode
    assign Ic_arlock  = 2'b00;
    assign Ic_arcache = 4'h0;
    assign Ic_arprot  = 3'b000;

    // AXI handshake control
    reg [27:0] miss_addr; // ignore offset
    always @(posedge Aclk) begin
        if (!Aresetn) begin
            miss_addr <= 28'b0;
        end else if (state == IDLE && Valid_fetch) begin
            miss_addr <= Pc_fetch[31:4];
        end
    end

    assign Ic_arvalid = (state == AR_REQ);
    assign Ic_araddr  = {miss_addr, 4'b0000}; // 使用锁存后的地址
    assign Ic_rready  = (state == R_WAIT);

    always @(posedge Aclk) begin
        if (!Aresetn) begin
            state <= IDLE;
            r_cnt <= 2'b0;
            line_buffer <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (Valid_fetch) state <= LOOKUP;
                end

                LOOKUP: begin
                    // 这一拍 Tag 已经从各路读出并进行了组合逻辑比较
                    if (miss) begin
                        state <= AR_REQ;
                    end else begin
                        state <= IDLE;
                    end
                end

                AR_REQ: begin
                    if (Ic_arready) state <= R_WAIT;
                end

                R_WAIT: begin
                    if (Ic_rvalid) begin
                        // AXI Response and ID check to satisfy protocol and linting
                        if (Ic_rid != 4'h0 || Ic_rresp != 2'b00) begin
                            // In real hardware, this should trigger an exception
                            $display("AXI Read Error: rid=%h, rresp=%b", Ic_rid, Ic_rresp);
                        end

                        case(r_cnt)
                            2'b00: line_buffer[31:0]   <= Ic_rdata;
                            2'b01: line_buffer[63:32]  <= Ic_rdata;
                            2'b10: line_buffer[95:64]  <= Ic_rdata;
                            2'b11: line_buffer[127:96] <= Ic_rdata;
                        endcase

                        if (Ic_rlast) begin
                            state <= FILL_OK;
                        end else begin
                            r_cnt <= r_cnt + 1'b1;
                        end
                    end
                end

                FILL_OK: begin
                    state <= IDLE;
                    r_cnt <= 2'b0;
                end

                default: state <= IDLE;
            endcase
        end
    end


    //logic for change the cache way with buffer
    reg [1:0] Way_sel; // 2-bit way selector for replacement
    // For simplicity, we can use a round-robin replacement policy
    always @(posedge Aclk) begin
        if (!Aresetn) begin
            Way_sel <= 2'b00;
        end else if (state == FILL_OK) begin
            Way_sel <= Way_sel + 1'b1; // Move to next way for replacement
        end
    end
    assign Valid_mem[0] = (state == FILL_OK && Way_sel == 2'b00) ? 1'b1 : 1'b0;
    assign Valid_mem[1] = (state == FILL_OK && Way_sel == 2'b01) ? 1'b1 : 1'b0;
    assign Valid_mem[2] = (state == FILL_OK && Way_sel == 2'b10) ? 1'b1 : 1'b0;
    assign Valid_mem[3] = (state == FILL_OK && Way_sel == 2'b11) ? 1'b1 : 1'b0;




endmodule
