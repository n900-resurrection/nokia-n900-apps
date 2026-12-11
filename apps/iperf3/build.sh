#!/bin/bash
# Cross-build iperf3 for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/iperf3 build).
# Output: /project/build/out/iperf3-$VERSION/root/opt/iperf3
set -euo pipefail
VERSION="${VERSION:-3.19.1}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/iperf3-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="iperf-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://github.com/esnet/iperf/releases/download/$VERSION/$f"
echo "dc63f89ec581ea99f8b558d8eb35109de06383010db5a1906c208a562ba0c270  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/iperf-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/iperf-$VERSION"
export MAEMO_DEPS="$PROJ/build/deps/openssl-3.5.9"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
# glibc 2.5 has no htobe64/be64toh
export CFLAGS="$CFLAGS -include $PROJ/scripts/maemo-endian.h"
./configure $HOSTS --prefix=/opt/iperf3 --disable-shared --without-sctp --with-openssl="$PROJ/build/deps/openssl-3.5.9" LIBS="-ldl -lpthread" > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
arm-linux-gnueabi-strip "$OUT/root/opt/iperf3/bin/iperf3"
echo "== Check"
BIN="$OUT/root/opt/iperf3/bin/iperf3"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
