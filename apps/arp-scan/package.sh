#!/bin/bash
# Package the built arp-scan as a .deb for Maemo 5: make -C apps/arp-scan deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=arp-scan
VERSION="${VERSION:-1.10.0}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/arp-scan-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/arp-scan/bin/arp-scan" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/arp-scan/bin/arp-scan" "$STAGE/usr/bin/arp-scan"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/COPYING" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="arp-scan"
SHORT_DESC="arp-scan $VERSION: find the devices of the local network"
LONG_DESC="arp-scan asks every address of the local network by ARP and lists who answers, with the maker of the network card. Needs root: arp-scan -I wlan0 --localnet
Use it only on networks you manage or are allowed to test.
Upstream: https://github.com/royhills/arp-scan"
MAINTAINER="elPytel (build of upstream arp-scan by Roy Hills)"
debpack_build
