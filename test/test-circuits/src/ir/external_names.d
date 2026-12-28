/**
 * A component with an external name. The module and its ports use simple names, but all
 * names inside of the module are still mangled.
 */
module ir.external_names;

import daiku.ir;
import support : addClock;

private enum word = Scalar.unsigned(8);

private class Receiver(uint width)
{
}

Design build()
{
    auto design = new Design();
    auto top = design.addComponent("Receiver!8", Receiver!(8).mangleof);
    top.externalName = "receiver";
    auto domain = top.addClock();

    static struct Field
    {
        string name;
        Scalar type;
    }

    const fields = [
        Field("valid", Scalar.boolean), Field("data[0]", word), Field("data[1]", word),
    ];
    Port[] inputs;
    foreach (field; fields)
    {
        inputs ~= top.addInput("rx." ~ field.name, field.type);
    }
    foreach (index, field; fields)
    {
        auto register = top.addRegister("state." ~ field.name, field.type, domain);
        register.driver = inputs[index];
        top.addOutput("tx." ~ field.name, field.type).driver = register;
    }
    return design;
}
