#!/bin/bash
# Package gothi-net as a .deb for Maemo 5: make -C apps/gothi-net deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"
PY_CONTENT_MTIME=1      # the date of every .py depends on its content: a stale .pyc is never used after an upgrade (see scripts/debpack.sh)

PKG=gothi-net
VERSION="${VERSION:-0.1.0}"
HERE="$PROJ/apps/gothi-net"
STAGE="$PROJ/build/deb/stage-$PKG"

rm -rf "$STAGE"
mkdir -p "$STAGE/opt/gothi-net" "$STAGE/opt/gothi/modules" "$STAGE/DEBIAN"
install -m 755 "$HERE/net.py" "$STAGE/opt/gothi-net/net.py"
cp -r "$HERE/module/." "$STAGE/opt/gothi/modules/"

# arp-scan needs root and gothi runs as the user: a narrow sudo rule for exactly this one command, the way the package gothi does it for iwlist
cat > "$STAGE/DEBIAN/postinst" <<'EOT'
#!/bin/sh
echo "user ALL = NOPASSWD: /opt/arp-scan/bin/arp-scan -I wlan0 --localnet --plain" > /etc/sudoers.d/gothi-net.sudoers
chmod 644 /etc/sudoers.d/gothi-net.sudoers
update-sudoers >/dev/null 2>&1 || true
exit 0
EOT
cat > "$STAGE/DEBIAN/postrm" <<'EOT'
#!/bin/sh
if [ "$1" = remove ] || [ "$1" = purge ]; then
    rm -f /etc/sudoers.d/gothi-net.sudoers
    update-sudoers >/dev/null 2>&1 || true
fi
exit 0
EOT
chmod 755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/postrm"

SECTION=user/utilities
DEPENDS="gothi (>= 0.9.0), python3.11, arp-scan, iperf3, mtr"
DISPLAY_NAME="gothi: network tools"
SHORT_DESC="Modules for gothi: who is on the network, speed test, route"
LONG_DESC="Adds three entries to gothi (restart gothi after the installation): Who is on the net (arp-scan of the Wi-Fi network), Speed test (iperf3 to a machine running iperf3 -s) and Route (mtr).
Installs one narrow sudo rule so that the normal user may run exactly 'arp-scan -I wlan0 --localnet --plain'.
Use it only on networks you manage or are allowed to test."
debpack_build
