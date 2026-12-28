/**
 * State which is maintained while the circuit of a design is being built.
 *
 * There is one active elaboration for every thread. It keeps track of the current
 * component, the enclosing `if` statements and all previous assignments.
 */
module daiku.glue.state;

import std.algorithm : canFind;
import std.array : array;

import daiku.ir;

/// One branch of an `if` statement.
package struct Branch
{
    // Identifies the `if` statement. The number is unique for each elaboration.
    uint statement;

    // True for the first branch, false for the `else` branch.
    bool taken;

    // The default implementation also compares padding bytes, and compares nested arrays of
    // this type by reference.
    bool opEquals(const Branch other) const
    {
        return statement == other.statement && taken == other.taken;
    }

    // Has to be consistent with `opEquals`.
    size_t toHash() const
    {
        return statement * 2 + taken;
    }
}

/// An `if` statement which is currently being processed.
package struct Condition
{
    Branch branch;

    // The condition of the `if` statement.
    Value value;
    SourceLocation location;

    // True if this branch and all enclosing branches are taken. The value is created on
    // demand.
    Value combined;
}

/// The `return` statements of a function which is currently being executed.
package struct ReturnScope
{
    // The number of conditions which enclose the call of the function.
    size_t depth;

    // True if one of the statements was reached. Null if there was none yet.
    Value returned;

    // The branches which contain the statements.
    Branch[][] paths;

    // Location of the first statement.
    SourceLocation location;
}

package struct Frame
{
    Component component;
    Condition[] conditions;

    // The branches of all conditions, starting with the outermost one.
    Branch[] path;

    // Functions which contain a `return` in a branch, starting with the outermost one.
    ReturnScope[] returns;
}

/**
 * Information about the previous assignments to a place.
 *
 * A path is the list of all branches which enclose an assignment, starting with the
 * outermost one. If a place is assigned in both branches of an `if` statement, the two
 * paths are replaced by the path which encloses the statement. A place is therefore driven
 * in every case if and only if there is a single path and this path is empty.
 */
package struct Assignments
{
    Place place;

    // The driver which was set by the last assignment. If the place has a different driver,
    // it was modified directly.
    Value driver;
    Branch[][] paths;
}

package final class Elaboration
{
    Design design;
    Diagnostic[] diagnostics;
    Frame[] frames;

    // Sorted by the first assignment to each place.
    Assignments[] assignments;

    // Maps node ids to indices of `assignments`. Only used for lookup.
    size_t[uint] assignmentIndex;
    uint statementCount;

    this()
    {
        design = new Design();
    }

    void report(string message, SourceLocation location = SourceLocation.init)
    {
        // A single statement can cause the same error for several signals.
        const diagnostic = Diagnostic(message, location);
        if (!diagnostics.canFind(diagnostic))
        {
            diagnostics ~= diagnostic;
        }
    }

    /**
     * Returns all branches which enclose the current statement, starting with the outermost
     * one.
     */
    Branch[] path()
    {
        return frames.length == 0 ? null : frames[$ - 1].path;
    }

    /**
     * Returns a value which is true if the current statement is reached, or null if there
     * is no enclosing `if` statement.
     */
    Value pathCondition()
    {
        return combinedCondition(frames[$ - 1].conditions.length);
    }

    /// Returns a value which is true if all conditions starting at index `depth` hold.
    Value conditionSince(size_t depth)
    {
        if (depth == 0)
        {
            return pathCondition;
        }
        Value result;
        foreach (ref condition; frames[$ - 1].conditions[depth .. $])
        {
            auto own = ownCondition(condition);
            result = result is null ? own : located(and(result, own), condition.location);
        }
        return result;
    }

    private static Value ownCondition(ref Condition condition)
    {
        return condition.branch.taken
            ? condition.value : located(not(condition.value), condition.location);
    }

    private Value combinedCondition(size_t depth)
    {
        if (depth == 0)
        {
            return null;
        }
        auto conditions = frames[$ - 1].conditions;
        if (conditions[depth - 1].combined is null)
        {
            Value outer = combinedCondition(depth - 1);
            Value own = ownCondition(conditions[depth - 1]);
            conditions[depth - 1].combined = outer is null
                ? own : located(and(outer, own), conditions[depth - 1].location);
        }
        return conditions[depth - 1].combined;
    }

    void buildComponent(Component component, scope void delegate(Component) build)
    {
        frames ~= Frame(component);
        scope (exit)
        {
            frames = frames[0 .. $ - 1];
        }
        build(component);
    }

    void buildBranch(Value value, Branch branch, SourceLocation location,
        scope void delegate() build)
    {
        const frame = frames.length - 1;
        auto enclosing = frames[frame].path;
        frames[frame].conditions ~= Condition(branch, value, location);
        frames[frame].path = enclosing ~ branch;
        scope (exit)
        {
            frames[frame].conditions = frames[frame].conditions[0 .. $ - 1];
            frames[frame].path = enclosing;
        }
        build();
    }

    /**
     * Returns the information about a place. If its driver was modified directly, the place
     * is considered to be driven in every case.
     */
    Assignments* assignmentsOf(Place place)
    {
        if (place.id !in assignmentIndex)
        {
            assignmentIndex[place.id] = assignments.length;
            assignments ~= Assignments(place);
        }
        auto result = &assignments[assignmentIndex[place.id]];
        if (place.driver !is result.driver)
        {
            result.driver = place.driver;
            result.paths = [null];
        }
        return result;
    }

    /**
     * Report all places which are only driven in some cases. Places without any driver are
     * reported by `check`.
     */
    void checkPaths()
    {
        foreach (known; assignments)
        {
            auto paths = assignmentsOf(known.place).paths;
            if (paths.length != 1 || paths[0].length != 0)
            {
                diagnostics ~= Diagnostic(
                    describe(known.place) ~ " is not driven on every path", known.place.location);
            }
        }
    }
}

/// Sets the location of a value which was just created.
package Value located(Value value, SourceLocation location)
{
    value.location = location;
    return value;
}

/// Create a multiplexer.
package Value select(Value condition, Value whenTrue, Value whenFalse, SourceLocation location)
{
    return located(mux(condition, whenTrue, whenFalse), location);
}

package Elaboration active;

package Elaboration current()
{
    require(active !is null, "this is only possible during elaboration");
    return active;
}

/**
 * Returns the component which is currently being built.
 *
 * Throws:
 * `IrException` if no component is being built.
 */
Component currentComponent()
{
    return current.frames[$ - 1].component;
}

/**
 * Report an error in the design which is currently being built.
 *
 * Throws:
 * `DesignException` if no design is being built.
 */
void reportError(string message, SourceLocation location)
{
    if (active is null)
    {
        throw new DesignException([Diagnostic(message, location)]);
    }
    active.report(message, location);
}

/**
 * Returns all branches which enclose the current statement. In contrast to
 * `Elaboration.path`, this function can also be used if no design is being built.
 */
package Branch[] currentPath()
{
    // Values can also be created at compile time, for example as the default value of a
    // field.
    if (__ctfe)
    {
        return null;
    }
    return active is null ? null : active.path;
}

/// Add a path to a list of paths and simplify the result.
package Branch[][] addPath(Branch[][] paths, Branch[] path)
{
    import std.algorithm : filter, startsWith;

    while (true)
    {
        if (paths.canFind!(existing => path.startsWith(existing)))
        {
            // The place is already driven in this case.
            return paths;
        }
        paths = paths.filter!(existing => !existing.startsWith(path)).array;
        if (path.length == 0)
        {
            return [path];
        }
        const last = path[$ - 1];
        const sibling = path[0 .. $ - 1] ~ Branch(last.statement, !last.taken);
        if (!paths.canFind(sibling))
        {
            return paths ~ path;
        }

        // The place is driven in both branches, so the path which encloses the statement is
        // used instead.
        path = path[0 .. $ - 1];
    }
}

/**
 * Returns true if both paths can be taken at the same time, which is not possible if they
 * contain different branches of the same statement.
 */
package bool canCoincide(const Branch[] first, const Branch[] second)
{
    foreach (branch; first)
    {
        if (second.canFind(Branch(branch.statement, !branch.taken)))
        {
            return false;
        }
    }
    return true;
}

unittest
{
    auto then0 = Branch(0, true);
    auto else0 = Branch(0, false);
    auto then1 = Branch(1, true);
    auto else1 = Branch(1, false);

    static bool isEverything(Branch[][] paths)
    {
        return paths.length == 1 && paths[0].length == 0;
    }

    // Both branches of a statement cover every case.
    assert(isEverything(addPath(addPath(null, [then0]), [else0])));

    // A nested statement only covers the enclosing branch.
    auto paths = addPath(addPath(null, [then0, then1]), [then0, else1]);
    assert(paths == [[then0]]);
    assert(isEverything(addPath(paths, [else0])));

    // The case that the inner condition is false is not covered.
    assert(addPath(addPath(null, [then0, then1]), [else0, then1]).length == 2);

    // Padding bytes are ignored.
    Branch dirty = void;
    (cast(ubyte*) &dirty)[0 .. Branch.sizeof] = 0xFF;
    dirty.statement = 0;
    dirty.taken = false;
    assert(isEverything(addPath([[then0]], [dirty])));

    // An unconditional assignment covers every case, regardless of previous assignments.
    assert(isEverything(addPath([[then0]], [])));

    // Additional conditional assignments do not change this.
    assert(isEverything(addPath([null], [then0])));

    assert(!canCoincide([then0], [else0, then1]));
    assert(canCoincide([then0], [then1]));
    assert(canCoincide([], [then1]));
}
