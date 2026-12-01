#!/usr/bin/env bash
set -euo pipefail
version=$(tr -d '\r\n' < VERSION)
name="terrain_engine-$version-linux-x86_64"
[[ "$(uname -s)" == Linux ]]
[[ "$(uname -m)" == x86_64 ]]
stage="build/release-package/$name"
mkdir -p "$stage/bin" release-assets
cmake -S . -B build/release -DCMAKE_BUILD_TYPE=Release
cmake --build build/release --parallel 2
g++ -std=c++17 -O2 -DNDEBUG standalone/gauss_with_clusters.cpp -o "$stage/bin/terrain_demo"
cp build/release/terrain_app "$stage/bin/"
mkdir -p "$stage/lib" "$stage/include" "$stage/examples"
cp build/release/libterrain_core.a "$stage/lib/"
cp include/*.h "$stage/include/"
printf 'WIDTH=64\nHEIGHT=64\n' > "$stage/examples/config.txt"
printf 'GAUSS 1 32 32 6 6 0\nGENERATE\nBMP_WRITE demo.bmp\n' > "$stage/examples/commands.txt"
printf 'GAUSS 1 32 32 6 6 0\nSCAN\nBMP_WRITE standalone.bmp\n' > "$stage/examples/standalone.txt"
cp VERSION README.md "$stage/"
if [[ -f LICENSE ]]; then cp LICENSE "$stage/"; fi
printf 'Source commit: %s\nPlatform: Linux x86_64\nBuild baseline: Ubuntu 22.04 (glibc 2.35)\n' "$(git rev-parse HEAD)" > "$stage/BUILD-INFO.txt"
tar -czf "release-assets/$name.tar.gz" -C build/release-package "$name"
# Exercise the downloaded archive layout, not an executable left in the build tree.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tar -xzf "release-assets/$name.tar.gz" -C "$work"
(cd "$work/$name" && ./bin/terrain_app examples/commands.txt --config examples/config.txt)
[[ -s "$work/$name/output/demo.bmp" ]]
(cd "$work/$name" && ./bin/terrain_demo examples/standalone.txt --config examples/config.txt)
[[ -s "$work/$name/output/standalone.bmp" ]]
(cd release-assets && sha256sum -- ./*.tar.gz > SHA256SUMS)
