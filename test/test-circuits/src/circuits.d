/// List of all tests. The test runner reports an error if a test is missing.
module circuits;

import std.path : dirName;

/// The directory which contains the groups.
enum sourceDirectory = __FILE_FULL_PATH__.dirName;

/// Directories which contain the tests.
enum string[] groups = ["ir", "glue", "types"];

/// Module names. The first part is the group, which is also the directory.
enum string[] circuitNames = [
    "ir.and_gate",
    "ir.counter",
    "ir.external_names",
    "ir.hints",
    "ir.independent_paths",
    "ir.keep",
    "ir.keywords",
    "ir.loop_through_register",
    "ir.names",
    "ir.operations",
    "ir.registers_async",
    "ir.registers_sync",
    "ir.registers_two_clocks",
    "ir.two_children",
    "ir.rejected.child_input_never_driven",
    "ir.rejected.duplicate_child",
    "ir.rejected.duplicate_register",
    "ir.rejected.duplicate_wire",
    "ir.rejected.external_clash",
    "ir.rejected.external_illegal",
    "ir.rejected.external_twice",
    "ir.rejected.foreign_value",
    "ir.rejected.loop",
    "ir.rejected.loop_through_child",
    "ir.rejected.other_design",
    "ir.rejected.output_never_driven",
    "ir.rejected.register_never_driven",
    "ir.rejected.top_input_driven",

    "glue.assertion",
    "glue.child_input_if_else",
    "glue.children_from_code",
    "glue.conditional",
    "glue.rejected.child_input_overridden",
    "glue.rejected.child_input_twice",
    "glue.rejected.conditional_child",
    "glue.rejected.output_without_else",
    "glue.rejected.output_without_inner_else",
    "glue.rejected.own_input_assigned",
    "glue.rejected.register_never_assigned",

    "types.blinky",
    "types.bundle_functions",
    "types.children",
    "types.connect",
    "types.copies",
    "types.counter",
    "types.delay",
    "types.locals",
    "types.operators",
    "types.register_forms",
    "types.skid_buffer",
    "types.rejected.aggregate_assignment",
    "types.rejected.child_register",
    "types.rejected.constant",
    "types.rejected.created_children",
    "types.rejected.directions",
    "types.rejected.handshake_loop",
    "types.rejected.not_assigned",
    "types.rejected.unconnected_child",
];
