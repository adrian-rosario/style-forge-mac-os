# Architecture

> Grows as the project does. For the milestone plan, see
> [`build-plans/plan.md`](../build-plans/plan.md).

## Layers

- **`StyleForgeKit`** — the engine, a dependency-free Swift package. Pure image logic; testable
  without a GPU or a window.
- **`StyleForgeApp`** (from M2) — a SwiftUI macOS app that consumes the engine.

## The pipeline

A source image becomes pixel art in four deterministic steps:

1. **Downscale** by `pixelScale` — the source of the chunky-pixel look.
2. **Quantize** each pixel to the target palette — either a built-in palette (snap) or one
   **extracted** from the image via median-cut.
3. **Dither** — distribute quantization error so gradients survive a small palette (ordered/Bayer,
   Floyd–Steinberg, or Atkinson).
4. **Upscale** back with **nearest-neighbor** so pixels stay crisp.

## Reference-first, then GPU

The pipeline is built twice: a **CPU reference** (pure Swift over RGBA8 buffers) that is deterministic
and fully unit-tested, and — later — a **GPU path** (Metal `CIKernel`s / Core Image) for real-time
preview. The CPU path is the test oracle and the export path; the GPU path must match it within a
tolerance.

## Current state (M1)

The full CPU reference pipeline is in: `PixelBuffer`, box-average `Downscaler`,
`NearestNeighborScaler`, median-cut `PaletteExtractor`, the `Ditherer` (none / ordered / Floyd–
Steinberg / Atkinson), and `PixelArtPipeline` that chains them — on top of the M0 model, palette
catalog, color math, and Bayer matrices. All deterministic and unit-tested. Next: the SwiftUI app
(M2) to load/display/export, then the GPU path (M3).
