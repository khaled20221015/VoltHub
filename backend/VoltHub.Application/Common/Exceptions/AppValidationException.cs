namespace VoltHub.Application.Common.Exceptions;

public class AppValidationException : Exception
{
    public AppValidationException(IDictionary<string, string[]> errors)
        : base("One or more validation errors occurred.") => Errors = errors;

    public IDictionary<string, string[]> Errors { get; }
}
