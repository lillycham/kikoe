# TODO

## Palette (feat/palette, Lilly)

Suggested order: each step only needs the ones above it.

- [x] `smoothstep`, then `PaletteFade` (PaletteFade.swift): warm-up, no dependencies
- [x] `rgbToOklab`, `oklabToRgb`, `chroma` (OKLab.swift)
- [x] `SeededGenerator.next` (SeededGenerator.swift)
- [x] `kmeans` (KMeans.swift)
- [x] `score`, `palette(from:)` (Palette.swift)

Run: `swift test --package-path Packages/KikoeCore` (add `--filter PaletteFadeTests` for one suite).

## Later

- [x] Wire `PaletteFade` into `MushView` (drop an image, or `--args -KikoeDemoFolder <dir>`)
- [x] Now-playing source: mediaremote-adapter on macOS (build it first: `nix develop -c scripts/build-adapter.sh`)
- [x] Track info and controls over the mush (side layout)
- [x] Hide the cursor and controls when idle; space, ← and → as shortcuts
- [ ] Linux (omoide): MPRIS, following playerctld
