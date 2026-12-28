/// All operators and most functions.
module types.operators;

import daiku;
import daiku.core.hooks;

final class Operators : Component
{
    struct Port
    {
        @input UInt!8 a;
        @input UInt!8 b;
        @input Int!8 s;
        @input Int!8 t;
        @input UInt!4 n;
        @input Bool p;

        @output UInt!9 sum;
        @output UInt!9 constantLeft;
        @output Int!9 difference;
        @output Int!9 negated;
        @output UInt!8 bitwise;
        @output Bits!12 joined;
        @output UInt!16 product;
        @output Int!16 signedProduct;
        @output UInt!10 up;
        @output Int!6 down;
        @output UInt!8 variableUp;
        @output Int!8 variableDown;
        @output Bits!3 slice;
        @output Bits!3 reduced;
        @output Int!12 extended;
        @output UInt!4 truncated;
        @output UInt!8 converted;
        @output UInt!8 chosen;
        @output Bool[6] comparisons;
        @output Bool[6] signedComparisons;
        @output UInt!70 wide;
        @output Int!70 lowest;
    }

    Port port;

    override void update()
    {
        with (port)
        {
            sum = a + b;
            constantLeft = 200 - a;
            difference = s - t;
            negated = -s;
            bitwise = (a & b) | (~a ^ 15);
            joined = a ~ n;
            product = multiply(a, b);
            signedProduct = multiply(s, t);
            up = a.opHardwareShift!("<<", 2)();
            down = s.opHardwareShift!(">>", 2)();
            variableUp = shiftLeft(a, n);
            variableDown = shiftRight(s, a);
            slice = a.opHardwareSlice!(2, 5)();
            reduced = reduce!"&"(a) ~ reduce!"|"(b) ~ reduce!"^"(a);
            extended = s.extend!12;
            truncated = b.truncate!4;
            converted = bits(s).as!(UInt!8);
            chosen = select(
                p.opHardwareBinary!"||"(a.opHardwareIndex!0().asBool), a, 3);
            comparisons[0] = a.opHardwareBinary!"=="(b);
            comparisons[1] = a.opHardwareBinary!"!="(1);
            comparisons[2] = a.opHardwareBinary!"<"(b);
            comparisons[3] = a.opHardwareBinary!"<="(b);
            comparisons[4] = a.opHardwareBinary!">"(b);
            comparisons[5] = UInt!8(1).opHardwareBinary!">="(b);
            signedComparisons[0] = s.opHardwareBinary!"=="(t);
            signedComparisons[1] = p.opHardwareBinary!"=="(true).opHardwareUnary!"!"();
            signedComparisons[2] = s.opHardwareBinary!"<"(-1);
            signedComparisons[3] = s.opHardwareBinary!"<="(t);
            signedComparisons[4] = s.opHardwareBinary!">"(t);
            signedComparisons[5] = s.opHardwareBinary!">="(t);
            wide = UInt!(70).max;
            lowest = Int!(70).min;
        }
    }
}

Design build()
{
    auto design = elaborate!Operators();
    design.tops[0].externalName = "operators";
    return design;
}
