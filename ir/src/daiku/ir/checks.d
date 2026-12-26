/// Checks which detect errors in a complete design.
module daiku.ir.checks;

import std.algorithm : countUntil, each, map, startsWith;
import std.array : join;
import std.conv : text;

import daiku.ir.design : Design;
import daiku.ir.node;
import daiku.ir.traversal;
import daiku.util.diagnostics;

/**
 * Check a design and throw an exception if it contains errors.
 *
 * Throws:
 * `DesignException` if any errors were found, see `check`.
 */
void enforceValid(Design design)
{
    auto diagnostics = check(design);
    if (diagnostics.length != 0)
    {
        throw new DesignException(diagnostics);
    }
}

/**
 * Check a design for errors.
 *
 * Returns:
 * All errors which were found. The array is empty if the design is valid.
 */
Diagnostic[] check(Design design)
{
    Diagnostic[] result;
    foreach (component; design.components)
    {
        result ~= checkDrivers(component);
        result ~= checkNames(component);
        result ~= checkOperands(component);
    }
    result ~= checkLoops(design);
    return result;
}

/**
 * Check that all outputs, registers, wires and inputs of instances are driven, and that no
 * other values are.
 */
private Diagnostic[] checkDrivers(Component component)
{
    Diagnostic[] result;

    void checkPlace(Place place)
    {
        if (place.driver is null)
        {
            result ~= Diagnostic(describe(place) ~ " is never driven", place.location);
        }
    }

    foreach (port; component.ports(Direction.output))
    {
        checkPlace(port);
    }
    foreach (register; component.nodesOf!Reg)
    {
        checkPlace(register);
    }
    foreach (wire; component.nodesOf!Wire)
    {
        checkPlace(wire);
    }
    foreach (child; component.nodesOf!Instance)
    {
        foreach (port; child.ports)
        {
            if (port.direction == Direction.input)
            {
                checkPlace(port);
            }
            else if (port.driver !is null)
            {
                result ~= Diagnostic(describe(port) ~ " is driven from outside", port.location);
            }
        }
    }
    foreach (port; component.ports(Direction.input))
    {
        if (port.driver !is null)
        {
            result ~= Diagnostic(describe(port) ~ " is driven from inside", port.location);
        }
    }
    return result;
}

/**
 * Check that the names of ports, registers, instances and kept wires are unique in a
 * component.
 */
private Diagnostic[] checkNames(Component component)
{
    Diagnostic[] result;

    // Only used for lookup, as the iteration order is not deterministic.
    Node[string] seen;
    foreach (node; component.nodes)
    {
        if (node.kind == Kind.sink || (node.kind == Kind.wire && !(cast(Wire) node).keep))
        {
            continue;
        }
        if (auto first = node.name in seen)
        {
            result ~= Diagnostic(text(describe(node),
                " has the same name as ", describe(*first)), node.location);
        }
        else
        {
            seen[node.name] = node;
        }
    }
    return result;
}

/**
 * Check that a component does not use values of other components or designs. Every value is
 * reported only once.
 */
private Diagnostic[] checkOperands(Component component)
{
    Diagnostic[] result;

    // Only used for lookup.
    bool[const Node] reported;
    foreach (node; component.nodes ~ cast(Node[]) component.computedValues)
    {
        eachOperand(node, (Value operand)
        {
            const isForeign = !component.design.contains(operand);
            if (operand in reported
                || (!isForeign && (operand.isComputed || operand.owner is component)))
            {
                return;
            }
            reported[operand] = true;
            result ~= Diagnostic(isForeign
                ? text("component ", component.name, " uses ", describe(operand),
                    " of another design")
                : text("component ", component.name, " cannot use ", describe(operand)),
                node.location);
        });
    }
    return result;
}

/**
 * Detect combinational loops, which are cycles that do not contain a register.
 *
 * Components are checked individually, starting with those that do not contain any
 * instances. For each output of a component, the inputs which it depends on are recorded.
 * This information is then used to check the components which instantiate it.
 *
 * Note:
 * Values are always considered as a whole. A cycle is therefore reported even if it only
 * involves different bits of the same value.
 *
 * The search uses an explicit stack instead of recursion, as long chains of multiplexers
 * could otherwise cause a stack overflow.
 */
private Diagnostic[] checkLoops(Design design)
{
    enum State : ubyte
    {
        unseen,
        active,
        finished,
    }

    static struct Step
    {
        Value value;
        Value[] sources;
    }

    Diagnostic[] result;
    auto states = new State[design.idCount];

    // Index of a port in its component. The array is indexed by node id.
    auto portIndex = new uint[design.idCount];

    // Indices of the inputs which an output depends on. The array is indexed by the node id
    // of the output.
    auto dependencies = new uint[][design.idCount];

    Value[] sourcesOf(Value value)
    {
        switch (value.kind)
        {
            case Kind.expr:
                return (cast(Expr) value).operands;
            case Kind.port:
            case Kind.wire:
                auto driver = (cast(Place) value).driver;
                return driver is null ? null : [driver];
            case Kind.instancePort:
                auto port = cast(InstancePort) value;
                if (port.direction == Direction.input)
                {
                    return port.driver is null ? null : [port.driver];
                }
                Value[] inputs;
                foreach (index; dependencies[port.port.id])
                {
                    inputs ~= port.instance.ports[index];
                }
                return inputs;
            default:
                return null;
        }
    }

    /// Returns the indices of all inputs which `output` combinationally depends on.
    uint[] inputsOf(Port output)
    {
        uint[] inputs;
        Value[] pending = [output];
        design.startWalk();
        while (pending.length != 0)
        {
            auto value = pending[$ - 1];
            pending = pending[0 .. $ - 1];
            pending.assumeSafeAppend();
            foreach (source; sourcesOf(value))
            {
                if (!design.contains(source) || !design.firstVisit(source))
                {
                    continue;
                }
                auto port = cast(Port) source;
                if (port !is null && port.direction == Direction.input)
                {
                    inputs ~= portIndex[source.id];
                }
                else
                {
                    pending ~= source;
                }
            }
        }
        return inputs;
    }

    void search(Value start)
    {
        Step[] stack;

        void enter(Value value)
        {
            states[value.id] = State.active;
            stack ~= Step(value, sourcesOf(value));
            stack.assumeSafeAppend();
        }

        enter(start);
        while (stack.length != 0)
        {
            auto step = &stack[$ - 1];
            if (step.sources.length == 0)
            {
                states[step.value.id] = State.finished;
                stack = stack[0 .. $ - 1];
                stack.assumeSafeAppend();
                continue;
            }
            auto next = step.sources[0];
            step.sources = step.sources[1 .. $];
            if (!design.contains(next))
            {
                // This error is reported by `checkOperands`.
                continue;
            }
            final switch (states[next.id])
            {
                case State.unseen:
                    enter(next);
                    break;
                case State.active:
                    const first = stack.countUntil!(entry => entry.value is next);
                    const names = stack[first .. $].map!(entry => describe(entry.value)).join(", ");
                    result ~= Diagnostic("combinational loop through " ~ names, next.location);
                    break;
                case State.finished:
                    break;
            }
        }
    }

    // Every cycle contains at least one place, as the operands of an expression have to
    // exist before the expression is created.
    foreach (component; design.components)
    {
        void searchFrom(Place place)
        {
            if (states[place.id] == State.unseen)
            {
                search(place);
            }
        }

        foreach (node; component.nodes)
        {
            if (auto place = cast(Place) node)
            {
                searchFrom(place);
            }
            else if (auto instance = cast(Instance) node)
            {
                instance.ports.each!searchFrom();
            }
        }
        if (component.instances.length != 0)
        {
            foreach (index, port; component.nodesOf!Port)
            {
                portIndex[port.id] = cast(uint) index;
            }
            foreach (output; component.ports(Direction.output))
            {
                dependencies[output.id] = inputsOf(output);
            }
        }
    }
    return result;
}

// Dependencies are tracked for each output, including across multiple levels of hierarchy.
unittest
{
    import daiku.ir.operations : not;
    import daiku.ir.types : Scalar;

    auto design = new Design();
    auto inner = design.addComponent("Inner");
    auto a = inner.addInput("a", Scalar.boolean);
    auto b = inner.addInput("b", Scalar.boolean);
    inner.addOutput("x", Scalar.boolean).driver = not(a);
    inner.addOutput("y", Scalar.boolean).driver = b;

    auto outer = design.addComponent("Outer");
    auto innerInstance = outer.addInstance("inner", inner);
    innerInstance.input("a").driver = outer.addInput("a", Scalar.boolean);
    innerInstance.input("b").driver = innerInstance.output("x");
    outer.addOutput("y", Scalar.boolean).driver = innerInstance.output("y");
    assert(check(design).length == 0);

    auto top = design.addComponent("Top");
    auto outerInstance = top.addInstance("outer", outer);
    outerInstance.input("a").driver = outerInstance.output("y");
    auto diagnostics = check(design);
    assert(diagnostics.length == 1);
    assert(diagnostics[0].message.startsWith("combinational loop"));
}

// An output can be used by the logic of its component. This can lead to a loop.
unittest
{
    import daiku.ir.operations : not;
    import daiku.ir.types : Scalar;

    auto design = new Design();
    auto component = design.addComponent("Component");
    auto x = component.addOutput("x", Scalar.boolean);
    auto y = component.addOutput("y", Scalar.boolean);
    x.driver = component.addInput("a", Scalar.boolean);
    y.driver = not(x);
    assert(check(design).length == 0);

    x.driver = not(y);
    assert(check(design).length == 1);
}
