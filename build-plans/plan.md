# style-forge-mac-os — Plan

A native macOS app (Swift 6 / SwiftUI) that turns a photo into **palette-locked, dithered pixel
art** in real time on the GPU — drop an image in, tune a few sliders, export. A focused, polished
creative tool (deliberately "not Photoshop"), built as a clean open-source showpiece for native
Apple image processing (Core Image + Metal).

> Descends from the Style Forge pixel-art pipeline, rebuilt **native**: the Python/OpenCV CV layer
> and web UI become Swift, Core Image, and Metal. We keep the design philosophy — *deterministic,
> same-settings-same-output* — and drop the cross-process machinery.

## Design principles

- **Reference-first, then GPU.** Build a pure-Swift **CPU reference** pipeline that's deterministic
  and fully unit-tested, *then* add the Metal/Core Image real-time path that must match it. The CPU
  path stays as the test oracle and the export path; the GPU path is for live preview.
- **Engine owes nothing to the UI.** Image logic lives in a dependency-free `StyleForgeKit` package;
  the SwiftUI app consumes it. The engine is testable without a GPU or a window.
- **Same house rules as the S3 project:** human-readable code, small files (~150 lines or fewer, one
  primary type per file, grouped by responsibility), clear concise names, Swift 6 strict concurrency,
  tests for every deterministic unit, docs written as we go, clean conventional commits, CI gates.

## Architecture

```
StyleForgeKit            engine — no UI, no GPU required to test
├─ Model                 PixelArtSettings, Palette, RGBColor, DitherMode, PaletteMode
├─ Palette               fixed-palette catalog (Game Boy, NES, PICO-8…) + extractor (median-cut)
├─ Dither                Bayer matrices + error-diffusion kernels (CPU reference)
├─ Pipeline              CPU reference: downscale → quantize → dither → nearest-neighbor upscale
└─ GPU (later)           Core Image + Metal CIKernels mirroring the CPU pipeline for live preview

StyleForgeApp            SwiftUI macOS app — open/drag-drop, inspector sliders, before/after, export
```

## Milestones (build intervals)

- **M0 — Scaffold + domain (green baseline).** Package.swift (Swift 6), the model types, the
  fixed-palette catalog, color-distance math, and a Bayer-matrix generator — all pure and unit-tested.
  Plus README / CONTRIBUTING / .gitignore / CI / license. Compiles, tests green.
- **M1 — CPU pixel-art pipeline (the "it works" core).** Over RGBA8 buffers: **downscale** to pixel
  size → **quantize** to a palette (fixed snap, or **median-cut extraction**) → **dither** (ordered
  Bayer, Floyd–Steinberg, Atkinson) → **nearest-neighbor upscale**. Deterministic; tested on tiny
  known images with known outputs.
- **M2 — SwiftUI app shell.** Open / drag-drop an image, an inspector bound to `PixelArtSettings`
  (pixel scale, palette, dither mode + strength, color count), run the CPU pipeline, show before/after,
  export PNG. Stock-Apple styling (system controls, SF Symbols, dark mode).
- **M3 — GPU real-time path.** Port quantize + dither to **Metal `CIKernel`s / Core Image** so preview
  updates live as sliders move; CPU path becomes the reference + export path. Validate GPU-vs-CPU parity.
- **M4 — Palettes & export.** Classic named palettes (Game Boy, NES, PICO-8, CGA…), palette swatches
  in the UI, extract-vs-snap toggle, export palette (`.gpl` / `.hex`), optional sprite-sheet / GIF.
- **M5 — Polish.** Pixel-accurate nearest-neighbor zoom, before/after split slider, correct color
  management (work in linear / Display-P3, gamma-correct dithering), posterize, optional CRT/scanline.

**Flagship MVP = M0–M3** (photo → palette-locked, dithered pixel art, real time). M4–M5 are showpiece
polish. We refine or cut features during testing if they don't earn their place.

## Testing strategy

The deterministic core — color math, palette extraction, Bayer matrices, quantize, dither, scaling —
is unit-tested on small known inputs with asserted pixel outputs (Swift Testing). The **GPU path is
validated for parity against the CPU reference** on sample images within a tolerance, since exact
GPU output isn't bit-reproducible; that's the one area tests are approximate, and it's called out.

## Repository layout (open-source-ready)

```
style-forge-mac-os/
├── README.md · LICENSE · CHANGELOG.md
├── .github/            CONTRIBUTING.md · workflows/ci.yml
├── Package.swift
├── Sources/StyleForgeKit/   Model/ · Palette/ · Dither/ · Pipeline/ · GPU/
├── Sources/StyleForgeApp/   SwiftUI app
├── Tests/StyleForgeKitTests/
└── docs/               architecture.md · roadmap.md
```

## Tech

Swift 6 language mode / strict concurrency · macOS 14+ · Core Image + Metal · Swift Testing ·
swift-format · GitHub Actions CI. No third-party dependencies in the engine.
