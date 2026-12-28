/**
 * Functions which are called by the compiler.
 *
 * The Daiku compiler replaces statements and declarations by the functions and types in this
 * module. It always uses this module, so there is no need to import it.
 *
 * Operators are implemented by members of the hardware types instead, see `daiku.core.types`.
 */
module daiku.core.hooks;

import std.conv : text;
import std.traits : isAbstractClass, Unqual;

import daiku.core.component;
import daiku.core.types;
import daiku.core.value;
import daiku.glue;
import daiku.ir;

/// Called for `if (condition)`.
void ifElse(Bool condition, scope void delegate() thenBody, scope void delegate() elseBody = null,
    string file = __FILE__, size_t line = __LINE__)
{
    const location = locationOf(file, line);
    when(condition.read(location), thenBody, elseBody, location);
}

/**
 * Called for `condition ? whenTrue : whenFalse`.
 *
 * Both values need the same type, which can also be a struct or a static array of hardware
 * values.
 *
 * Returns:
 * `whenTrue` if `condition` is true, `whenFalse` otherwise.
 */
auto select(A, B)(Bool condition, A whenTrue, B whenFalse, string file = __FILE__,
    size_t line = __LINE__)
{
    static if (isHardware!A || isHardware!B)
    {
        alias T = OperandType!("?:", A, B);
        static assert(isOperandFor!(T, A) && isOperandFor!(T, B),
            "both values of `?:` need the same type, not " ~ A.stringof ~ " and " ~ B.stringof);
        const location = locationOf(file, line);
        // The type of the operands can also be an enum.
        return cast(T) T.fromNode(operate(Operation.mux, T.hardwareType, [
            condition.read(location),
            toOperand!(T, "?:")(whenTrue, file, line), toOperand!(T, "?:")(whenFalse, file, line),
        ], location));
    }
    else
    {
        static assert(is(immutable A == immutable B) && isHardwareData!A,
            "`?:` needs two hardware values of the same type, not " ~ A.stringof ~ " and "
            ~ B.stringof);
        Unqual!A result;
        foreach (index, ref element; result.tupleof)
        {
            element = select(condition, whenTrue.tupleof[index], whenFalse.tupleof[index], file,
                line);
        }
        return result;
    }
}

/**
 * Called for `sink = source` if D would not call an assignment operator.
 *
 * This is the case for static arrays, enums and structs without their own operator. The signals of
 * a port which consists of multiple signals are connected according to their direction.
 */
void assign(Sink, Source)(ref Sink sink, auto ref Source source, string file = __FILE__,
    size_t line = __LINE__)
{
    static assert(is(immutable Source == immutable Sink),
        "can not assign " ~ Source.stringof ~ " to " ~ Sink.stringof);
    static if (containsBundle!Sink)
    {
        connect(sink, source, file, line);
    }
    else static if (isHardware!Sink)
    {
        sink.opAssign(source, file, line);
    }
    else
    {
        static assert(isHardwareData!Sink, "`=` can not be used for " ~ Sink.stringof
            ~ ", as it does not only contain hardware values");
        static if (is(Sink : E[size], E, size_t size))
        {
            foreach (index, ref element; sink)
            {
                assign(element, source[index], file, line);
            }
        }
        else
        {
            foreach (index, ref element; sink.tupleof)
            {
                assign(element, source.tupleof[index], file, line);
            }
        }
    }
}

/// Called for `sink = void`. The value of `sink` is not defined.
void assignUndefined(T)(ref T sink, string file = __FILE__, size_t line = __LINE__)
{
    static assert(isHardwareData!T, "`= void` can not be used for " ~ T.stringof);
    eachValue!((ref element)
    {
        alias Element = typeof(element);
        element.opAssign(Element.fromNode(dontCare(Element.hardwareType)), file, line);
    })(sink);
}

/// Called after the declaration of a local variable to set the name of all its values.
void setName(T)(ref T variable, string name)
{
    static if (isHardware!T)
    {
        variable.handle.setName(name);
    }
    else static if (is(T : E[size], E, size_t size))
    {
        foreach (index, ref element; variable)
        {
            setName(element, text(name, "[", index, "]"));
        }
    }
    else static if (isHardwareData!T)
    {
        foreach (index, ref element; variable.tupleof)
        {
            setName(element, name ~ "." ~ __traits(identifier, T.tupleof[index]));
        }
    }
}

/**
 * Called at the start of a function which contains a `return` in a branch.
 *
 * Params:
 *     T = the return type of the function
 */
ReturnList!T createReturnList(T)()
{
    static assert(is(T == void) || isHardwareData!T,
        "`return` depends on a hardware value, so the function has to return a hardware type,"
        ~ " not " ~ T.stringof);
    ReturnList!T result;
    result.id = enterFunction();
    return result;
}

/// The values which are returned by a function in the branches of `if` statements.
struct ReturnList(T)
{
    private size_t id;

    static if (is(T == void))
    {
        /// Called for a `return` in a branch.
        void addReturn(string file = __FILE__, size_t line = __LINE__)
        {
            markReturned(id, locationOf(file, line));
        }

        /// Called at the end of the function.
        void finish()
        {
            leaveFunction(id);
        }
    }
    else
    {
        // The hardware types keep track of the branch in which they were created. The nodes are
        // stored instead, as they are used after the branch.
        private Value[] conditions;
        private Value[][] values;

        /// ditto
        void addReturn(T value, string file = __FILE__, size_t line = __LINE__)
        {
            const location = locationOf(file, line);
            conditions ~= markReturned(id, location);
            Value[] nodes;
            eachValue!((ref element)
            {
                nodes ~= element.read(location);
            })(value);
            values ~= nodes;
        }

        /// Called at the end of the function if it does not end with a `return`.
        T finish(string file = __FILE__, size_t line = __LINE__)
        {
            const location = locationOf(file, line);
            if (!leaveFunction(id))
            {
                reportError("the function does not return a value on every path", location);
            }
            // One of the statements is reached in every case, so the last one does not need its
            // condition.
            conditions = conditions[0 .. $ - 1];
            auto last = toValue(values[$ - 1]);
            values = values[0 .. $ - 1];
            return combine(last, file, line);
        }

        /// Called for a `return` at the end of the function.
        T finish(T last, string file = __FILE__, size_t line = __LINE__)
        {
            leaveFunction(id);
            return combine(last, file, line);
        }

        // The first statement whose condition is true determines the result.
        private T combine(T last, string file, size_t line)
        {
            T result = last;
            foreach_reverse (index, condition; conditions)
            {
                T next = select(Bool.fromNode(condition), toValue(values[index]), result, file,
                    line);
                result = next;
            }
            return result;
        }

        private static T toValue(Value[] nodes)
        {
            T result;
            size_t index;
            eachValue!((ref element)
            {
                element.handle.setNode(nodes[index]);
                index++;
            })(result);
            return result;
        }
    }
}

/// Attribute which is added to fields which are declared with `= void`.
struct undefinedValue
{
}

/// Attribute which is added to components which are declared with `extern(Verilog, "name")`.
struct externalName
{
    /// The name in the generated code. If it is null, the name of the component is used.
    string name;
}

/// Selects the constructor which does not add an instance, see `ComponentMembers`.
struct Definition
{
}

/**
 * Members which are added to every `@component class` by the compiler.
 *
 * The constructor creates an instance in the current component. The function `connect` has a
 * parameter for each port, with the same name and in the same order. All parameters are optional.
 * If the port is an output, it is assigned to the argument.
 */
mixin template ComponentMembers()
{
    ///
    this(string opHardwareFile = __FILE__, size_t opHardwareLine = __LINE__)
    {
        imported!"daiku.core.hooks".createInstance(this, opHardwareFile, opHardwareLine);
    }

    // Used by the library for objects which do not represent an instance.
    this(imported!"daiku.core.hooks".Definition)
    {
    }

    mixin(imported!"daiku.core.hooks".connectDeclaration!(typeof(this)));
}

/// Called by the constructor of a component.
void createInstance(T)(T object, string file, size_t line)
{
    // D also calls the constructors of all base classes, which can be abstract.
    static if (!isAbstractClass!T)
    {
        if (typeid(object) !is typeid(T))
        {
            return;
        }
        const location = locationOf(file, line);
        if (!isBuilding)
        {
            reportError(T.stringof ~ " can only be created in the function `update` of a"
                ~ " component, or in a function which is called by it", location);
            return;
        }
        addInstance(object, null, location);
    }
}

/// The declaration of `connect`. Empty if the class `T` does not declare a port itself.
template connectDeclaration(T)
{
    static if (is(T.Port == struct) && __traits(isSame, __traits(parent, T.Port), T))
    {
        enum connectDeclaration = {
            string parameters;
            string statements;
            static foreach (index, field; T.Port.tupleof)
            {{
                enum name = __traits(identifier, field);
                enum type = text("typeof(Port.tupleof[", index, "])");
                // The signals of a bundle have different directions.
                static if (isPassedByReference!field)
                {
                    parameters ~= text("ref ", type, " ", name,
                        " = imported!`daiku.core.hooks`.missing!(", type, "), ");
                }
                else
                {
                    parameters ~= text(type, " ", name,
                        " = imported!`daiku.core.hooks`.notConnected!(", type, "), ");
                }
                statements ~= text("imported!`daiku.core.hooks`.connectPort!(Port, ", index,
                    ")(this.port.tupleof[", index, "], ", name,
                    ", opHardwareFile, opHardwareLine);\n");
            }}
            return "final void connect(" ~ parameters ~ "string opHardwareFile = __FILE__,"
                ~ " size_t opHardwareLine = __LINE__)\n{\n" ~ statements ~ "}\n";
        }();
    }
    else
    {
        enum connectDeclaration = "";
    }
}

private enum isPassedByReference(alias field) = directionOf!field == Direction.output
    || containsBundle!(typeof(field));

/**
 * Default value of a parameter of `connect` which is passed by reference. Only the address is
 * used.
 */
T missing(T) = T.init;

/// Default value of all other parameters of `connect`.
T notConnected(T)()
{
    T result;
    eachValue!((ref element)
    {
        // The initial value of an enum is a constant.
        element.handle = Handle.init;
    })(result);
    return result;
}

/// Called by `connect` for each port of the child.
void connectPort(Port, size_t index, T)(ref T port, ref T argument, string file,
    size_t line)
{
    static if (isPassedByReference!(Port.tupleof[index]))
    {
        if (&argument is &missing!T)
        {
            return;
        }
    }
    else
    {
        bool isEmpty = true;
        eachValue!((ref element)
        {
            isEmpty = isEmpty && element.handle.isEmpty;
        })(argument);
        if (isEmpty)
        {
            return;
        }
    }
    static if (directionOf!(Port.tupleof[index]) == Direction.input)
    {
        assign(port, argument, file, line);
    }
    else
    {
        assign(argument, port, file, line);
    }
}

/// Call a function for all hardware values in a struct or a static array.
private void eachValue(alias visit, T)(ref T value)
{
    static if (isHardware!T)
    {
        visit(value);
    }
    else static if (is(T : E[size], E, size_t size))
    {
        foreach (ref element; value)
        {
            eachValue!visit(element);
        }
    }
    else
    {
        foreach (ref element; value.tupleof)
        {
            eachValue!visit(element);
        }
    }
}

// The types of the results.
unittest
{
    UInt!8 u;
    Bool c;

    static assert(is(typeof(select(c, u, 1)) == UInt!8));
    static assert(__traits(compiles, ifElse(c, {})));
    static assert(__traits(compiles, assign(u, u)));
}

// Operations which must not compile.
unittest
{
    UInt!8 u;
    Int!8 i;
    Bool c;

    static assert(!__traits(compiles, select(u, u, u)));
    static assert(!__traits(compiles, select(c, u, i)));
    static assert(!__traits(compiles, ifElse(u, {})));
    static assert(!__traits(compiles, assign(u, i)));
}
