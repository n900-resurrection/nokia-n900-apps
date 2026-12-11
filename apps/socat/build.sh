#!/bin/bash
# Cross-build socat for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/socat build).
# Output: /project/build/out/socat-$VERSION/root/opt/socat
set -euo pipefail
VERSION="${VERSION:-1.8.0.3}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/socat-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="socat-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "http://www.dest-unreach.org/socat/download/$f"
echo "a9f9eb6cfb9aa6b1b4b8fe260edbac3f2c743f294db1e362b932eb3feca37ba4  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/socat-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/socat-$VERSION"
export MAEMO_DEPS="$PROJ/build/deps/openssl-3.5.9"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
./configure $HOSTS --prefix=/opt/socat --disable-libwrap --disable-readline --enable-openssl-base="$PROJ/build/deps/openssl-3.5.9" LIBS="-ldl -lpthread" > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
arm-linux-gnueabi-strip "$OUT/root/opt/socat/bin/socat"
echo "== Check"
BIN="$OUT/root/opt/socat/bin/socat"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
