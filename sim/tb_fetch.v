// Copyright (c) 2026 2026NSCSCC contributors
// 2026NSCSCC is licensed under Mulan PSL v2.
// You can use this software according to the terms and conditions of the Mulan PSL v2.
// You may obtain a copy of Mulan PSL v2 at:
//             http://license.coscl.org.cn/MulanPSL2
// THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
// See the Mulan PSL v2 for more details.

`timescale 1ns/1ps
module tb_fetch();
    reg Clk = 0;
    reg Resetn = 0;

    // backend
    reg Flush = 0;
    reg [31:0] Flush_pc = 32'h1c000000;
    reg Pending = 0;
    reg Pending_valid = 0;

    // btb
    reg Btb_valid = 0;
    reg [31:0] Btb_target = 32'h0;

    // icache iface (fake icache)
    reg [127:0] Inst_fetch = 128'b0;
    reg Valid_inst_fetch = 0;
    wire [31:0] Pc_fetch;
    wire Valid_fetch;

    // decode
    wire [31:0] Inst_decode;
    wire [31:0] Pc_decode;
    wire Valid_decode;
    reg Allow_inst = 1;

    // instantiate DUT
    fetch #(.INDEX_WIDTH(8), .DATA_WIDTH_CACHE(128)) dut (
        .Clk(Clk),
        .Resetn(Resetn),
        .Flush(Flush),
        .Flush_pc(Flush_pc),
        .Pending(Pending),
        .Pending_valid(Pending_valid),
        .Btb_valid(Btb_valid),
        .Btb_target(Btb_target),
        .Inst_fetch(Inst_fetch),
        .Valid_inst_fetch(Valid_inst_fetch),
        .Pc_fetch(Pc_fetch),
        .Valid_fetch(Valid_fetch),
        .Inst_decode(Inst_decode),
        .Pc_decode(Pc_decode),
        .Valid_decode(Valid_decode),
        .Allow_inst(Allow_inst)
    );

    // fake icache response: when Valid_fetch asserted, wait 2 cycles then return a line
    integer resp_cnt = -1;
    reg [31:0] resp_base = 0;

    always @(posedge Clk) begin
        if (!Resetn) begin
            Valid_inst_fetch <= 0;
            Inst_fetch <= 128'b0;
            resp_cnt <= -1;
            resp_base <= 0;
        end else begin
            if (Valid_fetch) begin
                resp_cnt <= 2; // respond after 2 cycles
                resp_base <= Pc_fetch;
            end

            if (resp_cnt > 0) begin
                resp_cnt <= resp_cnt - 1;
                Valid_inst_fetch <= 0;
            end else if (resp_cnt == 0) begin
                // produce 4 words pattern based on base address
                Inst_fetch <= {resp_base + 32'd12, resp_base + 32'd8, resp_base + 32'd4, resp_base};
                Valid_inst_fetch <= 1;
                resp_cnt <= -1;
            end else begin
                Valid_inst_fetch <= 0;
            end
        end
    end

    // clock
    always #5 Clk = ~Clk;

    // monitor
    integer cycle = 0;
    always @(posedge Clk) begin
        cycle = cycle + 1;
        if (Valid_decode) begin
            $display("%0t: Decode PC=%08x Inst=%08x", $time, Pc_decode, Inst_decode);
        end
        if (Valid_fetch) begin
            $display("%0t: Fetch requested PC_base=%08x", $time, Pc_fetch);
        end
    end

    initial begin
        $dumpfile("tb_fetch.vcd");
        $dumpvars(0,tb_fetch);
        #1;
        Resetn = 0;
        #20;
        Resetn = 1;

        // run for some cycles
        #2000;
        $finish;
    end
endmodule
