using System.Diagnostics;
using System.Text;

using TemplateCsharp.Cli;

namespace TemplateCsharp.Tests;

public sealed class CliTests
{
    [Theory]
    [InlineData("hello, world")]
    [InlineData("hello, umpty", "umpty")]
    [InlineData("hello, --umpty", "--", "--umpty")]
    public async Task PrintsGreeting(string expected, params string[] args)
    {
        var (exitCode, output, error) = await RunAsync(args);

        Assert.Equal(0, exitCode);
        Assert.Equal(expected + Environment.NewLine, output);
        Assert.Empty(error);
    }

    [Theory]
    [InlineData("--help")]
    [InlineData("--version")]
    public async Task AnswersOnOutput(string option)
    {
        var (exitCode, output, error) = await RunAsync(option);

        Assert.Equal(0, exitCode);
        Assert.NotEmpty(output);
        Assert.Empty(error);
    }

    [Theory]
    [InlineData("--unknown")]
    [InlineData("umpty", "--unknown")]
    public async Task RejectsUnknownOption(params string[] args)
    {
        var (exitCode, output, error) = await RunAsync(args);

        Assert.Equal(2, exitCode);
        Assert.Empty(output);
        Assert.Contains("--unknown", error, StringComparison.Ordinal);
        Assert.Contains("Usage:", error, StringComparison.Ordinal);
    }

    [Fact]
    public async Task StopsQuietlyWhenOutputIsClosed()
    {
        using var process = Start();
        process.StandardOutput.Close();

        Assert.Empty(await process.StandardError.ReadToEndAsync(TestContext.Current.CancellationToken));
        await process.WaitForExitAsync(TestContext.Current.CancellationToken);
        Assert.Equal(0, process.ExitCode);
    }

    [Fact]
    public void ReportsFailedOutput()
    {
        using var output = new FullWriter();
        using var error = new StringWriter();

        Assert.Equal(1, Program.Run([], output, error));
        Assert.Equal("template-csharp: disk full" + Environment.NewLine, error.ToString());
    }

    private static async Task<(int ExitCode, string Output, string Error)> RunAsync(params string[] args)
    {
        using var process = Start(args);
        var output = process.StandardOutput.ReadToEndAsync(TestContext.Current.CancellationToken);
        var error = process.StandardError.ReadToEndAsync(TestContext.Current.CancellationToken);
        await process.WaitForExitAsync(TestContext.Current.CancellationToken);
        return (process.ExitCode, await output, await error);
    }

    private static Process Start(params string[] args)
    {
        var executable = Path.ChangeExtension(typeof(Program).Assembly.Location, OperatingSystem.IsWindows() ? "exe" : null);
        var process = Process.Start(new ProcessStartInfo(executable, args) { RedirectStandardOutput = true, RedirectStandardError = true });
        Assert.NotNull(process);
        return process;
    }

    private sealed class FullWriter : TextWriter
    {
        public override Encoding Encoding => Encoding.UTF8;

        public override void Write(char value)
        {
            throw new IOException("disk full");
        }
    }
}
