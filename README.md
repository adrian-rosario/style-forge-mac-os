# style-forge-mac-os

A native macOS app (Swift 6 / SwiftUI) that turns a photo into **palette-locked, dithered pixel art**,
with live GPU preview, classic palettes, color cycling, and a pattern-making workflow. Drop an image in,
tune the sliders, and export. Built as a clean, test-backed showpiece for native Apple image processing
(Core Image / Metal) — engine-first, deterministic, fully unit-tested.

## Screenshots

![Pixelate mode: a photo turned into palette-locked, dithered pixel art, with the full inspector — pixel size, palette extraction, dither mode, gamma-correct, and live palette swatches.](docs/images/pixelate.png)

*Pixelate mode — box-average downscale → palette quantize → dither → nearest-neighbor upscale, tuned live. Here: a 16-colour palette extracted from the image, Atkinson dithering.*

| Color cycling | Pattern maker |
| --- | --- |
| ![Color-cycle controls animating the locked palette mid-frame, with pause, scrub, and still/GIF export.](docs/images/color-cycle.png) | ![Generate mode producing a seamless woven-knot field, with the full pattern-maker inspector.](docs/images/generate-knotwork.png) |
| Animate the locked palette; pause, scrub to a frame, export a still or a looping GIF. | Generate mode: seamless, parametric patterns (here a woven-knot field) via the `pattern-forge` service. |

## Features

- **Pixelation pipeline** — box-average downscale → palette quantize → dither → nearest-neighbor upscale.
- **Palettes** — built-ins (Game Boy, CGA, PICO-8, Sweetie 16, 1-bit) or median-cut extraction from
  the image; export the palette as `.gpl` / hex.
- **Dithering** — none / ordered (Bayer) / Floyd–Steinberg / Atkinson, with strength, plus an optional
  **gamma-correct** mode (dither in linear light for accurate midtones).
- **GPU preview** — a Metal compute path for the parallel modes, with a CPU reference fallback.
- **Color cycle** — animate the locked palette; pause, scrub to a frame, and export a still or a looping
  **animated GIF** of the cycle.
- **Zoom & pan** — pixel-accurate nearest-neighbor zoom (1×–32×) to inspect the art.
- **Before/after** — split-slider comparison.
- **Pattern maker** — select a region of the result and turn it into a seamless tile via the companion
  [`pattern-forge`](https://github.com/adrian-rosario/pattern-forge) service (seam tiles, wallpaper
  groups, interlace, knotwork). Pattern generation and the curated motif tiles come from the service over
  HTTP — they are not bundled in the app, so this mode needs the service running. Preview the **repeat**
  (straight / half-drop / half-brick / diamond / ogee / scallop) with ghosted neighbors and export a swatch.

## Architecture

- **`StyleForgeKit`** — the engine, a dependency-free Swift package. No UI, no GPU required to test.
  - `Model` — `PixelArtSettings`, `Palette`, `RGBColor`, `DitherMode`, `PaletteMode`, `PixelBuffer`
  - `Palette` — fixed-palette catalog + median-cut extraction + export + palette-cycle index maps
  - `Dither` — Bayer matrices, error-diffusion kernels, the ditherer (sRGB and gamma-correct), sRGB↔linear
  - `Pipeline` — downscale / quantize / dither / nearest-neighbor upscale
  - `Repeat` — repeat-layout math + shaped-cell masks (ogee/scallop)
  - `Pattern` — `PatternForgeClient` (talks to the service)
- **`StyleForgeApp`** — the SwiftUI macOS app: open/drag-drop, inspector, canvas (result / split / pattern
  / repeat), Metal renderer, exports.

The CPU pipeline is the deterministic test oracle; the Metal path mirrors it for live preview.

## Build, test, run

```sh
swift test       # unit tests (StyleForgeKit)
swift build
swift run StyleForgeApp
```

Requires a recent Swift 6 toolchain (Xcode 16+); targets macOS 14+, Swift 6 language mode with strict
concurrency. The Metal shader is compiled at runtime from embedded source, so no extra toolchain
component is needed to build.

Tests use **Swift Testing** (`@Test` / `#expect`) and run with `swift test`. Formatting is enforced with
**swift-format** (`swift format lint --strict Sources Tests`). GitHub Actions runs build, test and the
format lint on every push and pull request.

The **pattern maker** feature talks to the `pattern-forge` service; run that separately (default
`http://localhost:8080`, configurable in the inspector) to use pattern generation. Everything else works
standalone.

## Status

Feature-complete reference app, built with AI-assisted workflows and reviewed/hardened. Not a shipping
product.

## License

[MIT](LICENSE) © 2026 Adrian Rosario
