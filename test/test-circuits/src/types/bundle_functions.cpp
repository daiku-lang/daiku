// Compares the number of transfers and the sum to a model.
#include "Vtop.h"
#include "verilated.h"
#include <cstdint>
#include <cstdio>
#include <cstdlib>

static void check(bool ok, const char* what) { if (!ok) { std::printf("FAIL: %s\n", what); std::exit(1); } }

int main(int argc, char** argv)
{
    Verilated::commandArgs(argc, argv);
    Vtop* dut = new Vtop;
    dut->clk_reset = 1; dut->enable = 0;
    for (int i = 0; i < 4; i++) { dut->clk_clock = i & 1; dut->eval(); }
    dut->clk_reset = 0;
    uint8_t next = 0, sum = 0, count = 0;
    for (int i = 0; i < 10000; i++)
    {
        dut->enable = std::rand() & 1;
        dut->clk_clock = 0; dut->eval();
        check(dut->sum == sum && dut->count == count, "sum and count");
        // Every fourth number is skipped.
        if (next % 4 == 3) next++;
        else if (dut->enable) { sum += next++; count++; }
        dut->clk_clock = 1; dut->eval();
    }
    std::printf("PASS\n");
    delete dut;
    return 0;
}
