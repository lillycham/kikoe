# kikoe

A fullscreen now-playing screen for macOS, with the colourmush shader
(ported to Metal) as its background.

## Build

```sh
git submodule update --init       # mediaremote-adapter, pinned
nix develop -c scripts/build-adapter.sh
nix develop -c xcodegen generate   # writes Kikoe.xcodeproj from project.yml
xcodebuild -project Kikoe.xcodeproj -scheme Kikoe -derivedDataPath build build
open build/Build/Products/Debug/Kikoe.app
```

Swift, Metal and xcodebuild come from the system Xcode. Nix only supplies xcodegen.

## Test

```sh
swift test --package-path Packages/KikoeCore
```

## Layout

- `Sources/Kikoe/`: the app: SwiftUI shell and `Mush.metal`, a stitchable port of the colourmush shader.
- `Packages/KikoeCore/`: pure code with no UI: pixels, OKLab, palette extraction, palette fades.
