/**
 * Error reporting for hardware designs.
 *
 * Errors in a user's design are described by a `Diagnostic`. They are collected, so that
 * multiple errors can be reported at once in a single `DesignException`.
 */
module daiku.util.diagnostics;

import std.algorithm : map;
import std.array : join;
import std.conv : text;

/// Position in the source code of the user.
struct SourceLocation
{
    string file; ///
    uint line; ///

    ///
    bool isKnown() const
    {
        return file.length != 0;
    }
}

/// Describes a single error in a design.
struct Diagnostic
{
    string message; ///
    SourceLocation location; ///

    /// Returns the message in the format which is used by the D compiler.
    string toString() const
    {
        return location.isKnown
            ? text(location.file, "(", location.line, "): Error: ", message)
            : "Error: " ~ message;
    }
}

///
unittest
{
    assert(Diagnostic("count is never driven").toString() == "Error: count is never driven");

    auto location = SourceLocation("counter.d", 12);
    assert(Diagnostic("count is never driven", location).toString()
        == "counter.d(12): Error: count is never driven");
}

/// Thrown if a design contains errors.
final class DesignException : Exception
{
    /// All errors in the order in which they were detected.
    const Diagnostic[] diagnostics;

    ///
    this(Diagnostic[] diagnostics, string file = __FILE__, size_t line = __LINE__)
    {
        super(diagnostics.map!(diagnostic => diagnostic.toString()).join("\n"), file, line);
        this.diagnostics = diagnostics;
    }
}
