/// Functions with early `return`, patterns and lambdas.
module syntax.functions;

import daiku;

alias Instr = Bits!32;

@logic Bool isLoad(Instr i) => i[0 .. 7] == 0x03;
@logic auto rd    (Instr i) => i[7 .. 12];
@logic auto immI  (Instr i) => signed(i[20 .. 32]);

@logic UInt!8 blend(Bool select, UInt!8 first, UInt!8 second)
    => select ? first : second;

@logic UInt!8 pick(Bool useDefault, UInt!8 value)
    => blend(select: useDefault, first: 16, second: value);

// A local helper as a lambda. It can use values of the surrounding function.
@logic Bool isJump(Instr instr)
{
    auto opcodeIs = (Bits!7 code) => instr[0 .. 7] == code;
    return opcodeIs(bits!"1101111") || opcodeIs(bits!"1100111");
}

@logic UInt!8 nextValue(UInt!8 value, Bool load, UInt!8 start, UInt!8 reload)
{
    if (load)
        return start;

    // computing after an early return is fine
    auto next = subWrap(value, 1);
    if (next == 0)
        return reload;
    return next;
}

@component class Timer
{
    @port struct
    {
        @input  Clk clk;
        @input  Bool load;
        @input  UInt!8 start;
        @input  Bool hold;
        @output @reg UInt!8 value;
    }

    @logic override void update()
    {
        if (!port.hold)
            port.value = nextValue(port.value, port.load, port.start, 255);
    }
}

enum Kind : Bits!3 { other, add, sub, load, store }

@logic Kind classify(Instr instr)
{
    // tried in order: the first match wins
    switch (instr)
    {
        case bits!"0000000_-----_-----_000_-----_0110011": return Kind.add;
        case bits!"0100000_-----_-----_000_-----_0110011": return Kind.sub;
        case bits!"------------_-----_---_-----_0000011":  return Kind.load;
        case bits!"-------_-----_-----_---_-----_0100011": return Kind.store;
        default:                                           return Kind.other;
    }
}

@component class Functions
{
    @port struct
    {
        @input  Clk clk;
        @input  Instr instr;
        @input  Bool load;
        @input  Bool hold;
        @input  UInt!8 start;
        @output Bool isLoad;
        @output Bits!5 rd;
        @output Int!12 immI;
        @output Bool isJump;
        @output UInt!8 picked;
        @output UInt!8 timer;
        @output Kind kind;

        // uses all bits of the instruction
        @output Bits!1 parity;
    }

    Timer counter;

    @logic override void update()
    {
        counter.clk = port.clk;
        counter.load = port.load;
        counter.start = port.start;
        counter.hold = port.hold;
        port.timer = counter.value;

        port.isLoad = port.instr.isLoad;
        port.rd = port.instr.rd;
        port.immI = port.instr.immI;
        port.isJump = isJump(port.instr);
        port.picked = pick(port.load, port.start);
        port.kind = classify(port.instr);
        port.parity = reduce!"^"(port.instr);
    }
}

Design build()
{
    auto design = elaborate!(Functions)();
    design.tops[0].externalName = "functions";
    return design;
}
