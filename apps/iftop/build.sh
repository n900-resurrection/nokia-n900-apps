#!/bin/bash
# Cross-build iftop for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/iftop build).
# Output: /project/build/out/iftop-$VERSION/root/opt/iftop
set -euo pipefail
VERSION="${VERSION:-1.0pre4}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/iftop-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="iftop-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://www.ex-parrot.com/~pdw/iftop/download/$f"
echo "f733eeea371a7577f8fe353d86dd88d16f5b2a2e702bd96f5ffb2c197d9b4f97  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/iftop-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/iftop-$VERSION"
export MAEMO_DEPS="$PROJ/build/deps/libpcap-1.9.1"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
# old code with tentative definitions in headers (gcc 10 made -fno-common the default)
export CFLAGS="$CFLAGS -fcommon"
./configure $HOSTS --prefix=/opt/iftop > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
arm-linux-gnueabi-strip "$OUT/root/opt/iftop/sbin/iftop"
echo "== Check"
BIN="$OUT/root/opt/iftop/sbin/iftop"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
