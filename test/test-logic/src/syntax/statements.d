/// Statements and operators which are not part of the other tests. `statements.cpp` simulates it.
module syntax.statements;

import daiku;

enum Operation : Bits!2
{
    add,
    subtract,
    both,
    nothing,
}

/// Two bits can also represent a value which is not a member.
enum Phase : Bits!2
{
    idle,
    busy,
    done,
}

struct Pair
{
    UInt!8 first;
    Bool   valid;
}

/// All cases return, so no other `return` is necessary.
@logic UInt!8 apply(Operation operation, UInt!8 a, UInt!8 b)
{
    final switch (operation)
    {
        case Operation.add:
            return addWrap(a, b);
        case Operation.subtract:
            return subWrap(a, b);
        case Operation.both:
            return (a ^ b);
        case Operation.nothing:
            return a;
    }
}

/// Returns a struct, and returns in nested statements.
@logic Pair choose(Bool s, Bool t, UInt!8 a)
{
    if (s)
    {
        if (t)
            return Pair(1, true);
        a = 2;
    }
    else if (a == 200)
        return Pair(3, false);
    return Pair(a, t);
}

/// The behavior of the fourth value has to be specified.
@logic Phase nextPhase(Phase phase)
{
    final switch (phase)
    {
        case Phase.idle:
            return Phase.busy;
        case Phase.busy:
            return Phase.done;
        case Phase.done:
            return Phase.done;
        default:
            return Phase.idle;
    }
}

@component class Statements
{
    @port struct
    {
        @input  Clk clk;
        @input  Operation operation;
        @input  Bool s;
        @input  Bool t;
        @input  UInt!8 a;
        @input  UInt!8 b;
        @output UInt!8 result;
        @output Pair chosen;
        @output UInt!10 shifted;
        @output UInt!6 divided;
        @output Bits!8 swapped;
        @output UInt!8 selected;
        @output Bool inRange;
        @output Operation following;
        @input  Bits!2 phase;
        @output Phase nextPhase;
        @output UInt!8[2] ordered;
    }

    @logic override void update()
    {
        port.result = apply(port.operation, port.a, port.b);
        port.chosen = choose(port.s, port.t, port.a);
        port.shifted = port.a << 2;
        port.divided = port.a >> 2;
        port.swapped = port.a[0 .. 4] ~ port.a[4 .. $];
        port.inRange = (port.a >= 10) && !(port.a > port.b);
        port.nextPhase = nextPhase(port.phase.as!Phase);
        port.following = port.s ? Operation.both : port.operation;

        switch (port.a)
        {
            case 0:
                port.selected = 100;
                break;
            static foreach (i; 1 .. 4)
            {
                case i:
                    port.selected = 10 * i;
                    break;
            }
            case 4, 5:
                port.selected = port.b;
                break;
            default:
                port.selected = port.s ? 1 : 0;
        }

        UInt!8[2] pair = [port.a, port.b];
        if (port.a > port.b)
            pair = [port.b, port.a];
        port.ordered = pair;

        // The assertion only applies if the function did not return before.
        if (port.a == 7)
            return;
        ensure(port.a != 7, "not reached for 7");
    }
}

Design build()
{
    auto design = elaborate!Statements();
    design.tops[0].externalName = "statements";
    return design;
}
