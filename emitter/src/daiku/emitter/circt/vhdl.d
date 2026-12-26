/// Validation of identifiers in VHDL.
module daiku.emitter.circt.vhdl;

import std.algorithm : canFind, endsWith;
import std.string : toLower;

/// Reserved words of IEEE 1076-2008 and IEEE 1076-2019.
private immutable string[] keywords = [
    "abs", "access", "after", "alias", "all", "and", "architecture", "array", "assert", "assume",
    "assume_guarantee", "attribute", "begin", "block", "body", "buffer", "bus", "case",
    "component", "configuration", "constant", "context", "cover", "default", "disconnect",
    "downto", "else", "elsif", "end", "entity", "exit", "fairness", "file", "for", "force",
    "function", "generate", "generic", "group", "guarded", "if", "impure", "in", "inertial",
    "inout", "is", "label", "library", "linkage", "literal", "loop", "map", "mod", "nand", "new",
    "next", "nor", "not", "null", "of", "on", "open", "or", "others", "out", "package",
    "parameter", "port", "postponed", "procedure", "process", "property", "protected", "pure",
    "range", "record", "register", "reject", "release", "rem", "report", "restrict",
    "restrict_guarantee", "return", "rol", "ror", "select", "sequence", "severity", "shared",
    "signal", "sla", "sll", "sra", "srl", "strong", "subtype", "then", "to", "transport", "type",
    "unaffected", "units", "until", "use", "variable", "vmode", "vprop", "vunit", "wait", "when",
    "while", "with", "xnor", "xor",
    // Added in IEEE 1076-2019
    "private", "view",
];

/**
 * Returns the reason why a valid SystemVerilog identifier can not be used in VHDL, or null
 * if it can be used.
 */
package string vhdlObjection(string name)
{
    if (isVhdlKeyword(name))
    {
        return "is a keyword of VHDL";
    }
    if (name.canFind("__"))
    {
        return "has two underscores in a row, which VHDL does not allow";
    }
    if (name.endsWith("_"))
    {
        return "ends with an underscore, which VHDL does not allow";
    }
    return null;
}

/// Returns true if `word` is reserved in VHDL. The comparison is not case sensitive.
private bool isVhdlKeyword(string word)
{
    switch (word.toLower())
    {
        static foreach (keyword; keywords)
        {
            case keyword:
                return true;
        }
        default:
            return false;
    }
}

unittest
{
    assert(isVhdlKeyword("signal") && isVhdlKeyword("Signal"));
    assert(!isVhdlKeyword("reg") && !isVhdlKeyword("data") && !isVhdlKeyword(""));

    assert(vhdlObjection("rx_data_0") is null);
    assert(vhdlObjection("signal") !is null);
    assert(vhdlObjection("rx__data") !is null);
    assert(vhdlObjection("data_") !is null);
}
