/**
 * Components and their elaboration.
 *
 * A component is a class which is derived from `Component`. The struct `Port` describes its
 * interface, and the function `update` describes its logic. All other fields are registers
 * or instances of other components.
 *
 * The function `elaborate` builds the circuit of a component. It creates all ports,
 * registers and instances and then calls `update` once.
 */
module daiku.core.component;

import std.conv : text;
import std.traits : hasUDA, isAbstractClass;

import daiku.core.attribute;
import daiku.core.hooks;
import daiku.core.types;
import daiku.core.value;
import daiku.glue;
import daiku.ir;

public import daiku.ir : Design, ResetStyle;

///
unittest
{
    import daiku;

    static final class Counter(uint width) : Component
    {
        struct Port
        {
            @input Clk clk;
            @input Bool enable;
            @output @reg UInt!width value;
            @output Bool wrap;
        }

        Port port;

        override void update()
        {
            port.wrap = and(port.enable, eq(port.value, UInt!(width).max));
            when(port.enable, {
                port.value = addWrap(port.value, 1);
            });
        }
    }

    auto design = elaborate!(Counter!8)();
    assert(design.tops[0].port("value").type.width == 8);
}

/// Base class of all components.
abstract class Component
{
    /**
     * Describes the logic of the component.
     *
     * This function is called once when the component is built. The registers and the ports
     * can be used to read the values at the current clock edge. Assignments to registers
     * take effect at the next clock edge.
     */
    abstract void update();
}

/**
 * A clock signal and the corresponding reset signal.
 *
 * A component which contains registers needs exactly one input of this type.
 */
struct Clk
{
    ClockSignal clock; ///

    /// The reset signal, which is active if it is true.
    Bool reset;

    ///
    void opAssign(Clk source, string file = __FILE__, size_t line = __LINE__)
    {
        clock.opAssign(source.clock, file, line);
        reset.opAssign(source.reset, file, line);
    }
}

/**
 * Build a design with one top-level component.
 *
 * Params:
 *     Top = the top-level component
 *     resetStyle = specifies how the reset signals of all components work
 *
 * Throws:
 * `DesignException` if the design contains errors.
 */
Design elaborate(Top : Component)(ResetStyle resetStyle = ResetStyle.sync)
{
    auto previous = state;
    state = State(resetStyle);
    scope (exit)
    {
        state = previous;
    }
    return elaborateTop!Top((component)
    {
        build(new Top(), component);
    }).design;
}

/**
 * Connect two ports which consist of multiple signals.
 *
 * The signals are connected according to their direction. If a signal is an output of the
 * producer, `source` is assigned to `sink`. All other signals are assigned in the opposite
 * direction.
 */
void connect(T)(ref T sink, ref T source, string file = __FILE__, size_t line = __LINE__)
    if (containsBundle!T)
{
    static if (is(T : E[size], E, size_t size))
    {
        foreach (index, ref element; sink)
        {
            connect(element, source[index], file, line);
        }
    }
    else
    {
        connectFields(sink, source, file, line);
    }
}

private void connectFields(T)(ref T sink, ref T source, string file, size_t line)
{
    foreach (index, ref element; sink.tupleof)
    {
        connectField!(directionOf!(T.tupleof[index]))(
            element, source.tupleof[index], file, line);
    }
}

private void connectField(Direction direction, T)(ref T sink, ref T source, string file,
    size_t line)
{
    static if (direction == Direction.input)
    {
        connectField!(Direction.output)(source, sink, file, line);
    }
    else static if (containsBundle!T)
    {
        connect(sink, source, file, line);
    }
    else
    {
        assign(sink, source, file, line);
    }
}

/// True if `T` is a struct whose fields have directions.
template isBundle(T)
{
    static if (is(T == struct) && !isHardware!T)
    {
        enum isBundle = {
            // If only some fields have a direction, an error is reported when the struct is
            // used. It must not be treated like a struct without directions.
            bool result = false;
            static foreach (field; T.tupleof)
            {
                result |= hasUDA!(field, input) || hasUDA!(field, output);
            }
            return result;
        }();
    }
    else
    {
        enum isBundle = false;
    }
}

/// True if `T` is a struct whose fields have directions, or a static array of such structs.
package template containsBundle(T)
{
    static if (is(T : E[size], E, size_t size))
    {
        enum containsBundle = containsBundle!E;
    }
    else
    {
        enum containsBundle = isBundle!T;
    }
}

/// State which is used while a design is being built.
private struct State
{
    ResetStyle resetStyle;

    // The objects which were used to build each component. Only used for lookup.
    Component[daiku.ir.Component] objects;
}

private State state;

private enum sourceLocationOf(alias symbol) = SourceLocation(
    __traits(getLocation, symbol)[0], __traits(getLocation, symbol)[1]);

private template directionOf(alias field)
{
    enum isInput = hasUDA!(field, input);
    static assert(isInput != hasUDA!(field, output),
        "port `" ~ __traits(identifier, field) ~ "` needs either `@input` or `@output`");
    enum directionOf = isInput ? Direction.input : Direction.output;
}

/// The kinds of registers, or `none` if a field is not a register.
private enum RegisterKind
{
    none,
    reset,
    initOnly,
    noReset,
}

private template registerKindOf(alias field)
{
    enum registerKindOf = {
        auto result = RegisterKind.none;
        static foreach (attribute; __traits(getAttributes, field))
        {
            static if (__traits(isSame, attribute, reg) || is(attribute == reg!()))
            {
                result = RegisterKind.reset;
            }
            else static if (is(attribute == reg!initOnly))
            {
                result = RegisterKind.initOnly;
            }
            else static if (is(attribute == reg!noReset))
            {
                result = RegisterKind.noReset;
            }
        }
        if (result != RegisterKind.none && hasUDA!(field, undefinedValue))
        {
            result = RegisterKind.noReset;
        }
        return result;
    }();
}

/// The number of clocks of a component.
private template clockCount(T)
{
    enum clockCount = {
        size_t result = 0;
        static if (hasPort!T)
        {
            static foreach (field; typeof(T.port).tupleof)
            {
                static if (is(typeof(field) == Clk))
                {
                    static assert(directionOf!field == Direction.input,
                        "clocks which are an output are not supported");
                    result++;
                }
            }
        }
        return result;
    }();
}

private enum hasPort(T) = is(typeof(T.port) == struct);

/// Called for every signal which is part of a port or a register.
private alias Visitor = void delegate(ref Handle handle, Signal signal);

/// Describes a signal which is part of a port or a register.
private struct Signal
{
    Scalar type;
    string name;
    Direction direction;

    // True if the signal is a field of a struct whose fields have directions.
    bool isBundled;
}

/**
 * Call a delegate for all signals in a field.
 *
 * Params:
 *     field = the field, which can be a hardware value, a struct or a static array
 *     name = name of the field
 *     direction = direction of the field if it is part of a port
 *     visit = the delegate to call
 *     isBundled = true if the field is a part of a struct whose fields have directions
 */
private void eachSignal(T)(ref T field, string name, Direction direction, scope Visitor visit,
    bool isBundled = false)
{
    static if (isHardware!T)
    {
        visit(field.handle, Signal(T.hardwareType, name, direction, isBundled));
    }
    else static if (is(T : E[size], E, size_t size))
    {
        foreach (index, ref element; field)
        {
            eachSignal(element, text(name, "[", index, "]"), direction, visit, isBundled);
        }
    }
    else
    {
        static assert(is(T == struct) && T.tupleof.length != 0,
            T.stringof ~ " is not a hardware type");
        foreach (index, ref element; field.tupleof)
        {
            static if (isBundle!T)
            {
                // A signal is reversed if exactly one of the enclosing ports is an input.
                enum isInput = directionOf!(T.tupleof[index]) == Direction.input;
                const elementDirection = isInput == (direction == Direction.input)
                    ? Direction.output : Direction.input;
            }
            else
            {
                const elementDirection = direction;
            }
            eachSignal(element, name ~ "." ~ __traits(identifier, T.tupleof[index]),
                elementDirection, visit, isBundled || isBundle!T);
        }
    }
}

private alias PortVisitor = void delegate(ref Handle handle, Signal signal, RegisterKind kind,
    SourceLocation location);

/// Call a delegate for all signals in the ports of a component.
private void eachPort(T)(T object, scope PortVisitor visit)
{
    static if (hasPort!T)
    {
        static foreach (index, field; typeof(T.port).tupleof)
        {{
            enum kind = registerKindOf!field;
            static assert(kind == RegisterKind.none || directionOf!field == Direction.output,
                "`@reg` can not be used for the input `" ~ __traits(identifier, field) ~ "`");
            enum location = sourceLocationOf!field;
            eachSignal(object.port.tupleof[index], __traits(identifier, field),
                directionOf!field, (ref handle, signal)
            {
                visit(handle, signal, kind, location);
            });
        }}
    }
}

/// A signal which was connected to a place.
private struct Binding
{
    Handle* handle;
    Place place;
}

/**
 * Connect a handle to a port.
 *
 * Outputs can not be read, as the result would not depend on the order of assignments. The
 * signals of a bundle are an exception, as its functions do not know the direction.
 */
private Binding connectHandle(ref Handle handle, Place port, Signal signal)
{
    handle.place = port;
    handle.isWriteOnly = signal.direction == Direction.output && !signal.isBundled;
    return Binding(&handle, port);
}

/// Build the contents of a component.
private void build(T)(T object, daiku.ir.Component component)
{
    static assert(clockCount!T <= 1, T.stringof ~ " has more than one clock");
    checkFields!T();

    component.location = sourceLocationOf!T;
    static foreach (attribute; __traits(getAttributes, T))
    {
        static if (is(typeof(attribute) == externalName))
        {
            component.externalName = attribute.name is null
                ? __traits(identifier, T) : attribute.name;
        }
    }
    state.objects[component] = object;
    auto previousDomain = currentDomain;
    currentDomain = ClockDomain.init;
    scope (exit)
    {
        currentDomain = previousDomain;
    }

    Binding[] bindings;
    auto registeredPorts = addPorts(component, bindings, (visit) => eachPort(object, visit));
    static if (clockCount!T == 1)
    {
        static foreach (index, field; typeof(T.port).tupleof)
        {
            static if (is(typeof(field) == Clk))
            {
                currentDomain = ClockDomain(object.port.tupleof[index].clock.handle.place,
                    object.port.tupleof[index].reset.handle.place, state.resetStyle);
            }
        }
    }
    foreach (pending; registeredPorts)
    {
        auto register = addRegister(component, *pending.handle, pending.port.type,
            pending.port.name ~ "$reg", pending.kind, pending.port.location);
        pending.port.driver = register;
        bindings ~= Binding(pending.handle, register);
    }

    static foreach (index, field; T.tupleof)
    {{
        enum name = __traits(identifier, field);
        enum location = sourceLocationOf!field;
        enum kind = registerKindOf!field;
        static if (kind != RegisterKind.none)
        {
            eachSignal(object.tupleof[index], name, Direction.output,
                (ref handle, signal)
            {
                bindings ~= Binding(&handle,
                    addRegister(component, handle, signal.type, signal.name, kind, location));
            });
        }
        else static if (name != "port")
        {
            addChildren(object.tupleof[index], name, location, bindings);
        }
    }}

    object.update();
    checkBindings(bindings);
}

/// Verify that a component only contains supported fields.
private void checkFields(T)()
{
    static foreach (field; T.tupleof)
    {{
        enum name = __traits(identifier, field);
        static if (registerKindOf!field != RegisterKind.none)
        {
            static assert(clockCount!T == 1,
                "register `" ~ name ~ "` needs a component which has a clock");
            static assert(isHardwareData!(typeof(field)) && !isBundle!(typeof(field)),
                "register `" ~ name ~ "` needs a hardware type, not "
                ~ typeof(field).stringof);
        }
        else
        {
            static assert(name == "port" ? is(typeof(field) == struct) : isChild!(typeof(field)),
                "field `" ~ name ~ "` of a component has to be a register, marked with `@reg`,"
                ~ " or another component");
        }
    }}
    static if (hasPort!T)
    {
        static foreach (field; typeof(T.port).tupleof)
        {
            static assert(clockCount!T == 1 || registerKindOf!field == RegisterKind.none,
                "register `" ~ __traits(identifier, field)
                ~ "` needs a component which has a clock");
        }
    }
}

private template isChild(T)
{
    static if (is(T : E[size], E, size_t size))
    {
        enum isChild = isChild!E;
    }
    else
    {
        enum isChild = is(T : Component) && !isAbstractClass!T;
    }
}

/// An output port which is driven by a register.
private struct RegisteredPort
{
    Port port;
    Handle* handle;
    RegisterKind kind;
}

/// Add all ports to a component. Returns the ports which have to be driven by a register.
private RegisteredPort[] addPorts(daiku.ir.Component component, ref Binding[] bindings,
    scope void delegate(scope PortVisitor) eachPort)
{
    RegisteredPort[] result;
    eachPort((ref handle, signal, kind, location)
    {
        auto port = signal.direction == Direction.input
            ? component.addInput(signal.name, signal.type)
            : component.addOutput(signal.name, signal.type);
        port.location = location;
        if (signal.direction == Direction.output && kind != RegisterKind.none)
        {
            result ~= RegisteredPort(port, &handle, kind);
            return;
        }
        bindings ~= connectHandle(handle, port, signal);
    });
    return result;
}

/// Create a register and connect it to a handle, which contains the initial value.
private Reg addRegister(daiku.ir.Component component, ref Handle handle, Scalar type,
    string name, RegisterKind kind, SourceLocation location)
{
    const initialValue = handle.initialValue;
    Reg register;
    final switch (kind)
    {
        case RegisterKind.none:
            assert(false);
        case RegisterKind.reset:
            register = component.addRegister(name, type, currentDomain, initialValue);
            break;
        case RegisterKind.initOnly:
            register = component.addInitOnlyRegister(name, type, currentDomain, initialValue);
            break;
        case RegisterKind.noReset:
            register = component.addRegister(name, type, currentDomain);
            break;
    }
    register.location = location;
    handle.place = register;
    return register;
}

/// Add an instance for a field of a component. Static arrays contain multiple instances.
private void addChildren(T)(ref T field, string name, SourceLocation location,
    ref Binding[] bindings)
{
    static if (is(T : E[size], E, size_t size))
    {
        foreach (index, ref element; field)
        {
            addChildren(element, text(name, "[", index, "]"), location, bindings);
        }
    }
    else
    {
        auto instance = elaborateChild!T(name, (component)
        {
            build(new T(), component);
        }, location);

        // This object represents the instance. Its ports are the ports of the instance.
        field = new T();
        size_t index = 0;
        eachPort(field, (ref handle, signal, kind, portLocation)
        {
            auto port = instance.ports[index++];
            port.location = location;
            // The inputs of an instance are outputs of the logic which uses it.
            signal.direction = signal.direction == Direction.input
                ? Direction.output : Direction.input;
            bindings ~= connectHandle(handle, port, signal);
        });
        shareContents(field, cast(T) state.objects[instance.component]);
    }
}

/**
 * Connect the registers and children of an instance to those of the component.
 *
 * They can not be used from outside of the component, but this allows to report the
 * incorrect use of a register.
 */
private void shareContents(T)(T instance, T component)
{
    static foreach (index, field; T.tupleof)
    {
        static if (registerKindOf!field != RegisterKind.none)
        {{
            Place[] places;
            eachSignal(component.tupleof[index], null, Direction.output,
                (ref handle, signal)
            {
                places ~= handle.place;
            });
            eachSignal(instance.tupleof[index], null, Direction.output,
                (ref handle, signal)
            {
                handle.place = places[0];
                places = places[1 .. $];
            });
        }}
        else static if (__traits(identifier, field) != "port")
        {
            instance.tupleof[index] = component.tupleof[index];
        }
    }
}

/**
 * Report all signals which are no longer connected to their place.
 *
 * This happens if a struct or a static array is assigned, as D then replaces the elements
 * without calling their assignment operator.
 */
private void checkBindings(Binding[] bindings)
{
    foreach (binding; bindings)
    {
        if (binding.handle.place !is binding.place)
        {
            reportError(describe(binding.place)
                ~ " is part of a struct or an array which was assigned using `=`."
                ~ " Use `assign` instead",
                binding.place.location);
        }
    }
}

version (unittest)
{
    // Components which only contain the given declarations.
    private final class WithPort(string signals, string fields = "") : Component
    {
        struct Port
        {
            mixin(signals);
        }

        Port port;
        mixin(fields);

        override void update()
        {
        }
    }

    private enum compiles(string signals, string fields = "") =
        __traits(compiles, elaborate!(WithPort!(signals, fields))());

    private struct Stream
    {
        @output UInt!8 data;
        @input Bool ready;
    }

    private struct Incomplete
    {
        @output UInt!8 data;
        Bool ready;
    }

    private struct Data
    {
        UInt!8 value;
        int count;
    }
}

// Components which must not compile.
unittest
{
    static assert(compiles!"@input Bool a;");
    static assert(!compiles!"Bool a;");
    static assert(!compiles!"@input @output Bool a;");
    static assert(!compiles!"@input int a;");
    static assert(!compiles!"@input Data a;");
    static assert(compiles!"@input Stream a;");
    static assert(!compiles!"@input Incomplete a;");

    static assert(compiles!("@input Clk clk;", "@reg UInt!8 r;"));
    static assert(!compiles!("@input Bool a;", "@reg UInt!8 r;"));
    static assert(!compiles!("@input Clk a; @input Clk b;", "@reg UInt!8 r;"));
    static assert(!compiles!"@output Clk clk;");
    static assert(!compiles!("@input Clk clk;", "@reg int r;"));
    static assert(!compiles!("@input Clk clk;", "@reg Stream r;"));
    static assert(!compiles!("@input Clk clk;", "UInt!8 wire;"));
    static assert(!compiles!("@input Clk clk;", "Component child;"));

    static assert(compiles!"@input Clk clk; @output @reg Bool a;");
    static assert(!compiles!"@output @reg Bool a;");
    static assert(!compiles!"@input Clk clk; @input @reg Bool a;");
}
