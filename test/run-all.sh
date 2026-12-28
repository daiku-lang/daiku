#!/bin/sh
# Run all unit tests and all circuits.
#
# Usage: run-all.sh [compiler]
#
# The library supports all D compilers. The circuits in `test-logic` are only tested if the compiler
# supports the syntax of Daiku.
set -eu
compiler=${1:-ldc2}
cd "$(dirname "$0")/.."

for package in util mangle ir glue emitter
do
    dub test ":$package" --compiler="$compiler"
done
dub test --compiler="$compiler"

# A test runner of a previous build must not be used if the build fails.
rm -f test/test-circuits/test-circuits test/test-logic/test-logic
(cd test/test-circuits && dub build --compiler="$compiler" && ./test-circuits)
if echo 'version (Daiku) {} else static assert(false);' | "$compiler" -o- - 2> /dev/null
then
    (cd test/test-logic && dub build --compiler="$compiler" && ./test-logic)
else
    echo "Skipping test-logic, as the compiler does not support the syntax of Daiku."
fi
