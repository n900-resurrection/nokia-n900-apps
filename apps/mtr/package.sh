#!/bin/bash
# Package the built mtr as a .deb for Maemo 5: make -C apps/mtr deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=mtr
VERSION="${VERSION:-0.96}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/mtr-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/mtr/sbin/mtr" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/mtr/sbin/mtr" "$STAGE/usr/bin/mtr"
ln -s "../../opt/mtr/sbin/mtr-packet" "$STAGE/usr/bin/mtr-packet"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/COPYING" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5), libncurses5 (>= 5.7)"
DISPLAY_NAME="mtr"
SHORT_DESC="mtr $VERSION: traceroute and ping in one"
LONG_DESC="mtr shows every hop on the way to a host with its loss and latency, continuously. mtr-packet is installed setuid root (as ping is), so the normal user can run mtr.
Use it only on networks you manage or are allowed to test.
Upstream: https://github.com/traviscross/mtr"
MAINTAINER="elPytel (build of upstream mtr by the mtr authors)"
debpack_build
