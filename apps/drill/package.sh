#!/bin/bash
# Package the built drill as a .deb for Maemo 5: make -C apps/drill deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=drill
VERSION="${VERSION:-1.8.4}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/ldns-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/drill/bin/drill" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
rm -rf "$STAGE/opt/$PKG/include" "$STAGE/opt/$PKG/lib" "$STAGE/opt/$PKG/share/man"
ln -s "../../opt/drill/bin/drill" "$STAGE/usr/bin/drill"
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/LICENSE" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="drill"
SHORT_DESC="drill $VERSION: DNS queries like dig (from ldns)"
LONG_DESC="drill asks a DNS server and shows the whole answer, with DNSSEC (-D) and tracing from the root (-T). A small replacement for dig.
Use it only on networks you manage or are allowed to test.
Upstream: https://nlnetlabs.nl/projects/ldns/"
MAINTAINER="elPytel (build of upstream drill by NLnet Labs)"
debpack_build
