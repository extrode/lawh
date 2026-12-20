# Flat on Mac (spec 017 T16a), 2026-12-18, Flat `d138bb9`
- **Build:** OK, 0 warnings, 38 s. `dotnet build benchmarks/Extrode.Flat.Benchmarks -c Release` (the main app is net10.0; one project is net10.0-windows). Restore was fast. The build also downloaded DuckDB natives for every OS.
- **Run:** SDK/runtime here is .NET 11.0.100 (not 10.0.301), so run with `DOTNET_ROLL_FORWARD=Major dotnet run --no-build --project benchmarks/Extrode.Flat.Benchmarks -c Release -- --profile null 1000000`.
- **Numbers (1M rows, synthetic 10-col 103 MB CSV, load1 9.8, noisy, n=1):** cold import 2881 ms; cache reload 118 ms and 103 ms.
- **Versus Windows claims:** cold 0.92 s (on the real 255 MB sample) vs 2.88 s here, so not comparable: different file, and the machine was busy. Warm 300–400 ms claimed vs about 0.1 s here, which is faster.
- **Not run:** the 255 MB, 1,004,894 × 28 sample was not found on this Mac (no path in docs, no generator located). Sort has no headless benchmark (`--quick`, `--large`, `--full`, `--profile`, `--open <file>` only). `--full` BenchmarkDotNet was not run. The GUI was not launched.
