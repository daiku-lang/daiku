// Compares the functions to a model for random inputs.
#include "Vtop.h"
#include "verilated.h"

#include <cstdint>
#include <cstdio>
#include <random>

static int kindOf(uint32_t instr)
{
    const uint32_t opcode = instr & 0x7F;
    const uint32_t funct3 = instr >> 12 & 7;
    const uint32_t funct7 = instr >> 25;
    if (opcode == 0x33 && funct3 == 0 && funct7 == 0)
        return 1;
    if (opcode == 0x33 && funct3 == 0 && funct7 == 0x20)
        return 2;
    if (opcode == 0x03)
        return 3;
    if (opcode == 0x23)
        return 4;
    return 0;
}

int main(int argc, char **argv)
{
    Verilated::commandArgs(argc, argv);
    Vtop top;
    std::mt19937 random(1);
    const uint32_t opcodes[] = {0x33, 0x03, 0x23, 0x6F, 0x67, 0x13};
    uint8_t timer = 0;
    int errors = 0;
    int seen = 0;

    top.clk_clock = 0;
    top.clk_reset = 1;
    top.eval();
    top.clk_clock = 1;
    top.eval();
    top.clk_reset = 0;
    for (int cycle = 0; cycle < 5000; cycle++)
    {
        const uint32_t instr = (random() & ~0x7FU | opcodes[random() % 6])
            & (random() % 2 ? 0x40000FFFU : ~0U);
        top.instr = instr;
        top.load = random() % 16 == 0;
        top.hold = random() % 4 == 0;
        top.start = random() % 8;
        top.clk_clock = 0;
        top.eval();

        const uint32_t opcode = instr & 0x7F;
        errors += top.isLoad != (opcode == 0x03);
        errors += top.rd != (instr >> 7 & 0x1F);
        errors += top.immI != instr >> 20;
        errors += top.isJump != (opcode == 0x6F || opcode == 0x67);
        errors += top.picked != (top.load ? 16 : top.start);
        errors += top.kind != kindOf(instr);
        errors += top.timer != timer;
        errors += top.parity != __builtin_parity(instr);
        seen |= 1 << top.kind;

        if (!top.hold)
            timer = top.load ? top.start : timer == 1 ? 255 : timer - 1;
        top.clk_clock = 1;
        top.eval();
    }
    printf(errors == 0 && seen == 0x1F ? "PASS\n" : "FAIL: %d errors, kinds %x\n", errors, seen);
    return 0;
}
