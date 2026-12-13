#!/bin/bash
# Cross-build PumpkinOS for the N900. Run INSIDE the Workshop (make -C apps/pumpkinos build).
# Source: the branch n900 of our fork of https://github.com/migueletto/PumpkinOS (GPL v3), the build itself is n900/build.sh there.
# The package version is ours, upstream has no releases; the commit below decides what is built.
# Output: /project/build/out/pumpkinos-$VERSION/
set -euo pipefail
ROOT=/project
VERSION="${VERSION:-0.1.0}"
COMMIT=d137fdb4b282b453bb66659455d5288a3115f220
SHA256=dab55cb57d9b3dd9af96f4ca841ada3fa72ecf0d807e16c8750f9c342d24eb35
PROJ="$ROOT"; SR="$ROOT/sysroot"
. "$ROOT/apps/sdl2/sdl2-env.sh"
DL="$ROOT/build/downloads/pumpkinos"; mkdir -p "$DL"
TAR="$DL/PumpkinOS-$COMMIT.tar.gz"
[ -s "$TAR" ] || curl -fL --retry 3 -o "$TAR" "https://github.com/n900-resurrection/PumpkinOS/archive/$COMMIT.tar.gz"
echo "$SHA256  $TAR" | sha256sum -c - >/dev/null || { echo "$TAR has an unexpected SHA-256: $(sha256sum "$TAR")"; exit 1; }
W="$ROOT/build/pumpkinos-$VERSION-src"; OUT="$ROOT/build/out/pumpkinos-$VERSION"
rm -rf "$W" "$OUT"; mkdir -p "$W" "$OUT/bin" "$OUT/script" "$OUT/app_install"
tar -xzf "$TAR" -C "$W" --strip-components=1
CC="$ROOT/scripts/maemo-gcc" SDLROOT="$SDLROOT" "$W/n900/build.sh"
cp "$W/pumpkin" "$OUT/"
cp "$W/bin/"*.so "$OUT/bin/"
cp "$W/script/pumpkin_n900.lua" "$W/script/pumpkin_n900_portrait.lua" "$OUT/script/"
cp "$W/vfs/app_install/"*.prc "$OUT/app_install/"
cp "$W/n900/portrait.py" "$W/LICENSE" "$OUT/"
arm-linux-gnueabi-strip "$OUT/pumpkin" "$OUT/bin/"*.so
echo "glibc: $(arm-linux-gnueabi-objdump -T "$OUT/pumpkin" "$OUT/bin/"*.so | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1)"
du -sh "$OUT"
