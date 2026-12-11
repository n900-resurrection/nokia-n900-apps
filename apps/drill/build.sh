#!/bin/bash
# Cross-build drill for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/drill build).
# Output: /project/build/out/drill-$VERSION/root/opt/drill
set -euo pipefail
VERSION="${VERSION:-1.8.4}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/drill-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="ldns-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://nlnetlabs.nl/downloads/ldns/$f"
echo "838b907594baaff1cd767e95466a7745998ae64bc74be038dccc62e2de2e4247  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/ldns-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/ldns-$VERSION"
export MAEMO_DEPS="$PROJ/build/deps/openssl-3.5.9"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
./configure $HOSTS --prefix=/opt/drill --disable-shared --with-drill --with-ssl="$PROJ/build/deps/openssl-3.5.9" --disable-dane-verify LIBS="-ldl -lpthread" > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
arm-linux-gnueabi-strip "$OUT/root/opt/drill/bin/drill"
echo "== Check"
BIN="$OUT/root/opt/drill/bin/drill"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
