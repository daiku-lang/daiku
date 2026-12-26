// Resets, counts to the maximum, and checks the wrap flag.
#include "Vtop.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>

static Vtop* dut;

static void tick() { dut->clk = 0; dut->eval(); dut->clk = 1; dut->eval(); }
static void check(bool ok, const char* what) { if (!ok) { std::printf("FAIL: %s\n", what); std::exit(1); } }

int main(int argc, char** argv)
{
    Verilated::commandArgs(argc, argv);
    dut = new Vtop;

    dut->enable = 0; dut->reset = 1; tick(); tick();
    dut->reset = 0;
    check(dut->value == 0, "value is 0 after reset");

    dut->enable = 1;
    for (int expected = 0; expected < 255; expected++)
    {
        dut->eval();
        check(dut->value == expected, "counts up");
        check(dut->wrap == 0, "no wrap before the maximum");
        tick();
    }
    dut->eval();
    check(dut->value == 255 && dut->wrap == 1, "wrap is flagged at the maximum");
    tick(); dut->eval();
    check(dut->value == 0 && dut->wrap == 0, "wraps to 0, flag lasts one cycle");

    dut->enable = 0; tick(); tick(); dut->eval();
    check(dut->value == 0, "holds while disabled");

    std::printf("PASS\n");
    delete dut;
    return 0;
}
