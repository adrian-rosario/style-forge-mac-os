# M1 — CPU pixel-art pipeline

The deterministic core that actually turns an image into pixel art. Pure Swift over an in-memory
pixel buffer — no GPU, no platform image types — so every step is unit-testable with known inputs and
outputs. This is the **reference implementation**; the GPU path (M3) must match it.

## The pipeline

```
source → Downscale → resolve Palette → Quantize + Dither → Upscale (nearest) → pixel art
```

1. **Downscale** by `pixelScale` with **box-averaging** (average each N×N block). Averaging before
   quantizing is what keeps the result clean rather than noisy.
2. **Resolve the palette** from `PaletteMode`: a built-in palette (snap), or one **extracted** from
   the downscaled image via **median-cut** to `colorCount` colors.
3. **Quantize + dither** each pixel to the palette:
   - `none` — hard nearest-color snap.
   - `ordered` — perturb by a Bayer threshold, then snap.
   - `floydSteinberg` / `atkinson` — error diffusion (scan-order, error spread to neighbors), scaled
     by `ditherStrength`.
4. **Upscale** by `pixelScale` with **nearest-neighbor** so the big pixels stay crisp.

## Components (new files)

- `Model/PixelBuffer.swift` — row-major `[RGBColor]` grid with `(x, y)` subscripts. The engine's
  image type; platform image ↔ buffer conversion is the app's job (M2).
- `Pipeline/Downscaler.swift` — box-average downscale by integer factor.
- `Pipeline/NearestNeighborScaler.swift` — nearest-neighbor upscale by integer factor.
- `Palette/PaletteExtractor.swift` — median-cut: recursively split color boxes along their longest
  channel axis at the median until `colorCount` boxes, average each → palette.
- `Dither/ErrorDiffusionKernel.swift` — the Floyd–Steinberg and Atkinson neighbor weights.
- `Dither/Ditherer.swift` — quantize + dither for all four modes. Error diffusion runs in a float
  working buffer so error can go negative / overshoot, then clamps back to 8-bit.
- `Pipeline/PixelArtPipeline.swift` — orchestrates the four steps from `PixelBuffer` + `PixelArtSettings`.

## Testing (deterministic)

- **PixelBuffer** — subscript round-trips; init rejects a mismatched pixel count.
- **Downscaler** — a 2×2-block image averages to the known mean; `factor 1` is identity.
- **NearestNeighborScaler** — `factor 2` replicates each pixel into a 2×2; `factor 1` is identity.
- **PaletteExtractor** — a two-color image median-cuts back to those two colors; respects `colorCount`;
  empty input → empty palette.
- **Ditherer** — every output pixel is a palette color (all modes); a solid image snaps uniformly; a
  mid-gray with a black/white palette under error diffusion produces *both* colors.
- **PixelArtPipeline** — output dimensions are the downscaled size × `pixelScale`; every output pixel
  is in the resolved palette; same settings → identical output (determinism).

## Notes / known simplifications (to revisit)

- Ordered dither uses a fixed Bayer perturbation scaled by strength — simple and visibly correct for
  an arbitrary palette; a palette-density-aware spread is a later refinement.
- Buffer is RGB (opaque). Alpha (for sprites/transparency) is a future addition.
- Color distance is RGB-Euclidean (good enough; a perceptual metric can slot in behind `nearest`).

## Done when

`swift build && swift test` is green with the new suites, and `PixelArtPipeline.render` turns a
`PixelBuffer` into palette-locked, dithered, pixel-scaled output deterministically.
