#!/bin/bash
# Cross-build mtr for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/mtr build).
# Output: /project/build/out/mtr-$VERSION/root/opt/mtr
set -euo pipefail
VERSION="${VERSION:-0.96}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/mtr-$VERSION"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="mtr-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://github.com/traviscross/mtr/archive/refs/tags/v$VERSION.tar.gz"
echo "73e6aef3fb6c8b482acb5b5e2b8fa7794045c4f2420276f035ce76c5beae632d  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/mtr-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/mtr-$VERSION"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
HOSTS="--host=arm-linux-gnueabi --build=$(gcc -dumpmachine)"
# the phone has only libncurses5 (no ncursesw)
echo "$VERSION" > .tarball-version
./bootstrap.sh > "$OUT/bootstrap.log" 2>&1 || { tail -20 "$OUT/bootstrap.log"; exit 1; }
ac_cv_search_initscr=-lncurses ./configure $HOSTS --prefix=/opt/mtr --without-gtk --without-jansson --without-ncursesw > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error|Error' "$OUT/make.log" | head -20; tail -15 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
chmod 4755 "$OUT/root/opt/mtr/sbin/mtr-packet"
arm-linux-gnueabi-strip "$OUT/root/opt/mtr/sbin/mtr" "$OUT/root/opt/mtr/sbin/mtr-packet"
echo "== Check"
BIN="$OUT/root/opt/mtr/sbin/mtr"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
BIN="$OUT/root/opt/mtr/sbin/mtr-packet"
file "$BIN" | cut -c1-120
arm-linux-gnueabi-readelf -d "$BIN" | grep NEEDED | tr '\n' ' '; echo
echo -n "Highest glibc symbol: "; arm-linux-gnueabi-objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
