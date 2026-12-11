#!/bin/bash
# Cross-build arp-scan for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/arp-scan build).
# Output: /project/build/out/arp-scan-$VERSION/root/opt/arp-scan
set -euo pipefail
VERSION="${VERSION:-1.10.0}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/arp-scan-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="arp-scan-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://github.com/royhills/arp-scan/releases/download/$VERSION/$f"
echo "a078fe8711ecbb8b99121c3d8be26ae7e7f339f11010ef61318be4f33394d012  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/arp-scan-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/arp-scan-$VERSION"
export MAEMO_DEPS="$PROJ/build/deps/libpcap-1.9.1"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
./configure $HOSTS --prefix=/opt/arp-scan --without-libcap > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
arm-linux-gnueabi-strip "$OUT/root/opt/arp-scan/bin/arp-scan"
echo "== Check"
BIN="$OUT/root/opt/arp-scan/bin/arp-scan"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
