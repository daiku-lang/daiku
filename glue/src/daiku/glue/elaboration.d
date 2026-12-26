/// Functions which execute the code of a component in order to build its circuit.
module daiku.glue.elaboration;

import core.memory : GC;
import std.conv : text;

import daiku.glue.state;
import daiku.ir;

/**
 * Create a design with one top-level component, build the component and check the design.
 *
 * The new design remains active when this function returns. If the function is called while
 * another design is being built, that design is activated again instead.
 *
 * Params:
 *     T = the D type of the component
 *     declName = name of the component including all parameters, such as `Counter!8`
 *     typeMangle = the `mangleof` property of the D type, or null if there is none
 *     build = called to build the contents of the component
 *
 * Returns:
 * The top-level component.
 *
 * Throws:
 * `DesignException` if the design contains errors.
 */
Component elaborateTop(T)(scope void delegate(Component) build)
{
    return elaborateTop(T.stringof, T.mangleof, build);
}

/// ditto
Component elaborateTop(string declName, scope void delegate(Component) build)
{
    return elaborateTop(declName, null, build);
}

/// ditto
Component elaborateTop(string declName, string typeMangle, scope void delegate(Component) build)
{
    // Most objects which are allocated during elaboration remain in use, so running the
    // garbage collector would only waste time.
    GC.disable();
    auto previous = active;
    active = new Elaboration();
    scope (exit)
    {
        active = previous;
        if (previous !is null)
        {
            previous.design.activate();
        }
        GC.enable();
    }

    auto top = active.design.addComponent(declName, typeMangle);
    active.buildComponent(top, build);
    active.checkPaths();
    auto diagnostics = active.diagnostics ~ check(active.design);
    if (diagnostics.length != 0)
    {
        throw new DesignException(diagnostics);
    }
    return top;
}

/**
 * Add an instance to the component which is currently being built.
 *
 * If there is no component for the given type yet, it is created using `build`. Otherwise,
 * the existing component is used and `build` is not called.
 *
 * Note:
 * Generators have to use a different name for every component if the contents do not only
 * depend on the type.
 *
 * Params:
 *     T = the D type of the component
 *     name = name of the instance
 *     declName = name of the component including all parameters, such as `Counter!8`
 *     typeMangle = the `mangleof` property of the D type, or null if there is none
 *     build = called to build the contents of the component
 *     location = position of the instance in the source code
 *
 * Returns:
 * The new instance.
 */
Instance elaborateChild(T)(string name, scope void delegate(Component) build,
    SourceLocation location = SourceLocation.init)
{
    return elaborateChild(name, T.stringof, T.mangleof, build, location);
}

/// ditto
Instance elaborateChild(string name, string declName, scope void delegate(Component) build)
{
    return elaborateChild(name, declName, null, build);
}

/// ditto
Instance elaborateChild(string name, string declName, string typeMangle,
    scope void delegate(Component) build, SourceLocation location = SourceLocation.init)
{
    auto parent = currentComponent;
    if (current.path.length != 0)
    {
        current.report(text("child \"", name, "\" of ", parent.name,
            " is created under a hardware condition"), location);
    }
    auto component = parent.design.findComponent(declName, typeMangle);
    if (component is null)
    {
        component = parent.design.addComponent(declName, typeMangle);
        current.buildComponent(component, build);
    }
    auto instance = parent.addInstance(name, component);
    instance.location = location;
    return instance;
}

// The outer design is active again after a nested elaboration.
unittest
{
    static class Outer
    {
    }

    auto top = elaborateTop!Outer((outer)
    {
        auto inner = elaborateTop("Inner", (component)
        {
            component.addOutput("y", Scalar.boolean).driver = constant(Scalar.boolean, 1);
        });
        assert(inner.design !is outer.design);
        outer.addOutput("y", Scalar.boolean).driver = constant(Scalar.boolean, 0);
    });
    assert(top.name == "Outer");
    assert(top.typeMangle == Outer.mangleof);
    assert(activeDesign is top.design);
}

// A component is only built once for every type.
unittest
{
    static class Stage(uint width)
    {
    }

    int count = 0;

    void build(Component component)
    {
        count++;
        component.addOutput("y", Scalar.boolean).driver = constant(Scalar.boolean, 1);
    }

    elaborateTop("Top", (top)
    {
        auto a = elaborateChild!(Stage!8)("a", &build);
        auto b = elaborateChild!(Stage!8)("b", &build);
        auto c = elaborateChild!(Stage!7)("c", &build);
        assert(a.component is b.component);
        assert(a.component !is c.component);
        assert(a.component.instances == [a, b]);
    });
    assert(count == 2);
}
