#!/bin/bash
# Cross-build tcpdump for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/tcpdump build).
# Output: /project/build/out/tcpdump-$VERSION/root/opt/tcpdump
set -euo pipefail
VERSION="${VERSION:-4.99.5}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/tcpdump-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="tcpdump-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://www.tcpdump.org/release/$f"
echo "8c75856e00addeeadf70dad67c9ff3dd368536b2b8563abf6854d7c764cd3adb  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/tcpdump-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/tcpdump-$VERSION"
export MAEMO_DEPS="$PROJ/build/deps/libpcap-1.9.1"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
PKG_CONFIG_LIBDIR="$PROJ/build/deps/libpcap-1.9.1/lib/pkgconfig" ./configure $HOSTS --prefix=/opt/tcpdump --without-crypto --disable-smb > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
arm-linux-gnueabi-strip "$OUT/root/opt/tcpdump/bin/tcpdump"
echo "== Check"
BIN="$OUT/root/opt/tcpdump/bin/tcpdump"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
