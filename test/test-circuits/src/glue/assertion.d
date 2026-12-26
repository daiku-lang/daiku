/**
 * Assertions, including one in a branch and one without a reset.
 * ---
 * ensure(port.a != 255, "a stays below the maximum");
 * if (port.check)
 * {
 *     ensure(!parity(port.a), "parity is even");
 * }
 * ---
 */
module glue.assertion;

import daiku.glue;
import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

Design build()
{
    return elaborateTop("Assertion", (top)
    {
        auto domain = top.addClock();
        auto check = top.addInput("check", Scalar.boolean);
        auto a = top.addInput("a", word);

        auto notMax = notEqual(a, -1);
        ensure(domain, notMax, "a stays below the maximum");
        when(check, {
            ensure(domain, not(parity(a)), "parity is even");
        });
        ensure(ClockDomain(domain.clock), notMax, "checked during reset too");
    }).design;
}
