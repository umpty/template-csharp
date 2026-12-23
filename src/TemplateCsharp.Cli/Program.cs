using System.CommandLine;

namespace TemplateCsharp.Cli;

internal static class Program
{
    private const string Description = """
        Starting point for umpty C# projects

        Example:
          template-csharp umpty

        Exit codes:
          0  success
          1  failure
          2  wrong usage
        """;

    internal static int Run(string[] args, TextWriter output, TextWriter error)
    {
        var name = new Argument<string>("name")
        {
            Description = "Who to greet",
            DefaultValueFactory = _ => "world",
        };
        var options = args.TakeWhile(argument => argument != "--").Where(argument => argument.Length > 1 && argument.StartsWith('-')).ToHashSet();
        name.Validators.Add(result =>
        {
            foreach (var token in result.Tokens.Where(token => options.Contains(token.Value)))
            {
                result.AddError($"Unrecognized option '{token.Value}'.");
            }
        });
        var command = new RootCommand(Description) { name };
        command.SetAction(result => result.InvocationConfiguration.Output.WriteLine(Greeter.Greet(result.GetRequiredValue(name))));

        var result = command.Parse(args, new ParserConfiguration { ResponseFileTokenReplacer = null });
        var isWrongUsage = result.Errors.Count > 0;
        var configuration = new InvocationConfiguration
        {
            EnableDefaultExceptionHandler = false,
            Output = isWrongUsage ? error : output,
            Error = error,
        };

        try
        {
            var exitCode = result.Invoke(configuration);
            return isWrongUsage ? 2 : exitCode;
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            error.WriteLine($"template-csharp: {exception.Message}");
            return 1;
        }
    }

    private static int Main(string[] args)
    {
        return Run(args, Console.Out, Console.Error);
    }
}
