// Compares all outputs to a model.
#include "Vtop.h"
#include "verilated.h"

#include <algorithm>
#include <cstdint>
#include <cstdio>

static uint8_t apply(int operation, uint8_t a, uint8_t b)
{
    return operation == 0 ? a + b : operation == 1 ? a - b : operation == 2 ? a ^ b : a;
}

int main(int argc, char **argv)
{
    Verilated::commandArgs(argc, argv);
    Vtop top;
    int errors = 0;
    top.clk_reset = 0;
    for (int i = 0; i < 1 << 16; i++)
    {
        // Small values are more interesting than large ones.
        const uint8_t a = i & 0x8000 ? i & 0xFF : i & 0x07;
        const uint8_t b = (i >> 4 ^ i >> 9) & 0xFF;
        top.a = a;
        top.b = b;
        top.s = i >> 8 & 1;
        top.t = i >> 9 & 1;
        top.operation = i >> 10 & 3;
        top.phase = i >> 12 & 3;
        top.clk_clock = 0;
        top.eval();
        top.clk_clock = 1;
        top.eval();

        const bool isFixed = top.s && top.t;
        const bool special = !top.s && a == 200;
        errors += top.result != apply(top.operation, a, b);
        errors += top.chosen_first != (isFixed ? 1 : special ? 3 : top.s ? 2 : a);
        errors += top.chosen_valid != (isFixed ? 1 : special ? 0 : top.t);
        errors += top.shifted != a * 4;
        errors += top.divided != a / 4;
        errors += top.swapped != (uint8_t) (a << 4 | a >> 4);
        errors += top.inRange != (a >= 10 && a <= b);
        errors += top.nextPhase != (top.phase == 0 ? 1 : top.phase == 3 ? 0 : 2);
        errors += top.following != (top.s ? 2 : top.operation);
        errors += top.selected
            != (a == 0 ? 100 : a < 4 ? 10 * a : a < 6 ? b : top.s ? 1 : 0);
        errors += top.ordered_0 != std::min(a, b) || top.ordered_1 != std::max(a, b);
    }
    printf(errors == 0 ? "PASS\n" : "FAIL: %d errors\n", errors);
    return 0;
}
