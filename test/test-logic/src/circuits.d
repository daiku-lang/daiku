/// List of all tests. The test runner reports an error if a test is missing.
module circuits;

import std.path : dirName;

/// The directory which contains the groups.
enum sourceDirectory = __FILE_FULL_PATH__.dirName;

/// Directories which contain the tests.
enum string[] groups = ["syntax"];

/// Module names. The first part is the group, which is also the directory.
enum string[] circuitNames = [
    "syntax.blinky",
    "syntax.children",
    "syntax.counter",
    "syntax.delay",
    "syntax.functions",
    "syntax.lfsr",
    "syntax.locals",
    "syntax.register_forms",
    "syntax.skid_buffer",
    "syntax.statements",
    "syntax.uart",
    "syntax.undefined",
    "syntax.rejected.return_and_assign",
    "syntax.rejected.return_missing",
];
