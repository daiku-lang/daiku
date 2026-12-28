// Sends bytes to the receiver, with and without a correct stop bit.
#include "Vtop.h"
#include "verilated.h"

#include <cstdio>
#include <random>

static const int period = 16;
static Vtop top;
static int received;
static int lastData;
static int lastError;

static void send(int bit)
{
    top.rx = bit;
    for (int i = 0; i < period; i++)
    {
        top.clk_clock = 0;
        top.eval();
        top.clk_clock = 1;
        top.eval();
        if (top.valid || top.framingError)
        {
            received++;
            lastData = top.data;
            lastError = top.framingError;
        }
    }
}

int main(int argc, char **argv)
{
    Verilated::commandArgs(argc, argv);
    std::mt19937 random(1);
    int errors = 0;
    top.clk_reset = 1;
    send(1);
    top.clk_reset = 0;
    send(1);
    for (int i = 0; i < 200; i++)
    {
        const int data = random() & 0xFF;
        const int stop = random() % 4 != 0;
        received = 0;
        send(0);
        for (int bit = 0; bit < 8; bit++)
            send(data >> bit & 1);
        send(stop);
        send(1);
        send(1);
        // The low stop bit is not a start bit, as the line is only checked after the stop bit.
        errors += received < 1 || (stop && (received != 1 || lastData != data || lastError));
        if (!stop)
        {
            // Wait until the receiver is idle again.
            for (int bit = 0; bit < 12; bit++)
                send(1);
        }
    }
    printf(errors == 0 ? "PASS\n" : "FAIL: %d errors\n", errors);
    return 0;
}
