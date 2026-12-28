/**
 * Implementation of the hardware types.
 *
 * All functions in this module take the width of values as normal arguments, so that the
 * hardware types and the functions in `daiku.operations` can be small templates.
 */
module daiku.core.value;

import std.conv : text;

import daiku.glue;
import daiku.ir;

/**
 * The contents of a hardware value.
 *
 * A handle refers to a place, to the value of a local variable or to a constant. Copying a
 * handle always yields a variable or a constant. Assigning to a copy of a register does
 * therefore not affect the register.
 */
struct Handle
{
    package Place place;

    // True for outputs and for copies of outputs. It is an error to read their value.
    package bool isWriteOnly;

    // Name of a child which is not assigned yet, or null. It is an error to use its ports.
    package string unassignedChild;
    private Variable variable;

    // Constants are converted to a node when they are used, as hardware values can also be
    // created at compile time.
    private long literal;
    private bool isLiteral;

    this(ref return scope inout Handle other) inout
    {
        isWriteOnly = other.isWriteOnly;
        unassignedChild = other.unassignedChild;
        if (other.place !is null)
        {
            variable = cast(inout) Variable.of(cast(Value) other.place);
            literal = 0;
            isLiteral = false;
        }
        else
        {
            variable = other.variable.copy();
            literal = other.literal;
            isLiteral = other.isLiteral;
        }
    }

    // If a static array is assigned, D only calls the copy constructor of the elements if
    // they have a destructor. Without it, incorrect assignments could not be detected.
    ~this()
    {
    }

    package void setNode(Value node)
    {
        variable = Variable.of(node);
        // The initial value of an enum is a constant.
        isLiteral = false;
    }

    /// Make this the handle of a constant.
    package void setLiteral(Scalar type, long value, SourceLocation location)
    {
        // Also records where the variable is declared.
        variable = Variable.of(null);
        isLiteral = true;
        literal = value;
        if (const message = literalError(type, value))
        {
            if (__ctfe)
            {
                assert(false, message);
            }
            reportError(message, location);
            literal = 0;
        }
    }

    /// Set the name of a local variable which was just declared.
    package void setName(string name)
    {
        // Ports and registers already have a name.
        if (place is null)
        {
            variable.declare(name);
        }
    }

    /// Returns true if this is a variable which has never been assigned.
    package bool isEmpty() const
    {
        return place is null && !isLiteral && unassignedChild is null && !variable.isAssigned;
    }

    /// Report an error if this is the port of a child which is not assigned yet.
    private bool checkChild(SourceLocation location)
    {
        if (unassignedChild is null)
        {
            return true;
        }
        reportError(text("child \"", unassignedChild, "\" is used before it is assigned"),
            location);
        return false;
    }

    /// The value of a constant, or zero for all other handles.
    package long initialValue() const
    {
        return isLiteral ? literal : 0;
    }

    /// Returns the current value.
    package Value read(Scalar type, SourceLocation location) const
    {
        // Reading a value does not modify it, but the graph is not const.
        return (cast(Handle*) &this).readValue(type, location);
    }

    private Value readValue(Scalar type, SourceLocation location)
    {
        if (!checkChild(location))
        {
            return dontCare(type);
        }
        if (isWriteOnly)
        {
            // The value of a copy is the port.
            auto port = place !is null ? place : variable.read(type, location);
            reportError(describe(port) ~ " can not be read", location);
            return dontCare(type);
        }
        if (place !is null)
        {
            return place;
        }
        if (isLiteral && variable.isValid)
        {
            return literalNode(type, literal, location);
        }
        return variable.read(type, location);
    }

    /// Assign a value to the place or to the variable.
    package void assign(Scalar type, Value value, SourceLocation location)
    {
        if (!checkChild(location))
        {
            return;
        }
        if (place !is null)
        {
            drive(place, value, location);
            return;
        }
        if (isLiteral)
        {
            variable.initialize(literalNode(type, literal, location));
            isLiteral = false;
        }
        isWriteOnly = false;
        variable.assign(value, location);
    }
}

/// The clock domain of the component which is being built. The clock is null if there is none.
package(daiku) ClockDomain currentDomain;

package(daiku) SourceLocation locationOf(string file, size_t line)
{
    // The line is zero in functions which were generated by the compiler.
    return line == 0 ? SourceLocation.init : SourceLocation(file, cast(uint) line);
}

/// Returns a message if a constant can not be represented, and null otherwise.
package string literalError(Scalar type, long value)
{
    return fits(type, value) ? null : text("constant ", value, " does not fit in ", type);
}

private bool fits(Scalar type, long value)
{
    const isSigned = type.kind == ScalarKind.signed;
    const bits = isSigned ? type.width - 1 : type.width;
    const minimum = isSigned ? (bits >= 63 ? long.min : -(1L << bits)) : 0;
    return value >= minimum && (bits >= 63 || value < 1L << bits);
}

package(daiku) Value literalNode(Scalar type, long value, SourceLocation location)
{
    auto result = constant(type, value);
    result.location = location;
    return result;
}

/// Create an expression.
package(daiku) Value operate(Operation operation, Scalar type, Value[] operands,
    SourceLocation location, uint parameter = 0)
{
    auto result = activeDesign.expression(operation, type, operands, parameter);
    result.location = location;
    return result;
}

/// Extend a value to the width of `type`. Whether the sign is extended depends on the value.
package(daiku) Value extended(Value value, Scalar type, SourceLocation location)
{
    const missing = type.width - value.type.width;
    if (missing == 0)
    {
        return value;
    }
    Value upper;
    if (value.type.kind == ScalarKind.signed)
    {
        auto sign = operate(Operation.extract, Scalar.bits(1), [value], location,
            value.type.width - 1);
        upper = operate(Operation.replicate, Scalar.bits(missing), [sign], location);
    }
    else
    {
        upper = literalNode(Scalar.bits(missing), 0, location);
    }
    return operate(Operation.concat, type, [upper, value], location);
}

/// Perform an operation after extending both operands to the width of the result.
package(daiku) Value widened(Operation operation, Scalar type, Value left, Value right,
    SourceLocation location)
{
    return operate(operation, type,
        [extended(left, type, location), extended(right, type, location)], location);
}

/// Extract the bits starting at `low`. The number of bits is determined by the type.
package(daiku) Value extracted(Value value, uint low, Scalar type, SourceLocation location)
{
    return operate(Operation.extract, type, [value], location, low);
}
