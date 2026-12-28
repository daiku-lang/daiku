/**
 * Runtime support for `@logic` code.
 *
 * The compiler lowers statements in `@logic` functions to calls to the hardware types.
 * These types use the functions in this package to build the corresponding circuit graph,
 * see `daiku.ir`.
 *
 * In contrast to the graph, this package keeps track of the component which is currently
 * being built and of the enclosing `if` statements. This information is used to convert
 * conditional assignments to multiplexers and to verify that all values are driven in every
 * case.
 *
 * Note:
 * This package is not intended to be used directly. Generators and passes should use
 * `daiku.ir` instead, which is also possible while a component is being built. If the
 * driver of a place is set directly, the place is considered to be driven in every case.
 */
module daiku.glue;

public import daiku.glue.elaboration;
public import daiku.glue.hooks;
public import daiku.glue.returns;
public import daiku.glue.state : currentComponent, reportError;
public import daiku.glue.variable;
