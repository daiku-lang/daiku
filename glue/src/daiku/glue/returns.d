/**
 * Functions in `@logic` code which return in the branch of an `if` statement.
 *
 * All statements of such a function are executed when the circuit is built, including the ones
 * after a `return`. This module keeps track of the condition of each `return`. The returned
 * values are stored by the caller.
 */
module daiku.glue.returns;

import daiku.glue.state;
import daiku.ir;

/**
 * Start a function which contains a `return` in a branch.
 *
 * Returns:
 * A number which identifies the function until `leaveFunction` is called.
 */
size_t enterFunction()
{
    auto frame = &current.frames[$ - 1];
    frame.returns ~= ReturnScope(frame.conditions.length);
    return frame.returns.length - 1;
}

/**
 * Process a `return` in a branch.
 *
 * No place can be assigned in the function after this, as the assignment would depend on a
 * condition which is not visible at the assignment. The only exception are other branches of
 * the same `if` statement.
 *
 * Params:
 *     id = the result of `enterFunction`
 *     location = position of the statement in the source code
 *
 * Returns:
 * A value which is true if all branches which enclose the statement in the function are taken.
 */
Value markReturned(size_t id, SourceLocation location)
{
    auto condition = current.conditionSince(current.frames[$ - 1].returns[id].depth);
    auto function_ = &current.frames[$ - 1].returns[id];
    if (function_.returned is null)
    {
        function_.returned = condition;
        function_.location = location;
    }
    else
    {
        function_.returned = located(or(function_.returned, condition), location);
    }
    function_.paths = addPath(function_.paths, current.path);
    return condition;
}

/**
 * Finish a function.
 *
 * Params:
 *     id = the result of `enterFunction`
 *
 * Returns:
 * True if one of the previous `return` statements is reached in every case.
 */
bool leaveFunction(size_t id)
{
    auto frame = &current.frames[$ - 1];
    const function_ = frame.returns[id];
    // Also removes functions which were called by this one, but returned early at compile time.
    frame.returns = frame.returns[0 .. id];
    return function_.paths.length == 1 && function_.paths[0].length <= function_.depth;
}

unittest
{
    import daiku.glue.elaboration : elaborateTop;
    import daiku.glue.hooks : drive, when;
    import std.exception : collectExceptionMsg;

    enum here = SourceLocation("test.d", 1);

    static void test(bool inBothBranches, bool assignAfterwards)
    {
        elaborateTop("Test", (top)
        {
            auto s = top.addInput("s", Scalar.boolean);
            auto y = top.addOutput("y", Scalar.boolean);
            auto z = top.addOutput("z", Scalar.boolean);
            const id = enterFunction();
            when(s, {
                assert(markReturned(id, here) is s);
            }, {
                // Can not be reached after the `return`.
                drive(y, s);
                if (inBothBranches)
                {
                    markReturned(id, here);
                }
            });
            if (assignAfterwards)
            {
                drive(z, s);
            }
            assert(leaveFunction(id) == inBothBranches);
            // Everything can be assigned again after the function.
            drive(y, s);
            drive(z, s);
        });
    }

    test(false, false);
    test(true, false);
    assert(collectExceptionMsg(test(false, true)) == `Error: output "z" of Test is assigned`
        ~ " after the conditional `return` at test.d(1). Move the condition to the assignment");
}
