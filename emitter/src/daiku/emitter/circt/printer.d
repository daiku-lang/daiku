/**
 * Converts a design to MLIR text.
 *
 * Values which have a reliable name use this name in the generated text. All other values
 * are numbered. If such a value has a name in the source code, the name is passed to CIRCT
 * as a hint.
 *
 * If a hint is identical to the name of a register, CIRCT may rename the register. To
 * prevent this, all hints start with an underscore, which is never used for reliable names.
 */
module daiku.emitter.circt.printer;

import std.algorithm : map, merge;
import std.array : Appender, array, join;
import std.bigint : BigInt, toDecimalString;
import std.conv : text;
import std.format : formattedWrite;
import std.range : empty;
import std.typecons : Flag, No, Yes;

import daiku.emitter.circt.names;
import daiku.ir;
import daiku.mangle : mangle;

/**
 * Convert a design to MLIR text.
 *
 * The design has to be valid, see `enforceValid`. The result only depends on the design, so
 * the same design always produces identical text.
 *
 * If `firtool` is used to generate SystemVerilog code, it adds the source locations of all
 * nodes as comments. They can be removed using `--lowering-options=locationInfoStyle=none`.
 *
 * Params:
 *     design = the design to convert
 *     locations = if `No.locations`, the text does not contain source locations. It does
 *         then not change if lines are added to the source code.
 *
 * Returns:
 * The MLIR text for all components.
 *
 * Throws:
 * `DesignException` if an external name is not valid.
 */
string printMlir(Design design, Flag!"locations" locations = Yes.locations)
{
    auto diagnostics = checkExternalNames(design);
    if (diagnostics.length != 0)
    {
        throw new DesignException(diagnostics);
    }

    Appender!string output;
    auto numbers = new uint[design.idCount];
    foreach (index, component; design.components)
    {
        if (index != 0)
        {
            output ~= "\n";
        }
        auto printer = ComponentPrinter(&output, numbers, component, locations);
        printer.print();
    }
    return output[];
}

private string typeText(Scalar type)
{
    return type.isClock ? "!seq.clock" : text("i", type.width);
}

/// Returns a constant and its type. MLIR expects signed numbers.
private string constantText(uint width, const BigInt value)
{
    if (width == 1)
    {
        return value == 0 ? "false" : "true";
    }
    const isNegative = value >= BigInt(1) << (width - 1);
    const BigInt number = isNegative ? value - (BigInt(1) << width) : value;
    return text(toDecimalString(number), " : i", width);
}

/// Returns a string literal in MLIR syntax.
private string quoted(string content)
{
    Appender!string result;
    result ~= '"';
    foreach (char character; content)
    {
        if (character < ' ' || character > '~' || character == '"' || character == '\\')
        {
            result.formattedWrite!"\\%02X"(character);
        }
        else
        {
            result ~= character;
        }
    }
    result ~= '"';
    return result[];
}

/// Visitor which prints all nodes of a component.
private struct ComponentPrinter
{
    private Appender!(string)* output;

    // Numbers of all nodes without a reliable name. Indexed by node id.
    private uint[] numbers;
    private Component component;
    private bool hasLocations;

    // The location of the node which is currently being printed.
    private SourceLocation location;

    // Name hints for nodes without a reliable name. Only used for lookup.
    private string[const Node] hints;

    void print()
    {
        string[] header;
        foreach (port; component.nodesOf!Port)
        {
            const prefix = port.direction == Direction.input ? "in %" : "out ";
            header ~= text(prefix, nameOf(port), " : ", typeText(port.type),
                locationText(port.location));
        }
        output.formattedWrite!"hw.module @%s(%s) {\n"(
            moduleNameOf(component), header.join(", "));

        auto nodes = merge!((first, second) => first.id < second.id)(component.nodes,
            cast(Node[]) component.computedValues).array;
        uint count = 0;
        foreach (node; nodes)
        {
            if (nameOf(node) is null)
            {
                numbers[node.id] = count++;
            }
        }
        chooseHints(nodes);
        foreach (node; nodes)
        {
            location = node.location;
            node.accept(this);
        }

        location = SourceLocation.init;
        auto drivers = component.ports(Direction.output).map!(port => port.driver).array;
        if (drivers.empty)
        {
            line("hw.output");
        }
        else
        {
            line("hw.output ", references(drivers), " : ", types(drivers));
        }
        output.formattedWrite!"}%s\n"(locationText(component.location));
    }

    /**
     * Returns a location in MLIR syntax. If it is not specified, CIRCT would use the position
     * in the MLIR text.
     */
    private string locationText(SourceLocation location)
    {
        if (!hasLocations)
        {
            return "";
        }
        return location.isKnown
            ? text(" loc(", quoted(location.file), ":", location.line, ":0)") : " loc(unknown)";
    }

    /**
     * Determine the name hints for all nodes.
     *
     * If a local variable is assigned multiple times, there are multiple values with the
     * same name. The original name is then used for the last value, and a number is
     * appended for all others.
     */
    private void chooseHints(Node[] nodes)
    {
        static bool isHint(const Node node)
        {
            return node.name.length != 0
                && (node.kind == Kind.expr || (node.kind == Kind.wire && nameOf(node) is null));
        }

        // Only used for lookup.
        uint[string] totals;
        foreach (node; nodes)
        {
            if (isHint(node))
            {
                totals.require(node.name, 0)++;
            }
        }

        // Only used for lookup.
        uint[string] versions;
        foreach (node; nodes)
        {
            if (isHint(node))
            {
                const number = ++versions.require(node.name, 0);
                const suffix = number == totals[node.name] ? "" : text("_", number);
                hints[node] = text("_", mangle(node.name), suffix);
            }
        }
    }

    private void line(Parts...)(Parts parts)
    {
        output.formattedWrite!"  %s%s\n"(text(parts), locationText(location));
    }

    /// Returns the text which refers to a value.
    private string reference(Value value)
    {
        // There is no name for outputs of a module or inputs of an instance in MLIR.
        if (auto port = cast(Port) value)
        {
            if (port.direction == Direction.output)
            {
                return reference(port.driver);
            }
        }
        else if (auto port = cast(InstancePort) value)
        {
            return port.direction == Direction.input
                ? reference(port.driver)
                : text("%", nameOf(port.instance), ".", nameOf(port));
        }
        const name = nameOf(value);
        return name.length != 0 ? "%" ~ name : text("%", numbers[value.id]);
    }

    private string references(Value[] values)
    {
        return values.map!(value => reference(value)).join(", ");
    }

    private string types(Value[] values)
    {
        return values.map!(value => typeText(value.type)).join(", ");
    }

    void visit(Port)
    {
    // Ports are printed as part of the module header.
    }

    void visit(InstancePort)
    {
    // Ports of instances are printed as part of the instance.
    }

    void visit(Const constant)
    {
        line(reference(constant), " = hw.constant ",
            constantText(constant.type.width, constant.value));
    }

    void visit(Wire wire)
    {
        auto hint = wire in hints;
        const symbol = wire.keep ? " sym @" ~ nameOf(wire)
            : hint !is null ? " name " ~ quoted(*hint) : "";
        line(reference(wire), " = hw.wire ", reference(wire.driver), symbol, " : ",
            typeText(wire.type));
    }

    void visit(Reg register)
    {
        const name = nameOf(register);
        const type = typeText(register.type);
        const next = reference(register.driver);
        const clock = reference(register.clock);
        const reset = register.form == RegisterForm.reset
            ? text(reference(register.reset), ", ", reference(register.resetValue)) : null;

        // CIRCT removes `seq.compreg` operations if the result is not used. In contrast,
        // `seq.firreg` operations are always preserved. They also support asynchronous
        // resets.
        if (register.keep || register.resetStyle == ResetStyle.async)
        {
            string suffix;
            final switch (register.form)
            {
                case RegisterForm.undefined:
                    break;
                case RegisterForm.initOnly:
                    suffix = " preset " ~ toDecimalString(register.initialValue);
                    break;
                case RegisterForm.reset:
                    suffix = text(" reset ", register.resetStyle, " ", reset);
                    break;
            }
            line("%", name, " = seq.firreg ", next, " clock ", clock, " sym @", name, suffix,
                " : ", type);
            return;
        }

        string suffix;
        final switch (register.form)
        {
            case RegisterForm.undefined:
                break;
            case RegisterForm.initOnly:
                // The location is part of the closing line.
                output.formattedWrite!"  %%%s.initial = seq.initial() {\n"(name);
                line("  %value = hw.constant ",
                    constantText(register.type.width, register.initialValue));
                line("  seq.yield %value : ", type);
                line("} : () -> !seq.immutable<", type, ">");
                suffix = text(" initial %", name, ".initial");
                break;
            case RegisterForm.reset:
                suffix = " reset " ~ reset;
                break;
        }
        line("%", name, " = seq.compreg sym @", name, " ", next, ", ", clock, suffix, " : ", type);
    }

    void visit(Expr expression)
    {
        const result = reference(expression) ~ " = ";
        const resultType = typeText(expression.type);
        auto hint = expression in hints;
        const colon = hint is null ? " : " : text(" {sv.namehint = ", quoted(*hint), "} : ");
        auto operands = expression.operands;

        /// Print an operation which uses the same type for all operands and the result.
        void printUniform(string name)
        {
            line(result, "comb.", name, " ", references(operands), colon, resultType);
        }

        void printComparison(string predicate)
        {
            line(result, "comb.icmp ", predicate, " ", references(operands), colon,
                typeText(operands[0].type));
        }

        final switch (expression.operation)
        {
            case Operation.add:                  printUniform("add"); break;
            case Operation.sub:                  printUniform("sub"); break;
            case Operation.mul:                  printUniform("mul"); break;
            case Operation.and:                  printUniform("and"); break;
            case Operation.or:                   printUniform("or"); break;
            case Operation.xor:                  printUniform("xor"); break;
            case Operation.mux:                  printUniform("mux"); break;
            case Operation.shiftLeft:            printUniform("shl"); break;
            case Operation.shiftRightLogical:    printUniform("shru"); break;
            case Operation.shiftRightArithmetic: printUniform("shrs"); break;
            case Operation.equal:                printComparison("eq"); break;
            case Operation.notEqual:             printComparison("ne"); break;
            case Operation.lessUnsigned:         printComparison("ult"); break;
            case Operation.lessEqualUnsigned:    printComparison("ule"); break;
            case Operation.greaterUnsigned:      printComparison("ugt"); break;
            case Operation.greaterEqualUnsigned: printComparison("uge"); break;
            case Operation.lessSigned:           printComparison("slt"); break;
            case Operation.lessEqualSigned:      printComparison("sle"); break;
            case Operation.greaterSigned:        printComparison("sgt"); break;
            case Operation.greaterEqualSigned:   printComparison("sge"); break;
            case Operation.extract:
                line(result, "comb.extract ", references(operands), " from ",
                    expression.parameter, colon, "(", types(operands), ") -> ", resultType);
                break;
            case Operation.concat:
                line(result, "comb.concat ", references(operands), colon, types(operands));
                break;
            case Operation.replicate:
                line(result, "comb.replicate ", references(operands), colon, "(", types(operands),
                    ") -> ", resultType);
                break;
            case Operation.parity:
                line(result, "comb.parity ", references(operands), colon, types(operands));
                break;
        }
    }

    void visit(Instance instance)
    {
        const name = nameOf(instance);
        string[] inputs;
        string[] results;
        string[] outputs;
        foreach (port; instance.ports)
        {
            if (port.direction == Direction.input)
            {
                inputs ~= text(nameOf(port), ": ", reference(port.driver), " : ",
                    typeText(port.type));
            }
            else
            {
                results ~= reference(port);
                outputs ~= text(nameOf(port), ": ", typeText(port.type));
            }
        }
        const assignment = results.empty ? "" : results.join(", ") ~ " = ";
        line(assignment, "hw.instance \"", name, "\" sym @", name, " @",
            moduleNameOf(instance.component), "(", inputs.join(", "),
            ") -> (", outputs.join(", "), ")");
    }

    void visit(Sink sink)
    {
        const clock = text("%", numbers[sink.id]);
        final switch (sink.sinkKind)
        {
            case SinkKind.assertion:
                const enable = sink.enable is null ? "" : " if " ~ reference(sink.enable);

                // CIRCT converts the message to a unique identifier.
                line(clock, " = seq.from_clock ", reference(sink.clock));
                line("verif.clocked_assert ", reference(sink.condition), enable, ", posedge ",
                    clock, " label ", quoted("_" ~ sink.message), " : i1");
                break;
        }
    }
}

// Every line contains a location, unless they are disabled.
unittest
{
    auto design = new Design();
    auto component = design.addComponent("Register");
    component.location = SourceLocation("a.d", 1);
    auto domain = ClockDomain(component.addInput("clk", Scalar.clock));
    auto y = component.addOutput("y", Scalar.bits(8));
    y.location = SourceLocation("a.d", 2);
    auto register = component.addInitOnlyRegister("r", y.type, domain, 5);
    register.location = SourceLocation("a.d", 3);
    y.driver = register;
    register.driver = not(register);
    register.driver.location = SourceLocation("b.d", 4);

    assert(printMlir(design) ==
`hw.module @Register(in %clk : !seq.clock loc(unknown), out y : i8 loc("a.d":2:0)) {
  %r.initial = seq.initial() {
    %value = hw.constant 5 : i8 loc("a.d":3:0)
    seq.yield %value : i8 loc("a.d":3:0)
  } : () -> !seq.immutable<i8> loc("a.d":3:0)
  %r = seq.compreg sym @r %1, %clk initial %r.initial : i8 loc("a.d":3:0)
  %0 = hw.constant -1 : i8 loc(unknown)
  %1 = comb.xor %r, %0 : i8 loc("b.d":4:0)
  hw.output %r : i8 loc(unknown)
} loc("a.d":1:0)
`);
}
