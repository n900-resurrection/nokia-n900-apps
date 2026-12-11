#!/bin/bash
# Package the built iftop as a .deb for Maemo 5: make -C apps/iftop deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=iftop
VERSION="${VERSION:-1.0pre4}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/iftop-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/iftop/sbin/iftop" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/iftop/sbin/iftop" "$STAGE/usr/bin/iftop"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/COPYING" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5), libncurses5 (>= 5.7)"
DISPLAY_NAME="iftop"
SHORT_DESC="iftop $VERSION: who is moving the most data on an interface"
LONG_DESC="iftop shows the connections of an interface sorted by the bandwidth they use, like top for the network. Needs root: iftop -i wlan0
Use it only on networks you manage or are allowed to test.
Upstream: https://www.ex-parrot.com/pdw/iftop/"
MAINTAINER="elPytel (build of upstream iftop by Paul Warren and Chris Lightfoot)"
debpack_build
