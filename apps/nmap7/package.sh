#!/bin/bash
# Package nmap 7 as a .deb for Maemo 5: make -C apps/nmap7 deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=nmap7
VERSION="${VERSION:-7.98}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/nmap-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/nmap7/bin/nmap" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
# translated manual pages and the uninstaller are not needed on the phone
rm -rf "$STAGE/opt/$PKG/share/man" "$STAGE/opt/$PKG/bin/uninstall_ndiff"
for c in nmap ncat nping; do ln -s "../../opt/$PKG/bin/$c" "$STAGE/usr/bin/${c}7"; done
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/LICENSE" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="nmap 7"
SHORT_DESC="nmap $VERSION: network and port scanner (nmap7, ncat7, nping7)"
LONG_DESC="A current nmap with its scripts, service detection and TLS (OpenSSL 3), installed next to the nmap 5.50 of the phone: the commands are nmap7, ncat7 and nping7.
Raw scans need root. Use it only on networks you manage or are allowed to test.
Upstream: https://nmap.org"
MAINTAINER="elPytel (build of upstream nmap by the Nmap project)"
debpack_build
