// Compares all results to the same operations in C++.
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
        const uint8_t a = std::rand(), b = std::rand(), n = std::rand() & 15, p = std::rand() & 1;
        const int8_t s = std::rand(), t = std::rand();
        dut->a = a; dut->b = b; dut->n = n; dut->p = p; dut->s = s; dut->t = t;
        dut->eval();
        check(dut->sum == a + b, "sum");
        check(dut->constantLeft == ((200 - a) & 0x1FF), "constantLeft");
        check(dut->difference == ((s - t) & 0x1FF), "difference");
        check(dut->negated == (-s & 0x1FF), "negated");
        check(dut->bitwise == (((a & b) | (~a ^ 15)) & 0xFF), "bitwise");
        check(dut->joined == ((a << 4) | n), "joined");
        check(dut->product == a * b, "product");
        check(dut->signedProduct == ((s * t) & 0xFFFF), "signedProduct");
        check(dut->up == a << 2, "up");
        check(dut->down == ((s >> 2) & 0x3F), "down");
        check(dut->variableUp == ((a << n) & 0xFF), "variableUp");
        check(dut->variableDown == ((s >> (a > 7 ? 7 : a)) & 0xFF), "variableDown");
        check(dut->slice == ((a >> 2) & 7), "slice");
        check(dut->reduced == ((a == 255) << 2 | (b != 0) << 1 | __builtin_parity(a)), "reduced");
        check(dut->extended == (s & 0xFFF), "extended");
        check(dut->truncated == (b & 15), "truncated");
        check(dut->converted == (s & 0xFF), "converted");
        check(dut->chosen == ((p || (a & 1)) ? a : 3), "chosen");
        check(dut->comparisons_0 == (a == b), "eq");
        check(dut->comparisons_1 == (a != 1), "ne");
        check(dut->comparisons_2 == (a < b), "lt");
        check(dut->comparisons_3 == (a <= b), "le");
        check(dut->comparisons_4 == (a > b), "gt");
        check(dut->comparisons_5 == (1 >= b), "ge");
        check(dut->signedComparisons_0 == (s == t), "signed eq");
        check(dut->signedComparisons_1 == !p, "not");
        check(dut->signedComparisons_2 == (s < -1), "signed lt");
        check(dut->signedComparisons_3 == (s <= t), "signed le");
        check(dut->signedComparisons_4 == (s > t), "signed gt");
        check(dut->signedComparisons_5 == (s >= t), "signed ge");
        check(dut->wide[0] == ~0u && dut->wide[1] == ~0u && dut->wide[2] == 0x3F, "wide");
        check(dut->lowest[0] == 0 && dut->lowest[1] == 0 && dut->lowest[2] == 0x20, "lowest");
    }
    std::printf("PASS\n");
    delete dut;
    return 0;
}
