namespace TemplateCsharp.Tests;

public sealed class GreeterTests
{
    [Fact]
    public void GreetsByName()
    {
        Assert.Equal("hello, world", Greeter.Greet("world"));
    }

    [Fact]
    public void RejectsNull()
    {
        Assert.Throws<ArgumentNullException>(() => Greeter.Greet(null!));
    }
}
