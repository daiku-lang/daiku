// Sends numbers through the pipeline. Both sides stall randomly.
#include "Vtop.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>

static Vtop* dut;

static void check(bool ok, const char* what) { if (!ok) { std::printf("FAIL: %s\n", what); std::exit(1); } }

// Returns the number of cycles which are required to transfer all words.
static int transfer(int count, int sourceStall, int sinkStall)
{
    int sent = 0, received = 0, cycles = 0;
    bool offered = false;
    while (received < count)
    {
        check(++cycles < 100 * count, "makes progress");
        // A source must not withdraw a word.
        offered = offered || (sent < count && std::rand() % 100 >= sourceStall);
        dut->source_valid = offered;
        dut->source_data = offered ? (sent * 7) & 0xFFFF : std::rand() & 0xFFFF;
        dut->sink_ready = std::rand() % 100 >= sinkStall;
        dut->clk_clock = 0; dut->eval();
        if (dut->source_valid && dut->source_ready) { sent++; offered = false; }
        if (dut->sink_valid && dut->sink_ready)
        {
            check(dut->sink_data == ((received * 7) & 0xFFFF), "data arrives in order");
            received++;
        }
        dut->clk_clock = 1; dut->eval();
    }
    check(sent == count, "nothing is duplicated");
    return cycles;
}

int main(int argc, char** argv)
{
    Verilated::commandArgs(argc, argv);
    dut = new Vtop;
    dut->clk_reset = 1; dut->source_valid = 0; dut->sink_ready = 0;
    for (int i = 0; i < 4; i++) { dut->clk_clock = i & 1; dut->eval(); }
    dut->clk_reset = 0;
    check(transfer(1000, 0, 0) <= 1003, "full throughput");
    transfer(20000, 50, 0);
    transfer(20000, 0, 50);
    transfer(20000, 40, 60);
    transfer(20000, 70, 30);
    std::printf("PASS\n");
    delete dut;
    return 0;
}
