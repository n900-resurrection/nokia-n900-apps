#!/bin/bash
# Package the built iperf3 as a .deb for Maemo 5: make -C apps/iperf3 deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=iperf3
VERSION="${VERSION:-3.19.1}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/iperf-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/iperf3/bin/iperf3" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/iperf3/bin/iperf3" "$STAGE/usr/bin/iperf3"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/LICENSE" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="iperf3"
SHORT_DESC="iperf3 $VERSION: measure the real throughput between two machines"
LONG_DESC="iperf3 measures TCP and UDP throughput: run 'iperf3 -s' on one machine and 'iperf3 -c ADDRESS' on the other (-R for the other direction).
Use it only on networks you manage or are allowed to test.
Upstream: https://software.es.net/iperf/"
MAINTAINER="elPytel (build of upstream iperf3 by ESnet)"
debpack_build
