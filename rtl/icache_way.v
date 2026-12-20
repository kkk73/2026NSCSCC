// Copyright (c) 2026 2026NSCSCC contributors
// 2026NSCSCC is licensed under Mulan PSL v2.
// You can use this software according to the terms and conditions of the Mulan PSL v2.
// You may obtain a copy of Mulan PSL v2 at:
//             http://license.coscl.org.cn/MulanPSL2
// THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
// See the Mulan PSL v2 for more details.

module icache_way #(
    parameter TAG_WIDTH = 20,       //32 - 8 - 4 (offset) = 20
    parameter DATA_WIDTH = 128,     //16 bytes per line (4instructions) so WIDTH = 16B * 8 = 128 bits
    parameter INDEX_WIDTH = 8       //16KB  /16B (line) / 4 (way) = 256 lines = 8 bits
) (
    input                           Clk,
    //fetch read tag channel
    input  [INDEX_WIDTH-1:0]        Index,
    input                           Valid_index,

    output reg [TAG_WIDTH-1:0]      Tag_out,
    output reg                      Valid_tag,
    //fetch read data channel
    input [INDEX_WIDTH-1:0]         Index_read,
    input                           Valid_data,

    output reg [DATA_WIDTH-1:0]     Data_out,
    output reg                      Valid_out,
    //read&&change from mem channel
    input                           Valid_mem,
    input  [TAG_WIDTH-1:0]          Tag_mem,
    input  [DATA_WIDTH-1:0]         Data_mem,
    input  [INDEX_WIDTH-1:0]        Index_mem
);

    //sram for tag and data
    reg [TAG_WIDTH-1:0]     tag_array   [(2**INDEX_WIDTH)-1:0];
    reg [DATA_WIDTH-1:0]    data_array  [(2**INDEX_WIDTH)-1:0];
    //parallel read for tag and data
    always@(posedge Clk) begin
        if (Valid_index) begin
            Tag_out   <= tag_array[Index];
            Valid_tag <= 1'b1;
        end
        else begin
            Valid_tag <= 1'b0;
        end

    // Data Read
        if (Valid_data) begin
            Data_out  <= data_array[Index_read];
            Valid_out <= 1'b1;
        end else begin
            Valid_out <= 1'b0;
        end
    end
    //axi write
    always @(posedge Clk) begin
        if (Valid_mem) begin
            tag_array[Index_mem] <= Tag_mem;
            data_array[Index_mem] <= Data_mem;
        end
        else begin
            tag_array[Index_mem] <= tag_array[Index_mem];
            data_array[Index_mem] <= data_array[Index_mem];
        end
    end

endmodule
