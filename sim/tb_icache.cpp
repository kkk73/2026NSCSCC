// Copyright (c) 2026 2026NSCSCC contributors
// 2026NSCSCC is licensed under Mulan PSL v2.
// You can use this software according to the terms and conditions of the Mulan PSL v2.
// You may obtain a copy of Mulan PSL v2 at:
//             http://license.coscl.org.cn/MulanPSL2
// THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT, MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
// See the Mulan PSL v2 for more details.

#include "Vicache.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
#include <iostream>
#include <memory>

double main_time = 0;

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    auto top = std::make_unique<Vicache>();

    Verilated::traceEverOn(true);
    auto tfp = std::make_unique<VerilatedVcdC>();
    top->trace(tfp.get(), 99);
    tfp->open("icache_verilator.vcd");

    // Initialize inputs
    top->Aclk = 0;
    top->Aresetn = 0;
    top->Ic_arready = 1;
    top->Ic_rvalid = 0;
    top->Ic_rlast = 0;
    top->Valid_fetch = 1;
    top->Pc_fetch = 0x1c000000;

    int burst_count = 0;
    int hit_count = 0;

    // Internal state representing registers (FFs)
    bool     r_valid_ff = 0;
    bool     r_last_ff  = 0;
    uint32_t r_data_ff  = 0;

    while (main_time < 2000) {
        // --- 1. FALLING EDGE ---
        top->Aclk = 0;
        top->eval();
        tfp->dump(main_time);
        main_time += 5;

        if (main_time > 100) top->Aresetn = 1;

        // --- 2. UPDATE INTERNAL REGS (Sequential Logic) ---
        if (top->Aresetn) {
            if (top->Ic_arvalid && top->Ic_arready && !r_valid_ff) {
                burst_count = 0;
                r_valid_ff = 1;
                r_data_ff = 0x12340000;
                r_last_ff = 0;
            } else if (r_valid_ff && top->Ic_rready) {
                if (r_last_ff) {
                    r_valid_ff = 0;
                    r_last_ff = 0;
                    if (top->Pc_fetch == 0x1c000000) top->Pc_fetch = 0x1c000100;
                } else {
                    burst_count++;
                    r_data_ff = 0x12340000 + burst_count;
                    r_last_ff = (burst_count == 3);
                }
            }

            // CPU Address change
            if (top->Valid_inst_fetch) {
                hit_count++;
                if (hit_count >= 20 && top->Pc_fetch == 0x1c000000) {
                    // Handled inside logic now
                }
            }
        }

        // --- 3. RISING EDGE & SYNCHRONOUS UPDATE ---
        // Step 1: Trigger the edge in the model
        top->Aclk = 1;
        top->eval();

        // Step 2: Update the 'pins' for NEXT cycle's sampling
        // This emulates the behavior where signals change AFTER the edge (non-blocking)
        top->Ic_rvalid = r_valid_ff;
        top->Ic_rlast  = r_last_ff;
        top->Ic_rdata  = r_data_ff;

        tfp->dump(main_time);
        main_time += 5;
    }

    top->final();
    tfp->close();
    return 0;
}
