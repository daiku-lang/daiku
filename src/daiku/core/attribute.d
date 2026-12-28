/**
 * Attributes for the fields of components and ports.
 */
module daiku.core.attribute;

/**
 * Direction of a port.
 *
 * All fields of a port need one of these attributes. In a component, the direction is
 * specified as seen from inside of the component. In a struct which is used as a port, it
 * is specified as seen from the component which produces the data. The directions of all
 * fields are reversed if such a struct is used as an input.
 */
struct input
{
}

/// ditto
struct output
{
}

/**
 * Marks a child which is created in `update`.
 *
 * All other children are created automatically before `update` is called, and can not be
 * replaced by another object. The attribute is not necessary for fields with an abstract type.
 */
struct noInit
{
}

/**
 * Marks a field of a component or an output port as a register.
 *
 * By default, a register is set to the initial value of the field if the reset is active.
 * If there is no initial value, zero is used.
 *
 * Params:
 *     option = `initOnly` or `noReset`
 */
template reg(RegisterOption option)
{
    ///
    struct reg
    {
    }
}

/// ditto
template reg()
{
    ///
    struct reg
    {
    }
}

///
unittest
{
    import daiku;

    static final class Example : Component
    {
        struct Port
        {
            @input Clk clk;
            @output @reg UInt!8 sum;
        }

        Port port;

        // Set to 5 if the reset is active.
        @reg UInt!8 count = 5;

        // The initial value is 5. It is not restored by a reset.
        @reg!initOnly UInt!8 limit = 5;

        // The initial value is not defined.
        @reg!noReset UInt!8 data;

        override void update()
        {
            port.sum = data;
            data = limit;
            limit = count;
            count = port.sum;
        }
    }

    elaborate!Example();
}

/**
 * Marks a function which describes hardware.
 *
 * In such a function, `if`, `switch` and `?:` can depend on hardware values. All branches are a
 * part of the circuit, and an assignment in a branch only takes effect if the condition has the
 * corresponding value. In all other functions, these statements are evaluated while the circuit
 * is being built.
 *
 * Note:
 * This attribute is only supported by the Daiku compiler. Other D compilers ignore it.
 */
struct logic
{
}

/**
 * Marks a struct as a hardware type.
 *
 * Values of this type are a part of the circuit. The compiler lowers assignments, local variables
 * and conditions if their type is a hardware type. This attribute is only necessary for the basic
 * types, such as `daiku.core.types.UInt`. It must not be used for structs which contain other
 * hardware types.
 */
struct hardware
{
}

/// Specifies how a register is initialized, see `reg`.
enum RegisterOption
{
    /// The register has an initial value, which is not restored by a reset.
    initOnly,
    /// The register does not have a defined initial value.
    noReset,
}

/// ditto
enum initOnly = RegisterOption.initOnly;

/// ditto
enum noReset = RegisterOption.noReset;
