// Compares both arbiters and the counters to a model.
#include "Vtop.h"
#include "verilated.h"

#include <cstdio>
#include <random>

int main(int argc, char **argv)
{
    Verilated::commandArgs(argc, argv);
    Vtop top;
    std::mt19937 random(1);
    int errors = 0;
    int last = 3;
    int registered = 0;
    int count = 0;

    top.clk_reset = 1;
    top.clk_clock = 0;
    top.eval();
    top.clk_clock = 1;
    top.eval();
    top.clk_reset = 0;
    for (int cycle = 0; cycle < 5000; cycle++)
    {
        top.request = random() % 16;
        top.start = random() % 2;
        top.clk_clock = 0;
        top.eval();

        const int request = top.request;
        const int fixed = request & -request;
        int fair = 0;
        for (int i = 1; i <= 4 && fair == 0; i++)
            fair = request & 1 << (last + i) % 4;
        errors += top.fixed != fixed;
        errors += top.fair != fair;
        errors += top.registered != registered;
        errors += top.total != 2 * count;

        registered = fixed;
        count = (count + top.start) % 256;
        if (fair != 0)
            last = __builtin_ctz(fair);
        top.clk_clock = 1;
        top.eval();
    }
    printf(errors == 0 ? "PASS\n" : "FAIL: %d errors\n", errors);
    return 0;
}
