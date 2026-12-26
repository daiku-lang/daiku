/**
 * Intermediate representation of digital circuits.
 *
 * This package provides a graph which describes the structure of a circuit, functions to
 * build and modify this graph, and checks which detect errors such as undriven outputs or
 * combinational loops. It is intended for generators, which create circuits
 * programmatically, and for passes, which analyze or transform existing circuits.
 *
 * A circuit is described by a `Design`, which owns any number of components. A `Component`
 * contains ports, registers, wires and assertions. It can also contain instances of other
 * components, which are created using `Component.addInstance`. The functions in
 * `daiku.ir.operations` compute new values from existing ones.
 *
 * See_Also:
 * `daiku.emitter.circt`, which converts a design to the input format of CIRCT.
 */
module daiku.ir;

///
unittest
{
    import daiku.ir;

    auto design = new Design();
    auto gate = design.addComponent("mylib.gates.AndGate");
    auto a = gate.addInput("a", Scalar.boolean);
    auto b = gate.addInput("b", Scalar.boolean);
    auto y = gate.addOutput("y", Scalar.boolean);
    y.driver = and(a, b);

    enforceValid(design);
}

public import daiku.ir.checks;
public import daiku.ir.design;
public import daiku.ir.exception;
public import daiku.ir.node;
public import daiku.ir.operations;
public import daiku.ir.traversal;
public import daiku.ir.types;
public import daiku.util.diagnostics;
