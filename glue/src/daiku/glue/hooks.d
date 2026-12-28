/**
 * Implementation of conditions, assignments and assertions in `@logic` code.
 *
 * The functions in this module are called by the operators of the hardware types. They only
 * operate on the values of a circuit graph and do not depend on the hardware types.
 */
module daiku.glue.hooks;

import std.algorithm : any;
import std.conv : text;

import daiku.glue.state;
import daiku.ir;

/**
 * Build the circuit for an `if` statement which depends on a hardware value.
 *
 * Both branches are always executed. Assignments in a branch only take effect if the
 * condition has the corresponding value.
 *
 * Params:
 *     condition = the condition, which has to be one bit wide
 *     thenBody = called to build the first branch
 *     elseBody = called to build the `else` branch. May be null.
 *     location = position of the statement in the source code
 */
void when(Value condition, scope void delegate() thenBody,
    scope void delegate() elseBody = null, SourceLocation location = SourceLocation.init)
{
    require(condition.type.isBit, text("a condition must be one bit, not ", condition.type));
    const statement = current.statementCount++;
    current.buildBranch(condition, Branch(statement, true), location, thenBody);
    if (elseBody !is null)
    {
        current.buildBranch(condition, Branch(statement, false), location, elseBody);
    }
}

/**
 * Assign a value to a register, a wire, an output of the current component or an input of
 * an instance.
 *
 * If this function is called in a branch of an `if` statement, the assignment only takes
 * effect if the condition is satisfied. Later assignments take precedence over earlier
 * ones. Inputs of instances are an exception, as they can only be assigned once.
 *
 * Params:
 *     place = the place to assign to
 *     value = the new value
 *     location = position of the assignment in the source code
 */
void drive(Place place, Value value, SourceLocation location = SourceLocation.init)
{
    const component = currentComponent;
    foreach (ref scope_; current.frames[$ - 1].returns)
    {
        if (scope_.paths.any!(path => canCoincide(path, current.path)))
        {
            const statement = scope_.location;
            current.report(text(describe(place), " is assigned after the conditional `return` at ",
                statement.file, "(", statement.line, "). Move the condition to the assignment"),
                location);
            // The assignment still takes effect, so that it does not cause further errors.
            break;
        }
    }
    bool isChildInput = false;
    bool canDrive = place.owner is component;
    if (auto port = cast(Port) place)
    {
        canDrive = canDrive && port.direction == Direction.output;
    }
    else if (auto port = cast(InstancePort) place)
    {
        isChildInput = port.direction == Direction.input;
        canDrive = canDrive && isChildInput;
    }
    if (!canDrive)
    {
        current.report(
            text("component ", component.name, " cannot drive ", describe(place)), location);
        return;
    }

    auto condition = current.pathCondition;
    require(condition is null || !place.type.isClock,
        text(describe(place), " is a clock and cannot be driven under a condition"));

    // Registers keep their value if they are not assigned.
    auto previous = place.driver is null && place.kind == Kind.reg ? place : place.driver;

    // If there is no previous value, the place is either also driven in all other cases, or
    // `checkPaths` reports an error.
    auto driver = condition is null || previous is null
        ? value
        : select(condition, value, previous, location);

    if (place.kind == Kind.reg)
    {
        // There is no need to track the paths, as registers do not have to be assigned in
        // every case. This also avoids a significant overhead, as there may be thousands of
        // conditional assignments to the same register.
        place.driver = driver;
        return;
    }

    auto path = current.path;
    auto known = current.assignmentsOf(place);
    if (isChildInput && known.paths.any!(existing => canCoincide(existing, path)))
    {
        current.report(text(describe(place), " is driven twice"), location);
        return;
    }
    place.driver = driver;
    known.driver = driver;
    known.paths = addPath(known.paths, path);
}

/**
 * Add an assertion to the current component.
 *
 * If this function is called in a branch of an `if` statement, the condition is only
 * verified if the branch is taken.
 *
 * Params:
 *     domain = the clock domain in which the assertion is evaluated
 *     condition = value which has to be true
 *     message = description which is reported if the assertion fails
 *     location = position of the assertion in the source code
 */
Sink ensure(ClockDomain domain, Value condition, string message,
    SourceLocation location = SourceLocation.init)
{
    // The path condition has to be part of the asserted condition. If it was used as the
    // enable, it would be translated to `disable iff`, which uses the values after the
    // clock edge.
    if (auto path = current.pathCondition)
    {
        condition = or(not(path), condition);
    }
    foreach (ref scope_; current.frames[$ - 1].returns)
    {
        if (scope_.returned !is null)
        {
            condition = or(scope_.returned, condition);
        }
    }
    auto sink = currentComponent.addAssertion(domain, condition, message);
    sink.location = location;
    return sink;
}

// Drivers can be set directly, both before and after regular assignments.
unittest
{
    import std.exception : assertThrown;

    import daiku.glue.elaboration : elaborateTop;

    elaborateTop("Direct", (top)
    {
        auto s = top.addInput("s", Scalar.boolean);
        auto before = top.addOutput("before", Scalar.boolean);
        before.driver = constant(Scalar.boolean, 0);
        auto after = top.addOutput("after", Scalar.boolean);
        when(s, {
            drive(before, constant(Scalar.boolean, 1));
            drive(after, constant(Scalar.boolean, 1));
        });
        assert(before.driver.kind == Kind.expr);
        after.driver = s;
    });

    assertThrown!IrException(currentComponent);
}
