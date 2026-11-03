# TODO

## Palette (feat/palette, Lilly)

Suggested order: each step only needs the ones above it.

- [ ] `smoothstep`, then `PaletteFade` (PaletteFade.swift): warm-up, no dependencies
- [ ] `rgbToOklab`, `oklabToRgb`, `chroma` (OKLab.swift)
- [ ] `SeededGenerator.next` (SeededGenerator.swift)
- [ ] `kmeans` (KMeans.swift)
- [ ] `score`, `palette(from:)` (Palette.swift)

Run: `swift test --package-path Packages/KikoeCore` (add `--filter PaletteFadeTests` for one suite).

## Later

- [ ] Wire `PaletteFade` into `MushView` in place of the fixed demo palette
- [ ] Now-playing source: mediaremote-adapter on macOS
- [ ] Track info and controls over the mush
- [ ] Hide the cursor when idle in fullscreen
- [ ] Linux (omoide): MPRIS, following playerctld
