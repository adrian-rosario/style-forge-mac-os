# style-forge-mac-os

A native macOS app (Swift 6 / SwiftUI) that turns a photo into **palette-locked, dithered pixel
art** in real time on the GPU. Drop an image in, tune a few sliders — pixel size, palette, dither —
and export. A focused, polished creative tool, built as a clean open-source showpiece for native
Apple image processing (Core Image + Metal).

> **Status:** early. Building engine-first — a deterministic, fully-tested CPU pipeline, then the
> Metal/Core Image real-time path on top. See [build-plans/plan.md](build-plans/plan.md).

## Architecture

- **`StyleForgeKit`** — the engine, as a Swift package. No UI, no GPU required to test.
  - `Model` — `PixelArtSettings`, `Palette`, `RGBColor`, `DitherMode`, `PaletteMode`
  - `Palette` — built-in palettes (Game Boy, PICO-8, CGA, 1-bit) + extraction (median-cut, next)
  - `Dither` — Bayer matrices + error-diffusion kernels
  - `Pipeline` — CPU reference: downscale → quantize → dither → nearest-neighbor upscale (next)
- **`StyleForgeApp`** — a SwiftUI macOS app that consumes the engine (added at M2).

The CPU reference pipeline is the deterministic test oracle; the GPU path (Metal / Core Image) mirrors
it for live preview.

## Build & test

```sh
swift build
swift test
```

Requires a recent Swift 6 toolchain (Xcode 16+). Targets macOS 14+, Swift 6 language mode with strict
concurrency on.

## Roadmap

See [build-plans/plan.md](build-plans/plan.md) — scaffold → CPU pixel-art pipeline → SwiftUI app →
GPU real-time path → palettes & export → polish.

## License

[MIT](LICENSE) © 2026 Adrian Rosario
