/**
 * Functions to iterate over the nodes of a circuit graph.
 *
 * The declared nodes of a component are listed in `Component.nodes`. All other values which
 * are used by the component are returned by `computedValues`. The function `accept` can be
 * used to handle each class of nodes differently.
 */
module daiku.ir.traversal;

import std.meta : AliasSeq;

import daiku.ir.node;

/// All classes which can be passed to a visitor, see `accept`.
alias NodeTypes = AliasSeq!(Port, Reg, Wire, Const, Expr, Instance, InstancePort, Sink);

/**
 * Call the `visit` overload of `visitor` which matches the class of `node`.
 *
 * The visitor has to provide an overload for every type in `NodeTypes`. If an overload is
 * missing, a compile time error is generated.
 *
 * Params:
 *     node = the node to visit
 *     visitor = object which provides the `visit` overloads
 *     arguments = additional arguments for `visit`
 *
 * Returns:
 * The result of `visit`.
 */
auto accept(Visitor, Arguments...)(Node node, ref Visitor visitor, Arguments arguments)
{
    final switch (node.kind)
    {
        static foreach (T; NodeTypes)
        {
            case T.nodeKind:
                return visitor.visit(cast(T) cast(void*) node, arguments);
        }
    }
}

/**
 * Returns all expressions and constants which are directly or indirectly used by the
 * declared nodes of a component. The values are sorted in creation order.
 */
Value[] computedValues(Component component)
{
    import std.algorithm : sort;

    auto design = component.design;
    design.startWalk();
    Value[] result;
    Node[] pending = component.nodes.dup();
    while (pending.length != 0)
    {
        auto node = pending[$ - 1];
        pending = pending[0 .. $ - 1];
        pending.assumeSafeAppend();
        eachOperand(node, (Value operand)
        {
            // Values of other designs are invalid and are reported by `check`.
            if (operand.isComputed && design.contains(operand) && design.firstVisit(operand))
            {
                result ~= operand;
                pending ~= operand;
            }
        });
    }
    sort!((first, second) => first.id < second.id)(result);
    return result;
}

/// Returns true if a value is an expression or a constant.
package bool isComputed(const Value value)
{
    return value.kind == Kind.expr || value.kind == Kind.const_;
}

/**
 * Call a delegate for each value which is directly used by `node`.
 *
 * The operands of an instance are the values which drive its inputs.
 */
void eachOperand(Node node, scope void delegate(Value) visit)
{
    void visitOptional(Value value)
    {
        if (value !is null)
        {
            visit(value);
        }
    }

    static struct Visitor
    {
        void delegate(Value) visitOptional;

        void visit(Port port)
        {
            if (port.direction == Direction.output)
            {
                visitOptional(port.driver);
            }
        }

        void visit(Reg register)
        {
            visitOptional(register.driver);
            visitOptional(register.clock);
            visitOptional(register.reset);
            visitOptional(register.resetValue);
        }

        void visit(Wire wire)
        {
            visitOptional(wire.driver);
        }

        void visit(Const)
        {
        }

        void visit(Expr expression)
        {
            foreach (operand; expression.operands)
            {
                visitOptional(operand);
            }
        }

        void visit(Instance instance)
        {
            foreach (port; instance.ports)
            {
                if (port.direction == Direction.input)
                {
                    visitOptional(port.driver);
                }
            }
        }

        void visit(InstancePort)
        {
        }

        void visit(Sink sink)
        {
            visitOptional(sink.condition);
            visitOptional(sink.enable);
            visitOptional(sink.clock);
        }
    }

    auto visitor = Visitor(&visitOptional);
    node.accept(visitor);
}

// Expressions are only part of a component while they are used.
unittest
{
    import daiku.ir.design : Design;
    import daiku.ir.operations : and, not, or;
    import daiku.ir.types : Scalar;

    auto design = new Design();
    auto gate = design.addComponent("Gate");
    auto a = gate.addInput("a", Scalar.boolean);
    auto b = gate.addInput("b", Scalar.boolean);
    auto y = gate.addOutput("y", Scalar.boolean);

    auto both = and(a, b);
    y.driver = both;
    assert(gate.computedValues == [both]);

    // The second operand of the exclusive or, which inverts the value, is a constant.
    auto inverted = not(a);
    auto either = or(y.driver, inverted);
    y.driver = either;
    assert(gate.computedValues == [both, (cast(Expr) inverted).operands[1], inverted, either]);

    y.driver = a;
    assert(gate.computedValues.length == 0);
}
