#!/bin/bash
# Package the built tcpdump as a .deb for Maemo 5: make -C apps/tcpdump deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=tcpdump
VERSION="${VERSION:-4.99.5}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/tcpdump-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/tcpdump/bin/tcpdump" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/tcpdump/bin/tcpdump" "$STAGE/usr/bin/tcpdump"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/LICENSE" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="tcpdump"
SHORT_DESC="tcpdump $VERSION: capture and read network packets"
LONG_DESC="tcpdump with a current libpcap built in: shows the packets of an interface and saves them as .pcap files that Wireshark opens. Capturing needs root.
Use it only on networks you manage or are allowed to test.
Upstream: https://www.tcpdump.org"
MAINTAINER="elPytel (build of upstream tcpdump by the Tcpdump Group)"
debpack_build
