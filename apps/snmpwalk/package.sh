#!/bin/bash
# Package the net-snmp client tools as a .deb for Maemo 5: make -C apps/snmpwalk deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=snmpwalk
VERSION="${VERSION:-5.9.4}"
OUT="$PROJ/build/out/$PKG-$VERSION"
SRC="$PROJ/build/src/net-snmp-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
[ -x "$OUT/root/opt/snmpwalk/bin/snmpwalk" ] || { echo "Missing build output in $OUT, run build.sh first (make build)"; exit 1; }

rm -rf "$STAGE"; mkdir -p "$STAGE/usr/bin"
cp -a "$OUT/root/." "$STAGE/"
for c in snmpwalk snmpget snmpbulkwalk; do ln -s "../../opt/$PKG/bin/$c" "$STAGE/usr/bin/$c"; done
mkdir -p "$STAGE/opt/$PKG/share/doc/$PKG"
install -m 644 "$SRC/COPYING" "$STAGE/opt/$PKG/share/doc/$PKG/LICENSE"

SECTION=user/network
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="snmpwalk"
SHORT_DESC="net-snmp $VERSION client tools: snmpwalk, snmpget, snmpbulkwalk"
LONG_DESC="Read the counters and settings of managed switches, routers and printers over SNMP v1, v2c and v3, with the standard MIB files. Client tools only, nothing listens.
Example: snmpwalk -v2c -c public ADDRESS system
Use it only on networks you manage or are allowed to test.
Upstream: http://www.net-snmp.org"
MAINTAINER="elPytel (build of upstream net-snmp by the Net-SNMP developers)"
debpack_build
