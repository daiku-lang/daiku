// Compares all results to the same code in C++.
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
    std::srand(1);
    for (int i = 0; i < 20000; i++)
    {
        const uint8_t a = std::rand(), b = std::rand();
        const bool s = std::rand() & 1, t = std::rand() & 1;
        dut->a = a; dut->b = b; dut->s = s; dut->t = t;
        dut->eval();
        uint8_t next = a;
        if (s) { next++; uint8_t inner = next; if (t) inner = b; next = inner + 1; }
        else if (t) next = 9;
        check(dut->nested == next, "nested");
        check(dut->larger == (a > b ? a : b), "larger");
        check(dut->result_value == (s ? (t ? a : 4) : b), "result.value");
        check(dut->result_valid == t, "result.valid");
        check(dut->swapped_0 == (s ? b : a) && dut->swapped_1 == (s ? a : b), "swapped");
    }
    std::printf("PASS\n");
    delete dut;
    return 0;
}
