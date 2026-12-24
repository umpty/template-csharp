# Contributing

This project follows the [umpty handbook](https://github.com/umpty/handbook). Read `process.md` there before the first change.

```sh
make check
```

runs the lint, tests and audit of CI. `make fmt` formats. A change is ready when `make check` passes.

## Requirements

- make, bash, curl and jq
- `make setup` installs the .NET SDK pinned in `global.json` into `.dotnet` when the machine does not have it, and the remaining tools. On Windows install that [SDK](https://dotnet.microsoft.com/download) first
