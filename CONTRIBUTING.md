# Contributing

This project follows the [umpty handbook](https://github.com/umpty/handbook). Read `process.md` there before the first change.

```sh
make check
```

runs everything CI runs: lint, tests with coverage, dependency audit. `make fmt` formats. A change is ready when `make check` passes.

`make test` ends with exit code 14 when the tests pass but line coverage is below 90 percent. The report is in `TestResults`.

## Requirements

- The [.NET SDK](https://dotnet.microsoft.com/download) 10; `global.json` sets the oldest accepted version
- make
- `make setup` restores the packages
