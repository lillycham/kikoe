#!/usr/bin/env bash
# Builds MediaRemoteAdapter.framework from the pinned submodule into build/adapter.
# Run inside the dev shell: nix develop -c scripts/build-adapter.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/vendor/mediaremote-adapter"
out="$root/build/adapter"

if [[ ! -f "$src/CMakeLists.txt" ]]; then
  echo "build-adapter: submodule missing; run: git submodule update --init" >&2
  exit 1
fi

cmake -S "$src" -B "$out" -DCMAKE_BUILD_TYPE=Release
cmake --build "$out" --target MediaRemoteAdapter MediaRemoteAdapterTestClient

echo "built: $out/MediaRemoteAdapter.framework"
