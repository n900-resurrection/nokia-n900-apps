#!/bin/bash
# Package netinfo as a .deb for Maemo 5: make -C apps/netinfo deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"
PY_CONTENT_MTIME=1      # the date of every .py depends on its content: a stale .pyc is never used after an upgrade (see scripts/debpack.sh)

PKG=netinfo
VERSION="${VERSION:-0.1.0}"
HERE="$PROJ/apps/netinfo"
STAGE="$PROJ/build/deb/stage-$PKG"

rm -rf "$STAGE"
mkdir -p "$STAGE/opt/netinfo" "$STAGE/usr/bin" "$STAGE/opt/gothi/modules/netinfo"
install -m 755 "$HERE/netinfo" "$STAGE/opt/netinfo/netinfo"
install -m 644 "$HERE/module.json" "$STAGE/opt/gothi/modules/netinfo/module.json"
ln -s ../../opt/netinfo/netinfo "$STAGE/usr/bin/netinfo"

SECTION=user/network
DEPENDS="python3.11"
DISPLAY_NAME="netinfo"
SHORT_DESC="The network of the phone on one screen: addresses, gateway, DNS, Wi-Fi signal, public address"
LONG_DESC="netinfo prints the addresses of the interfaces, the gateway, the DNS servers of the network, the Wi-Fi network with its channel and signal, and with --public the address under which the internet sees you (it asks https://api.ipify.org for it; without --public nothing leaves the phone). The Wi-Fi key is never shown.
In gothi it appears as the module Network info, which also asks for the public address."
debpack_build
