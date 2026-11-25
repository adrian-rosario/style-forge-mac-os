# Contributing

## Build & test

```sh
swift build
swift test
swift format lint -r Sources Tests   # CI enforces this
swift format -i -r Sources Tests      # auto-format in place
```

## Code conventions

- **One primary type per file**, named after it. Group files by responsibility
  (`Model/`, `Palette/`, `Dither/`, `Pipeline/`, `GPU/`).
- **Small files** — aim for ~150 lines or fewer. If a file outgrows that, it's doing too much; split it.
- **Clear, concise names.** Descriptive, not verbose: `BayerMatrix`, not `OrderedDitherThresholdMatrixGenerator`.
- **Swift 6 strict concurrency.** Value types are `Sendable`; shared mutable state lives in actors.
- **Deterministic core is tested.** Color math, palette logic, dither matrices, quantize/scale — all
  covered by unit tests on small known inputs. The GPU path is validated for *parity* against the CPU
  reference (approximate, since GPU output isn't bit-reproducible).
- **Document the why.** Short doc comments on public types explain intent, not mechanics.

## Pull requests

- Keep PRs small and focused. CI (build, test, format lint) must pass before merge.
- Conventional commit messages (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`).
