#!/bin/bash
# Package the built socat as a .deb for Maemo 5: make -C apps/socat deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=socat
VERSION="${VERSION:-1.8.0.3}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/socat-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/socat/bin/socat" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/socat/bin/socat" "$STAGE/usr/bin/socat"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/COPYING" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="socat"
SHORT_DESC="socat $VERSION: connect two data streams (TCP, UDP, TLS, serial, files)"
LONG_DESC="socat relays between almost any two things: TCP and UDP ports, TLS (OpenSSL 3), Unix sockets, serial lines, files and programs.
Use it only on networks you manage or are allowed to test.
Upstream: http://www.dest-unreach.org/socat/"
MAINTAINER="elPytel (build of upstream socat by Gerhard Rieger)"
debpack_build
