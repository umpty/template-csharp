<img src=".github/logo.svg" width="72" height="72" alt="">

# template-csharp

Starting point for umpty C# projects.

The template itself is not published on NuGet or Homebrew.

## Install and update

Linux and macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/umpty/install/main/install.sh | sh -s -- template-csharp
```

Windows:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/umpty/install/main/install.ps1))) -Name template-csharp
```

Run the same command again to update. With Homebrew: `brew install umpty/tap/template-csharp` and `brew upgrade`.

As a library: `dotnet add package TemplateCsharp`. Run it again to update.

## Usage

```csharp
using TemplateCsharp;

Greeter.Greet("world");
```

```sh
template-csharp
```

## Development

```sh
make check
```

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
