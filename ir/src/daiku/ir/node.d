/**
 * Nodes of the circuit graph.
 *
 * A `Component` is the definition of a circuit and is comparable to a module in Verilog. An
 * `Instance` represents one use of a component inside of another component.
 *
 * There are two different categories of nodes:
 *
 * $(UL
 *     $(LI Declared nodes are ports, registers, wires, instances and assertions. They are
 *         added to a component explicitly.)
 *     $(LI Computed values are expressions and constants. They are not added to a
 *         component. Instead, a component contains all computed values which are used by
 *         its declared nodes, see `computedValues`.)
 * )
 *
 * Note:
 * Passes should store their results in arrays which are indexed by `Node.id`.
 */
module daiku.ir.node;

import std.bigint : BigInt;
import std.conv : text;

import daiku.ir.design : Design, encode;
import daiku.ir.exception;
import daiku.ir.types;
import daiku.util.diagnostics;

/// Identifies the class of a `Node`.
enum Kind
{
    port, ///
    reg, ///
    wire, ///
    const_, ///
    expr, ///
    instance, ///
    instancePort, ///
    sink, ///
}

/// Base class of all nodes in the graph.
abstract class Node
{
    /// Identifies the class of this node.
    const Kind kind;

    /**
     * Unique number of this node in its design. Numbers are assigned consecutively in
     * creation order.
     */
    uint id;

    /// The component which contains this node, or null for computed values.
    Component owner;

    /**
     * The name of this node in the source code, or null if it has no name. For computed
     * values, the name is only a hint.
     */
    string name;

    /// The position in the source code where this node was created.
    SourceLocation location;

    package this(Kind kind)
    {
        this.kind = kind;
    }
}

/// Base class of all nodes which have a value.
abstract class Value : Node
{
    Scalar type; ///

    package this(Kind kind, Scalar type)
    {
        super(kind);
        require(type.width != 0, "a value needs at least one bit");
        this.type = type;
    }
}

/// Base class of all values which are driven by another value.
abstract class Place : Value
{
    private Value currentDriver;

    package this(Kind kind, Scalar type)
    {
        super(kind, type);
    }

    /// The value which drives this place, or null if there is no driver.
    Value driver()
    {
        return currentDriver;
    }

    ///
    void driver(Value value)
    {
        require(value !is null, text(describe(this), " cannot be driven by null"));
        require(type.accepts(value.type), text("cannot drive ", describe(this), " of type ", type,
            " with ", value.type));
        currentDriver = value;
    }
}

/// Direction of a port as seen from inside of the component.
enum Direction
{
    input, ///
    output, ///
}

/**
 * A port of a component as seen from inside of the component. Only output ports have a
 * driver. An output can also be used as an operand, which yields the value of its driver.
 */
final class Port : Place
{
    enum nodeKind = Kind.port; ///
    const Direction direction; ///

    package this(Scalar type, Direction direction)
    {
        super(nodeKind, type);
        this.direction = direction;
    }
}

/// Specifies how a register is initialized.
enum RegisterForm
{
    /// The register is set to its reset value whenever the reset signal is active.
    reset,
    /// The register has an initial value, which is not restored by a reset.
    initOnly,
    /// The initial value of the register is undefined.
    undefined,
}

/// Specifies how a reset signal affects registers.
enum ResetStyle
{
    none, ///
    sync, ///
    async, ///
}

/**
 * A clock signal and the corresponding reset signal.
 *
 * Note:
 * This package does not verify that values are only used in the clock domain they originate
 * from.
 */
struct ClockDomain
{
    Value clock; ///

    /**
     * The reset signal, which is active high. Must be null if and only if `resetStyle` is
     * `ResetStyle.none`.
     */
    Value reset;
    ResetStyle resetStyle = ResetStyle.none; ///

    private void validate() const
    {
        require(clock !is null && clock.type.isClock, "a clock domain needs a clock");
        require((reset is null) == (resetStyle == ResetStyle.none),
            "a clock domain has a reset exactly when it has a reset style");
        require(reset is null || reset.type.isBit, "a reset must be one bit");
    }
}

/**
 * A register. The driver is the value which is loaded at every clock edge.
 *
 * A register keeps its value if it is driven by itself. This is not a combinational loop, as
 * the driver is only sampled at the clock edge.
 */
final class Reg : Place
{
    enum nodeKind = Kind.reg; ///
    const RegisterForm form; ///
    Value clock; ///

    /// Only valid for `RegisterForm.reset`, otherwise `ResetStyle.none`.
    ResetStyle resetStyle;

    /// The reset signal, which is active high. Null if the register has no reset.
    Value reset;

    /// Only valid for `RegisterForm.reset`.
    Value resetValue;

    /**
     * The bits of the initial value as an unsigned number. Only valid for
     * `RegisterForm.initOnly`.
     */
    BigInt initialValue;

    /**
     * If true, the register is not removed by optimizations, even if its value is never
     * used.
     */
    bool keep;

    package this(Scalar type, RegisterForm form)
    {
        super(nodeKind, type);
        this.form = form;
    }
}

/// A named intermediate value.
final class Wire : Place
{
    enum nodeKind = Kind.wire; ///

    /// If true, the wire and its name are preserved in the generated netlist.
    bool keep;

    package this(Scalar type)
    {
        super(nodeKind, type);
    }
}

///
final class Const : Value
{
    enum nodeKind = Kind.const_; ///

    /// The bits of the constant as an unsigned number.
    const BigInt value;

    /// If true, the value is not specified and `value` is zero.
    const bool isDontCare;

    package this(Scalar type, BigInt value, bool isDontCare)
    {
        super(nodeKind, type);
        this.value = value;
        this.isDontCare = isDontCare;
    }
}

/**
 * Operations which can be performed by an `Expr`. They correspond to the operations of the
 * `comb` dialect in CIRCT.
 */
enum Operation
{
    /// The result wraps on overflow.
    add,
    /// ditto
    sub,
    /// ditto
    mul,
    and, ///
    or, ///
    xor, ///
    /// The operands are the condition, the value if it is true and the value if it is false.
    mux,
    equal, ///
    notEqual, ///
    lessUnsigned, ///
    lessEqualUnsigned, ///
    greaterUnsigned, ///
    greaterEqualUnsigned, ///
    lessSigned, ///
    lessEqualSigned, ///
    greaterSigned, ///
    greaterEqualSigned, ///
    /**
     * The parameter specifies the lowest bit. The number of bits is specified by the type
     * of the result.
     */
    extract,
    /// The first operand provides the most significant bits.
    concat,
    /// The number of copies is determined by the type of the result.
    replicate,
    shiftLeft, ///
    shiftRightLogical, ///
    shiftRightArithmetic, ///
    parity, ///
}

/// The result of an operation on other values.
final class Expr : Value
{
    enum nodeKind = Kind.expr; ///
    const Operation operation; ///
    Value[] operands; ///

    /// The lowest bit for `Operation.extract`, zero for all other operations.
    const uint parameter;

    package this(Scalar type, Operation operation, Value[] operands, uint parameter)
    {
        super(nodeKind, type);
        this.operation = operation;
        this.operands = operands;
        this.parameter = parameter;
    }
}

/// Specifies the purpose of a `Sink`.
enum SinkKind
{
    assertion, ///
}

/// A node which uses values, but does not have a value itself.
final class Sink : Node
{
    enum nodeKind = Kind.sink; ///
    const SinkKind sinkKind; ///

    /// The condition which has to be true at every rising clock edge.
    Value condition;

    /**
     * The condition is only verified while this value is true. If null, it is always
     * verified.
     */
    Value enable;
    Value clock; ///
    string message; ///

    package this(SinkKind sinkKind)
    {
        super(nodeKind);
        this.sinkKind = sinkKind;
    }
}

/**
 * A port of an instance as seen from the component which contains the instance. Only inputs
 * have a driver. An input can also be used as an operand, which yields the value of its
 * driver.
 */
final class InstancePort : Place
{
    enum nodeKind = Kind.instancePort; ///
    Instance instance; ///

    /// The corresponding port of the instantiated component.
    Port port;

    package this(Instance instance, Port port)
    {
        super(nodeKind, port.type);
        this.instance = instance;
        this.port = port;
    }

    /// The direction of the port as seen from inside of the instance.
    Direction direction() const
    {
        return port.direction;
    }
}

/// Represents the use of a component inside of another component.
final class Instance : Node
{
    enum nodeKind = Kind.instance; ///

    /// The component which is instantiated.
    Component component;

    /**
     * Contains one element for each port of the component. The order of the ports is
     * identical.
     */
    InstancePort[] ports;

    package this(Component component)
    {
        super(nodeKind);
        this.component = component;
    }

    /**
     * Returns the input port with the given name.
     *
     * Throws:
     * `IrException` if there is no such port.
     */
    InstancePort input(string name)
    {
        return port(name, Direction.input);
    }

    /**
     * Returns the output port with the given name.
     *
     * Throws:
     * `IrException` if there is no such port.
     */
    InstancePort output(string name)
    {
        return port(name, Direction.output);
    }

    private InstancePort port(string name, Direction direction)
    {
        foreach (port; ports)
        {
            if (port.name == name && port.direction == direction)
            {
                return port;
            }
        }
        throw new IrException(text("component ", component.name, " has no ", direction, " \"", name,
            "\""));
    }
}

/**
 * Definition of a circuit. It consists of ports and of the logic which is connected to
 * them. A component can be instantiated any number of times.
 *
 * Components are created by `Design.addComponent`.
 */
final class Component
{
    /// The name including all parameters, such as `Counter!8`.
    string name;

    /**
     * The `mangleof` property of the corresponding D type, or null if the component was
     * created by a generator.
     */
    string typeMangle;

    /**
     * The name which is used to instantiate this component from Verilog or VHDL. If it is
     * set, the ports use simple names such as `input_valid` instead of mangled names. Null
     * if the component is only used in Daiku designs.
     */
    string externalName;

    /// The position in the source code where this component was defined.
    SourceLocation location;
    Design design; ///

    /// All declared nodes in creation order.
    Node[] nodes;

    /// All instances of this component. Empty for top-level components.
    Instance[] instances;

    package this(string name, string typeMangle, Design design)
    {
        this.name = name;
        this.typeMangle = typeMangle;
        this.design = design;
    }

    ///
    Port addInput(string name, Scalar type)
    {
        return addPort(name, type, Direction.input);
    }

    ///
    Port addOutput(string name, Scalar type)
    {
        return addPort(name, type, Direction.output);
    }

    private Port addPort(string name, Scalar type, Direction direction)
    {
        require(name.length != 0, "a port needs a name");
        require(instances.length == 0, text("component ", this.name,
            " has an instance, so it cannot get the port \"", name, "\""));
        return addNode!Port(name, type, direction);
    }

    /**
     * Add a register which is set to `value` whenever the reset signal of the clock domain
     * is active.
     *
     * Throws:
     * `IrException` if the clock domain has no reset or if `value` can not be represented
     * by `type`.
     */
    Reg addRegister(string name, Scalar type, ClockDomain domain, BigInt value)
    {
        require(domain.resetStyle != ResetStyle.none, text("register \"", name,
            "\" has a reset value, but its clock domain has no reset"));
        auto resetValue = design.constant(type, value);
        auto register = makeRegister(name, type, domain, RegisterForm.reset);
        register.resetStyle = domain.resetStyle;
        register.reset = domain.reset;
        register.resetValue = resetValue;
        return register;
    }

    /// ditto
    Reg addRegister(string name, Scalar type, ClockDomain domain, long value)
    {
        return addRegister(name, type, domain, BigInt(value));
    }

    /// Add a register without a defined initial value.
    Reg addRegister(string name, Scalar type, ClockDomain domain)
    {
        return makeRegister(name, type, domain, RegisterForm.undefined);
    }

    /// Add a register with an initial value. This value is not restored by a reset.
    Reg addInitOnlyRegister(string name, Scalar type, ClockDomain domain, BigInt value)
    {
        auto register = makeRegister(name, type, domain, RegisterForm.initOnly);
        register.initialValue = encode(type, value);
        return register;
    }

    /// ditto
    Reg addInitOnlyRegister(string name, Scalar type, ClockDomain domain, long value)
    {
        return addInitOnlyRegister(name, type, domain, BigInt(value));
    }

    private Reg makeRegister(string name, Scalar type, ClockDomain domain, RegisterForm form)
    {
        require(name.length != 0, "a register needs a name");
        require(!type.isClock, text("register \"", name, "\" cannot hold a clock"));
        domain.validate();
        auto register = addNode!Reg(name, type, form);
        register.clock = domain.clock;
        return register;
    }

    /**
     * Add a wire. The name is only a hint and may be changed or removed in the generated
     * code.
     */
    Wire addWire(string name, Scalar type)
    {
        return addNode!Wire(name, type);
    }

    /// Add a wire which is driven by `value` and preserved in the generated netlist.
    Wire addKeptWire(string name, Value value)
    {
        require(name.length != 0, "a kept wire needs a name");
        auto wire = addWire(name, value.type);
        wire.keep = true;
        wire.driver = value;
        return wire;
    }

    /**
     * Add an assertion.
     *
     * Params:
     *     domain = the clock domain in which the assertion is evaluated
     *     condition = value which has to be true at every rising clock edge, except while
     *         the reset is active
     *     message = description which is reported if the assertion fails
     */
    Sink addAssertion(ClockDomain domain, Value condition, string message)
    {
        domain.validate();
        require(condition.type.isBit, "an assertion checks one bit");
        auto sink = addNode!Sink(null, SinkKind.assertion);
        sink.condition = condition;
        sink.enable = domain.reset is null ? null : design.inverted(domain.reset);
        sink.clock = domain.clock;
        sink.message = message;
        return sink;
    }

    /**
     * Add an instance of another component.
     *
     * Note:
     * Once a component has been instantiated, it is no longer possible to add ports to it.
     */
    Instance addInstance(string name, Component component)
    {
        require(name.length != 0, "an instance needs a name");
        require(component.design is design, text("component ", component.name,
            " belongs to another design"));
        auto instance = addNode!Instance(name, component);
        foreach (port; component.nodesOf!Port)
        {
            auto instancePort = design.make!InstancePort(port.name, instance, port);
            instancePort.owner = this;
            instance.ports ~= instancePort;
        }
        component.instances ~= instance;
        return instance;
    }

    /// Create a node and add it to the declared nodes of this component.
    private T addNode(T, Arguments...)(string name, Arguments arguments)
    {
        auto node = design.make!T(name, arguments);
        node.owner = this;
        nodes ~= node;
        return node;
    }

    /// Returns all declared nodes of type `T` in creation order.
    T[] nodesOf(T)()
    {
        T[] result;
        foreach (node; nodes)
        {
            if (node.kind == T.nodeKind)
            {
                result ~= cast(T) cast(void*) node;
            }
        }
        return result;
    }

    /// Returns all ports with the given direction in creation order.
    Port[] ports(Direction direction)
    {
        Port[] result;
        foreach (port; nodesOf!Port)
        {
            if (port.direction == direction)
            {
                result ~= port;
            }
        }
        return result;
    }

    /**
     * Returns the port with the given name.
     *
     * Throws:
     * `IrException` if there is no such port.
     */
    Port port(string name)
    {
        foreach (port; nodesOf!Port)
        {
            if (port.name == name)
            {
                return port;
            }
        }
        throw new IrException("component " ~ this.name ~ " has no port \"" ~ name ~ "\"");
    }
}

/// Returns a description of a node for use in error messages.
string describe(const Node node)
{
    const owner = node.owner is null ? "" : " of " ~ node.owner.name;
    final switch (node.kind)
    {
        case Kind.port:
            return text((cast(const Port) node).direction, " \"", node.name, "\"", owner);
        case Kind.reg:
            return text("register \"", node.name, "\"", owner);
        case Kind.wire:
            return text("wire \"", node.name, "\"", owner);
        case Kind.instance:
            return text("child \"", node.name, "\"", owner);
        case Kind.instancePort:
            const port = cast(const InstancePort) node;
            return text(port.direction, " \"", port.name, "\" of ", describe(port.instance));
        case Kind.const_:
            return "a constant";
        case Kind.expr:
            return node.name.length != 0
                ? text("\"", node.name, "\"")
                : text("an expression (", (cast(const Expr) node).operation, ")");
        case Kind.sink:
            return text("assertion \"", (cast(const Sink) node).message, "\"", owner);
    }
}
