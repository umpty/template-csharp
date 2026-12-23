namespace TemplateCsharp;

/// <summary>Builds greetings.</summary>
public static class Greeter
{
    /// <summary>Returns the greeting for <paramref name="name"/>.</summary>
    /// <exception cref="ArgumentNullException"><paramref name="name"/> is null.</exception>
    public static string Greet(string name)
    {
        ArgumentNullException.ThrowIfNull(name);
        return $"hello, {name}";
    }
}
