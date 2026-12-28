/**
 * Local variables in `@logic` code.
 *
 * Local variables can be assigned multiple times, including in the branches of an `if`
 * statement. In contrast to places, they are not part of the circuit graph. Instead, every
 * assignment creates a new value.
 */
module daiku.glue.variable;

import std.algorithm : all, startsWith;
import std.array : empty;

import daiku.glue.state;
import daiku.ir;

/**
 * Keeps track of the current value of a local variable.
 *
 * The hardware types contain a variable, so copying a hardware value creates a new variable
 * with the same value, see `copy`.
 */
struct Variable
{
    private Value value;

    // The branches which enclose the declaration. All assignments and uses of the variable
    // are also enclosed by these branches.
    private Branch[] origin;

    // If the variable has only been assigned in some branches, these are the corresponding
    // paths. Empty if there is no such restriction.
    private Branch[][] paths;

    // Name of the variable in the source code, or null.
    private string name;

    /// Returns a variable which is initialized with `value`.
    static Variable of(Value value)
    {
        return Variable(value, currentPath);
    }

    /// Returns a new variable which has the same value as this one.
    inout(Variable) copy() inout
    {
        // An invalid value must not become valid by copying it.
        return inout(Variable)(value, isValid ? cast(inout) currentPath : origin, paths);
    }

    ///
    bool isAssigned() const
    {
        return value !is null;
    }

    /// Set the value which the variable has had since its declaration.
    void initialize(Value initialValue)
    {
        value = initialValue;
    }

    /**
     * Mark the current statement as the declaration of the variable.
     *
     * This is not necessary, but improves the result. A value which was created at compile time
     * does not contain the enclosing branches.
     *
     * Params:
     *     name = name of the variable. All values which are assigned to the variable get this
     *         name, unless they already have one. It makes the generated code easier to read, and
     *         is not copied to other variables.
     */
    void declare(string name)
    {
        this.name = name;
        nameValue();
        if (isValid && paths.empty)
        {
            origin = currentPath;
        }
    }

    private void nameValue()
    {
        // The name of a place is a part of the circuit. Constants do not need a name.
        auto expression = cast(Expr) value;
        if (name !is null && expression !is null && expression.name.empty)
        {
            expression.name = name;
        }
    }

    /**
     * Assign a value.
     *
     * If the assignment is in a branch and the variable was declared outside of it, the
     * previous value is kept if the branch is not taken.
     */
    void assign(Value newValue, SourceLocation location)
    {
        scope (success)
        {
            nameValue();
        }
        auto path = currentPath;
        if (path.length <= origin.length)
        {
            value = newValue;
            paths = null;
        }
        else if (value is null || (!paths.empty && paths.all!(other => other.startsWith(path))))
        {
            value = newValue;
            paths = [path];
        }
        else
        {
            value = select(current.conditionSince(origin.length), newValue, value, location);
            if (!paths.empty)
            {
                paths = addPath(paths, path);
                if (paths[0].length <= origin.length)
                {
                    paths = null;
                }
            }
        }
    }

    /**
     * Returns the current value.
     *
     * If the variable does not have a valid value, an error is reported and a value of the
     * given type is returned, so that elaboration can continue.
     */
    Value read(Scalar type, SourceLocation location)
    {
        import std.algorithm : any;

        auto path = currentPath;
        string error;
        if (value is null)
        {
            error = "a variable is read before it is assigned";
        }
        else if (!paths.empty && !paths.any!(assigned => path.startsWith(assigned)))
        {
            error = "a variable is read, but not assigned on every path";
        }
        else if (!isValid)
        {
            error = "a struct or an array was assigned using `=` in a branch. This is only possible"
                ~ " in a `@logic` function";
        }
        if (error is null)
        {
            return value;
        }
        reportError(error, location);
        return dontCare(type);
    }

    /**
     * Returns false if the variable was replaced by a copy which was created in a branch.
     * This happens if a struct or a static array is assigned, as D then replaces the
     * elements without calling their assignment operator.
     */
    bool isValid() const
    {
        return currentPath.startsWith(origin);
    }
}

version (unittest)
{
    import daiku.glue.elaboration : elaborateTop;
    import daiku.glue.hooks : drive, when;

    private enum word = Scalar.unsigned(8);

    // Build a component with two inputs and one output.
    private void test(scope void delegate(Value s, Value t, Port y) build)
    {
        elaborateTop("Test", (top)
        {
            auto s = top.addInput("s", Scalar.boolean);
            auto t = top.addInput("t", Scalar.boolean);
            build(s, t, top.addOutput("y", word));
        });
    }

    private enum nowhere = SourceLocation.init;
}

// A conditional assignment only creates a multiplexer if the variable was declared outside
// of the branch.
unittest
{
    test((s, t, y)
    {
        auto one = constant(word, 1);
        auto two = constant(word, 2);
        auto outer = Variable.of(one);
        when(s, {
            auto inner = Variable.of(one);
            inner.assign(two, nowhere);
            assert(inner.read(word, nowhere) is two);
            when(t, {
                inner.assign(one, nowhere);
            });
            // The outer condition is not part of the multiplexer.
            auto expression = cast(Expr) inner.read(word, nowhere);
            assert(expression.operands == [t, one, two]);

            outer.assign(two, nowhere);
        });
        auto expression = cast(Expr) outer.read(word, nowhere);
        assert(expression.operands == [s, two, one]);
        drive(y, expression);
    });
}

// A variable without an initial value has to be assigned in both branches.
unittest
{
    import std.exception : collectExceptionMsg;

    test((s, t, y)
    {
        Variable variable;
        when(s, {
            variable.assign(constant(word, 1), nowhere);
            // Valid in the same branch.
            variable.read(word, nowhere);
        }, {
            variable.assign(constant(word, 2), nowhere);
        });
        drive(y, variable.read(word, nowhere));
    });

    assert(collectExceptionMsg(test((s, t, y)
    {
        Variable variable;
        when(s, {
            variable.assign(constant(word, 1), nowhere);
        });
        drive(y, variable.read(word, nowhere));
    })) == "Error: a variable is read, but not assigned on every path");

    assert(collectExceptionMsg(test((s, t, y)
    {
        Variable variable;
        drive(y, variable.read(word, nowhere));
    })) == "Error: a variable is read before it is assigned");
}

// Replacing a variable by a copy from a branch is detected, even if it is copied again.
unittest
{
    import std.exception : collectExceptionMsg;

    assert(collectExceptionMsg(test((s, t, y)
    {
        auto outer = Variable.of(constant(word, 1));
        when(s, {
            outer = Variable.of(constant(word, 2));
        });
        auto other = outer.copy();
        drive(y, other.read(word, nowhere));
    })) == "Error: a struct or an array was assigned using `=` in a branch."
        ~ " This is only possible in a `@logic` function");
}
