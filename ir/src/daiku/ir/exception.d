/// Exceptions which are caused by incorrect use of this package.
module daiku.ir.exception;

/// Thrown if the API of this package is used incorrectly.
final class IrException : Exception
{
    ///
    this(string message, string file = __FILE__, size_t line = __LINE__)
    {
        super(message, file, line);
    }
}

/// Throws an `IrException` with the given message if `condition` is false.
void require(bool condition, lazy string message, string file = __FILE__, size_t line = __LINE__)
{
    if (!condition)
    {
        throw new IrException(message, file, line);
    }
}
