// Compares both registers to a model.
#include "Vtop.h"
#include "verilated.h"

#include <cstdint>
#include <cstdio>

static uint16_t step(uint16_t state)
{
    return __builtin_parity(state & 0x002D) << 15 | state >> 1;
}

int main(int argc, char **argv)
{
    Verilated::commandArgs(argc, argv);
    Vtop top;
    uint16_t serial = 1;
    uint16_t parallel = 1;
    int errors = 0;
    top.clk_reset = 1;
    for (int cycle = 0; cycle < 70000; cycle++)
    {
        top.enable = cycle % 5 != 0;
        top.clk_clock = 0;
        top.eval();
        top.clk_clock = 1;
        top.eval();
        if (!top.clk_reset && top.enable)
        {
            serial = step(serial);
            parallel = step(step(step(parallel)));
        }
        top.clk_reset = 0;
        errors += top.serial != serial || top.parallel != parallel;
    }
    printf(errors == 0 ? "PASS\n" : "FAIL: %d errors\n", errors);
    return 0;
}
