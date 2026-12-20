// Copyright (c) 2026 2026NSCSCC contributors
// 2026NSCSCC is licensed under Mulan PSL v2.
// You can use this software according to the terms and conditions of the Mulan PSL v2.
// You may obtain a copy of Mulan PSL v2 at:
//             http://license.coscl.org.cn/MulanPSL2
// THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
// See the Mulan PSL v2 for more details.

module fetch#(
    parameter INDEX_WIDTH = 8,            //icache index width
    parameter DATA_WIDTH_CACHE = 128      //icache line width
)(
    input                                Clk,
    input                                Resetn,

    //mmu
    /*
    input     [31:0]                     Pc_pa,
    input                                Valid_pa,
    output    [31:0]                     Pc_va,
*/

    //backend
    input                                Flush,
    input      [31:0]                    Flush_pc,
    input                                Pending,
    input                                Pending_valid,

    //btb
    input                                Btb_valid,
    input      [31:0]                    Btb_target,

    //icache
    input      [DATA_WIDTH_CACHE-1:0]    Inst_fetch,
    input                                Valid_inst_fetch,
    output reg [31:0]                    Pc_fetch,
    output reg                           Valid_fetch,

    //decode
    output reg [31:0]                    Inst_decode,
    output reg [31:0]                    Pc_decode,
    output reg                           Valid_decode,
    input                                Allow_inst
);
    //icache signals
    wire [31:0] Pc_next;
    wire [31:0] Pc_pa;//for icache and todo va -> pa
    wire        Front_stall;
    wire [31:0] Line_base_next;
    wire [31:0] Line_base_btb;
    reg         Fetch_req_pending;
    reg         Prefetch_enable;

    assign Front_stall   = Pending | Pending_valid;
    assign Line_base_next = {Pc_fetch[31:4], 4'b0} + 32'd16;
    assign Line_base_btb  = {Btb_target[31:4], 4'b0};
    assign Pc_next       = Btb_valid ? Line_base_btb : Line_base_next;
    assign Pc_pa         = Pc_fetch;

    // fifo buffer
    reg [DATA_WIDTH_CACHE-1:0] Fifo_buffer;
    reg [1:0]                  Fifo_counter; // 0,1,2,3 for 4 instructions in a line
    reg                        Fifo_valid;


    wire [127:0] Current_row = Fifo_buffer;
    wire [1:0]   Current_ptr = Fifo_counter;

    //to decode
    always @(*) begin
        if (Fifo_valid && !Front_stall) begin
            Inst_decode  = Current_row[Current_ptr * 32 +: 32];
            Valid_decode = 1'b1;
            Pc_decode    = {Pc_fetch[31:4], Current_ptr, 2'b00};
        end else begin
            Inst_decode  = 32'b0;
            Valid_decode = 1'b0;
            Pc_decode    = 32'b0;
        end
    end

    always @(posedge Clk) begin
        if (!Resetn || Flush) begin
            Fifo_valid  <= 1'b0;
            Fifo_counter <= 2'b00;
            Pc_fetch    <= Flush ? {Flush_pc[31:4], 4'b0} : 32'h1c000000;
            Valid_fetch <= 1'b0;
            Fetch_req_pending <= 1'b0;
            Prefetch_enable <= 1'b1;
        end
        else begin
            //to icache: one request pulse per line; allow simple prefetch
            if (!Fetch_req_pending) begin
                if (!Fifo_valid) begin
                    Valid_fetch <= 1'b1;
                    Fetch_req_pending <= 1'b1;
                end else if (Prefetch_enable && Fifo_valid && Allow_inst && (Fifo_counter == 2'b10) && !Btb_valid) begin
                    // consume penultimate instruction then prefetch next line
                    Pc_fetch <= Line_base_next;
                    Valid_fetch <= 1'b1;
                    Fetch_req_pending <= 1'b1;
                end else begin
                    Valid_fetch <= 1'b0;
                end
            end else begin
                Valid_fetch <= 1'b0;
            end

            //capture a whole cache line once it returns
            if (Valid_inst_fetch) begin
                Fifo_buffer <= Inst_fetch;
                Fifo_valid  <= 1'b1;
                Fifo_counter <= Pc_fetch[3:2];
                Fetch_req_pending <= 1'b0;
            end

            //consume one instruction from fifo when backend is ready
            if (Fifo_valid && Allow_inst && !Front_stall) begin
                if (Fifo_counter == 2'b11) begin
                    Fifo_valid <= 1'b0;
                    Pc_fetch   <= Pc_next;
                    Fifo_counter <= 2'b00;
                end else begin
                    Fifo_counter <= Fifo_counter + 1'b1;
                end
            end

            if (Btb_valid && !Fifo_valid && !Fetch_req_pending) begin
                Pc_fetch <= Line_base_btb;
            end
        end
    end



endmodule