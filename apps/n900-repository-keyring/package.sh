#!/bin/bash
# Package n900-repository-keyring as a .deb for Maemo 5: make -C apps/n900-repository-keyring deb
set -euo pipefail
PROJ=/project
. "$PROJ/scripts/debpack.sh"

PKG=n900-repository-keyring
VERSION="${VERSION:-2026.12}"
HERE="$PROJ/apps/$PKG"
STAGE="$PROJ/build/deb/stage-$PKG"
KEYID=$(cat "$HERE/n900-repository.keyid")

rm -rf "$STAGE"
mkdir -p "$STAGE/usr/share/keyrings" "$STAGE/DEBIAN"
install -m 644 "$HERE/n900-repository.gpg" "$STAGE/usr/share/keyrings/n900-repository.gpg"
cat > "$STAGE/DEBIAN/postinst" <<'EOT'
#!/bin/sh
set -e
[ "$1" = configure ] && apt-key add /usr/share/keyrings/n900-repository.gpg >/dev/null
exit 0
EOT
cat > "$STAGE/DEBIAN/postrm" <<EOT
#!/bin/sh
if [ "\$1" = remove ] || [ "\$1" = purge ]; then
    apt-key del $KEYID >/dev/null 2>&1 || true
fi
exit 0
EOT
chmod 755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/postrm"

SECTION=user/system
DEPENDS="libc6 (>= 2.5)"
DISPLAY_NAME="N900 repository key"
SHORT_DESC="The signing key of the N900 Resurrection apt repository"
LONG_DESC="Adds the public key $KEYID of the N900 Resurrection repository to apt, so that apt can check the signature of its package lists and installs without --force-yes.
Removing the package removes the key."
debpack_build
