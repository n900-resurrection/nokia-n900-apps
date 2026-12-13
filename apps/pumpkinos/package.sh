#!/bin/bash
# Package the built PumpkinOS as a .deb for Maemo 5: make -C apps/pumpkinos deb
# Output: /project/build/deb/pumpkinos_<VERSION>-<REV>_armel.deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=pumpkinos
VERSION="${VERSION:-0.1.0}"
OUT="$PROJ/build/out/$PKG-$VERSION"
STAGE="$PROJ/build/deb/stage-$PKG"
HERE="$PROJ/apps/pumpkinos"
[ -x "$OUT/pumpkin" ] || { echo "Missing $OUT/pumpkin, run: make -C apps/pumpkinos build"; exit 1; }

rm -rf "$STAGE"
mkdir -p "$STAGE/opt/$PKG/bin" "$STAGE/opt/$PKG/script" "$STAGE/opt/$PKG/app_install" "$STAGE/opt/$PKG/share/doc/$PKG" \
    "$STAGE/usr/bin" "$STAGE/usr/share/applications/hildon" "$STAGE/DEBIAN"
install -m 755 "$OUT/pumpkin" "$STAGE/opt/$PKG/pumpkin"
install -m 644 "$OUT/bin/"*.so "$STAGE/opt/$PKG/bin/"
install -m 644 "$OUT/script/"*.lua "$STAGE/opt/$PKG/script/"
install -m 644 "$OUT/app_install/"*.prc "$STAGE/opt/$PKG/app_install/"
install -m 644 "$OUT/portrait.py" "$STAGE/opt/$PKG/portrait.py"
install -m 755 "$HERE/pumpkinos.sh" "$STAGE/opt/$PKG/pumpkinos.sh"
ln -s "../../opt/$PKG/pumpkinos.sh" "$STAGE/usr/bin/$PKG"
install -m 644 "$HERE/README.md" "$OUT/LICENSE" "$STAGE/opt/$PKG/share/doc/$PKG/"
for sz in 48 64; do
    mkdir -p "$STAGE/usr/share/icons/hicolor/${sz}x${sz}/apps"
    convert "$HERE/icon.png" -resize "${sz}x${sz}" "$STAGE/usr/share/icons/hicolor/${sz}x${sz}/apps/$PKG.png"
done
cat > "$STAGE/usr/share/applications/hildon/$PKG.desktop" <<'EOT'
[Desktop Entry]
Encoding=UTF-8
Version=1.0
Type=Application
Name=PumpkinOS
Icon=pumpkinos
Exec=/usr/bin/pumpkinos
X-Osso-Type=application/x-executable
EOT
DEBPACK_ICON="$HERE/icon.png"

SECTION=user/utilities
DEPENDS="libc6 (>= 2.5), libsdl2 (>= 2.30.11), python-gtk2"
DISPLAY_NAME="PumpkinOS"
SHORT_DESC="PumpkinOS: run Palm OS applications (experimental)"
LONG_DESC="An open source re-implementation of Palm OS (no ROM needed), in portrait with the Graffiti area. Put .prc and .pdb files into
MyDocs/palm, they are installed at the next start. Ctrl+H or the house icon returns to the Launcher.
Experimental: it sometimes crashes and not every application runs.
Source: https://github.com/n900-resurrection/PumpkinOS (branch n900), GPL v3."
MAINTAINER="elPytel (build of PumpkinOS by migueletto)"
debpack_build
