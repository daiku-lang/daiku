/**
 * Types of the values in a circuit graph.
 *
 * Every value in the graph has a `Scalar` type. Structs and arrays have to be split into
 * scalars when a circuit is built.
 */
module daiku.ir.types;

import std.conv : text;

/**
 * Interpretation of the bits of a `Scalar`.
 *
 * Except for `clock`, the kind is only used for debug information. Whether an operation is
 * signed or unsigned is determined by the operation and does not depend on the types of its
 * operands.
 */
enum ScalarKind
{
    bits, ///
    unsigned, ///
    signed, ///
    boolean, ///
    clock, ///
}

/**
 * Type of a single value. It consists of a kind and a width in bits. The width must be at
 * least one.
 */
struct Scalar
{
    ScalarKind kind; ///
    uint width; ///

    /// Returns a type for raw bits without a numeric interpretation.
    static Scalar bits(uint width)
    {
        return Scalar(ScalarKind.bits, width);
    }

    ///
    static Scalar unsigned(uint width)
    {
        return Scalar(ScalarKind.unsigned, width);
    }

    ///
    static Scalar signed(uint width)
    {
        return Scalar(ScalarKind.signed, width);
    }

    /// Returns a type for a truth value, which is one bit wide.
    static Scalar boolean()
    {
        return Scalar(ScalarKind.boolean, 1);
    }

    /**
     * Returns a type for clock signals. Clocks can be connected to ports, but can not be
     * used as operands of an expression.
     */
    static Scalar clock()
    {
        return Scalar(ScalarKind.clock, 1);
    }

    ///
    bool isClock() const
    {
        return kind == ScalarKind.clock;
    }

    /// Returns true if and only if this type is one bit wide and is not a clock.
    bool isBit() const
    {
        return width == 1 && !isClock;
    }

    /// Returns true if a value of type `other` can drive a place of this type.
    bool accepts(Scalar other) const
    {
        return width == other.width && isClock == other.isClock;
    }

    /// Returns a readable form of the type for use in error messages.
    string toString() const
    {
        final switch (kind)
        {
            case ScalarKind.bits:     return text("Bits!", width);
            case ScalarKind.unsigned: return text("UInt!", width);
            case ScalarKind.signed:   return text("Int!", width);
            case ScalarKind.boolean:  return "Bool";
            case ScalarKind.clock:    return "clock";
        }
    }
}
