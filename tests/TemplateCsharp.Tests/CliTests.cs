using System.Diagnostics;

namespace TemplateCsharp.Tests;

public sealed class CliTests
{
    [Fact]
    public async Task PrintsGreeting()
    {
        var executable = Path.Combine(
            AppContext.BaseDirectory,
            OperatingSystem.IsWindows() ? "template-csharp.exe" : "template-csharp");
        var startInfo = new ProcessStartInfo(executable) { RedirectStandardOutput = true };

        using var process = Process.Start(startInfo);
        Assert.NotNull(process);
        var output = await process.StandardOutput.ReadToEndAsync(TestContext.Current.CancellationToken);
        await process.WaitForExitAsync(TestContext.Current.CancellationToken);

        Assert.Equal(0, process.ExitCode);
        Assert.Equal("hello, world" + Environment.NewLine, output);
    }
}
