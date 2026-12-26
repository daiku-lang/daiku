/// Provides `Design`, which owns all nodes of a circuit graph.
module daiku.ir.design;

import std.algorithm : filter, map, sum;
import std.array : array;
import std.bigint : BigInt;
import std.conv : text;

import daiku.ir.exception;
import daiku.ir.node;
import daiku.ir.types;

/**
 * A complete design, consisting of any number of components.
 *
 * The design creates all nodes of the graph. Nodes remain valid as long as the design
 * exists.
 *
 * For every thread, there is one active design. The functions in `daiku.ir.operations`
 * always create new values in this design. A design is activated automatically when it is
 * created. If multiple designs are used at the same time, `activate` has to be called to
 * switch between them.
 */
final class Design
{
    private Node[] nodesById;

    // Sorted in creation order.
    private Component[] allComponents;

    // Only used for lookup, as the iteration order is not deterministic.
    private Component[string] componentsByKey;

    // Indexed by node id, see `firstVisit`.
    private uint[] marks;
    private uint currentMark;

    /// Construct an empty design and activate it.
    this()
    {
        activate();
    }

    /// Make this the active design of the current thread.
    void activate()
    {
        active = this;
    }

    /// The number of nodes in this design. All node ids are smaller than this number.
    uint idCount() const
    {
        return cast(uint) nodesById.length;
    }

    /// Returns true if `node` is part of this design.
    bool contains(const Node node) const
    {
        return node.id < nodesById.length && nodesById[node.id] is node;
    }

    /**
     * Add a component to the design.
     *
     * If the component corresponds to a D type, it is identified by `typeMangle`.
     * Otherwise, it is identified by its name. Generators should therefore use names which
     * include the name of their module, such as `mylib.gates.AndGate`.
     *
     * Params:
     *     name = name of the component including all parameters, such as `Counter!8`. If
     *         `typeMangle` is null, this has to be a valid identifier or a list of
     *         identifiers separated by dots.
     *     typeMangle = the `mangleof` property of the corresponding D type, or null if
     *         there is none
     *
     * Throws:
     * `IrException` if the component already exists.
     *
     * See_Also: `findComponent`
     */
    Component addComponent(string name, string typeMangle = null)
    {
        require(name.length != 0, "a component needs a name");
        require(findComponent(name, typeMangle) is null,
            text("there already is a component ", name));
        auto component = new Component(name, typeMangle, this);
        allComponents ~= component;
        componentsByKey[componentKey(name, typeMangle)] = component;
        return component;
    }

    /**
     * Returns the component which was added using the same arguments, or null if there is
     * none.
     */
    Component findComponent(string name, string typeMangle = null)
    {
        auto found = componentKey(name, typeMangle) in componentsByKey;
        return found is null ? null : *found;
    }

    /**
     * The name alone is not sufficient, as components in different D modules can have the
     * same name.
     */
    private static string componentKey(string name, string typeMangle)
    {
        return typeMangle.length != 0 ? "type " ~ typeMangle : name;
    }

    /**
     * Returns all components which are not instantiated by other components, in creation
     * order.
     */
    Component[] tops()
    {
        return allComponents.filter!(component => component.instances.length == 0).array;
    }

    /**
     * Returns all components. The array is sorted so that every component is preceded by
     * the components which it instantiates.
     *
     * The order is deterministic. It only depends on the top-level components and on the
     * order of the instances in each component.
     */
    Component[] components()
    {
        Component[] result;

        // Only used for lookup.
        bool[const Component] seen;

        void visit(Component component)
        {
            if (component in seen)
            {
                return;
            }
            seen[component] = true;
            foreach (instance; component.nodesOf!Instance)
            {
                visit(instance.component);
            }
            result ~= component;
        }

        foreach (top; tops)
        {
            visit(top);
        }
        return result;
    }

    /// Create a constant. Negative values are encoded in two's complement.
    Const constant(Scalar type, BigInt value)
    {
        require(!type.isClock, "a clock cannot be a constant");
        return make!Const(null, type, encode(type, value), false);
    }

    /// ditto
    Const constant(Scalar type, long value)
    {
        return constant(type, BigInt(value));
    }

    /**
     * Create a value which is not specified. The actual value is unknown, but every use of
     * the returned object observes the same value.
     */
    Const dontCare(Scalar type)
    {
        require(!type.isClock, "a clock cannot be a constant");
        return make!Const(null, type, BigInt(0), true);
    }

    /**
     * Create an expression. Usually, the functions in `daiku.ir.operations` should be
     * preferred.
     *
     * The number of operands and all widths are verified. The kinds of the operand types
     * are ignored, except that clocks are never valid operands.
     *
     * Params:
     *     operation = the operation to perform
     *     type = type of the result. The width has to match the width which is produced by
     *         the operation.
     *     operands = operands of the operation
     *     parameter = the lowest bit for `Operation.extract`, zero for all other operations
     *
     * Throws:
     * `IrException` if the arguments are not valid.
     */
    Expr expression(Operation operation, Scalar type, Value[] operands, uint parameter = 0)
    {
        foreach (operand; operands)
        {
            require(operand !is null, text(operation, " has an operand that is null"));
            require(!operand.type.isClock, text(operation, " cannot use a clock"));
            require(contains(operand), text(operation, " cannot use ", describe(operand),
                " of another design. Is the right design active?"));
        }
        require(!type.isClock, text(operation, " cannot make a clock"));
        require(parameter == 0 || operation == Operation.extract,
            text(operation, " has no parameter"));

        void requireOperands(size_t count)
        {
            require(operands.length == count,
                text(operation, " needs ", count, " operands, not ", operands.length));
        }

        void requireSame(Value first, Value second)
        {
            require(first.type.width == second.type.width, text(operation,
                " needs operands of the same width, not ", first.type, " and ", second.type));
        }

        void requireResult(ulong width)
        {
            require(type.width == width,
                text(operation, " gives ", width, " bits here, not ", type.width));
        }

        final switch (operation)
        {
            case Operation.add:
            case Operation.sub:
            case Operation.mul:
            case Operation.and:
            case Operation.or:
            case Operation.xor:
            case Operation.shiftLeft:
            case Operation.shiftRightLogical:
            case Operation.shiftRightArithmetic:
                requireOperands(2);
                requireSame(operands[0], operands[1]);
                requireResult(operands[0].type.width);
                break;
            case Operation.mux:
                requireOperands(3);
                require(operands[0].type.width == 1, "the condition of a mux must be one bit");
                requireSame(operands[1], operands[2]);
                requireResult(operands[1].type.width);
                break;
            case Operation.equal:
            case Operation.notEqual:
            case Operation.lessUnsigned:
            case Operation.lessEqualUnsigned:
            case Operation.greaterUnsigned:
            case Operation.greaterEqualUnsigned:
            case Operation.lessSigned:
            case Operation.lessEqualSigned:
            case Operation.greaterSigned:
            case Operation.greaterEqualSigned:
                requireOperands(2);
                requireSame(operands[0], operands[1]);
                requireResult(1);
                break;
            case Operation.extract:
                requireOperands(1);
                require(ulong(parameter) + type.width <= operands[0].type.width,
                    text("cannot extract ", type.width, " bits from bit ", parameter, " of ",
                        operands[0].type));
                break;
            case Operation.concat:
                requireResult(operands.map!(operand => ulong(operand.type.width)).sum);
                break;
            case Operation.replicate:
                requireOperands(1);
                const width = operands[0].type.width;
                require(type.width % width == 0,
                    text("cannot repeat ", operands[0].type, " to get ", type.width, " bits"));
                break;
            case Operation.parity:
                requireOperands(1);
                requireResult(1);
                break;
        }
        return make!Expr(null, type, operation, operands, parameter);
    }

    /// Create an expression which inverts all bits of `value`.
    package Value inverted(Value value)
    {
        const ones = (BigInt(1) << value.type.width) - 1;
        return expression(Operation.xor, value.type, [value, constant(value.type, ones)]);
    }

    /// Start a new iteration over the graph, see `firstVisit`. Iterations can not be nested.
    package void startWalk()
    {
        marks.length = idCount;
        currentMark++;
    }

    /// Returns true if this is the first call for `node` since the last call of `startWalk`.
    package bool firstVisit(const Node node)
    {
        if (marks[node.id] == currentMark)
        {
            return false;
        }
        marks[node.id] = currentMark;
        return true;
    }

    /// Create a node and assign an id. The node is not added to a component.
    package T make(T, Arguments...)(string name, Arguments arguments)
    {
        auto node = new T(arguments);
        node.id = idCount;
        node.name = name;
        nodesById ~= node;
        return node;
    }
}

// Variables at module scope are thread-local in D.
private Design active;

/**
 * Returns the active design of the current thread.
 *
 * Throws:
 * `IrException` if there is no active design.
 */
Design activeDesign()
{
    require(active !is null, "there is no active design. Make one, or call its `activate`");
    return active;
}

/**
 * Returns the bits of `value` as an unsigned number.
 *
 * Throws:
 * `IrException` if the value can not be represented by `type`, regardless of whether it is
 * interpreted as signed or unsigned.
 */
package BigInt encode(Scalar type, BigInt value)
{
    const size = BigInt(1) << type.width;
    require(value < size && value * 2 >= -size,
        text("constant ", value.toDecimalString, " does not fit in ", type));
    return value < 0 ? value + size : value;
}

private string toDecimalString(BigInt value)
{
    import std.bigint : toDecimalString;

    return toDecimalString(value);
}

// Incorrect use of the API is detected.
unittest
{
    import std.exception : collectException;

    import daiku.ir.operations : add, concat, constant, extract;

    enum word = Scalar.unsigned(8);
    auto design = new Design();
    auto component = design.addComponent("Bad");
    auto one = constant(word, 1);
    auto clock = component.addInput("clk", Scalar.clock);

    void assertRefused(string message, lazy Object make)
    {
        auto exception = collectException!IrException(make);
        assert(exception !is null, "accepted, but expected: " ~ message);
        assert(exception.msg == message, exception.msg);
    }

    assertRefused("add needs operands of the same width, not UInt!8 and Bits!4",
        add(one, constant(Scalar.bits(4), 1)));
    assertRefused("constant 256 does not fit in UInt!8", add(one, 256));
    assertRefused("constant -129 does not fit in UInt!8", constant(word, -129));
    assertRefused("a value needs at least one bit", component.addInput("a", Scalar.bits(0)));
    assertRefused("a value needs at least one bit", extract(one, 3, 0));
    assertRefused("a value needs at least one bit", concat());
    assertRefused("cannot extract 4 bits from bit 5 of UInt!8", extract(one, 5, 4));
    assertRefused("add cannot use a clock", add(clock, clock));
    assertRefused(`register "r" has a reset value, but its clock domain has no reset`,
        component.addRegister("r", word, ClockDomain(clock), 0));

    auto y = component.addOutput("y", word);
    auto exception = collectException!IrException(
        y.driver = constant(Scalar.boolean, 1));
    assert(exception !is null);
    assert(exception.msg == `cannot drive output "y" of Bad of type UInt!8 with Bool`);
}

// Operations create values in the active design and reject values of other designs.
unittest
{
    import std.exception : collectException;
    import std.string : startsWith;

    import daiku.ir.operations : add, constant;

    auto first = new Design();
    auto a = first.addComponent("First").addInput("a", Scalar.unsigned(8));
    auto second = new Design();
    assert(activeDesign is second);

    auto exception = collectException!IrException(add(a, 1));
    assert(exception !is null);
    assert(exception.msg.startsWith(`add cannot use input "a" of First of another design`),
        exception.msg);

    first.activate();
    assert(first.contains(add(a, 1)));
    assert(!second.contains(constant(a.type, 1)));
}

// The active design is thread-local.
unittest
{
    import core.thread : Thread;
    import std.exception : collectException;

    auto design = new Design();
    IrException exception;
    auto thread = new Thread({
        exception = collectException!IrException(activeDesign);
    });
    thread.start();
    thread.join();
    assert(exception !is null);
    assert(activeDesign is design);
}

// Components are unique, and ports can not be added after a component was instantiated.
unittest
{
    import std.exception : collectExceptionMsg;

    auto design = new Design();
    auto top = design.addComponent("Top");
    auto child = design.addComponent("Child", "C1a5Child");
    auto other = design.addComponent("Child", "C1b5Child");
    assert(design.findComponent("Child", "C1a5Child") is child);
    assert(design.findComponent("Child") is null);
    assert(collectExceptionMsg(design.addComponent("Child", "C1a5Child"))
        == "there already is a component Child");

    child.addInput("a", Scalar.boolean);
    auto instance = top.addInstance("child", child);
    assert(design.tops == [top, other]);
    assert(design.components == [child, top, other]);
    assert(collectExceptionMsg(child.addInput("b", Scalar.boolean))
        == `component Child has an instance, so it cannot get the port "b"`);
    assert(collectExceptionMsg(instance.output("a")) == `component Child has no output "a"`);
}
