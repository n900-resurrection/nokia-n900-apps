#!/bin/bash
# Cross-build the client tools of net-snmp for Maemo 5 (armel, glibc 2.5): only snmpwalk, snmpget, snmpbulkwalk and the standard MIB files. No agent.
# Run INSIDE the Workshop (make -C apps/snmpwalk build).
set -euo pipefail
VERSION="${VERSION:-5.9.4}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/snmpwalk-$VERSION"
SSL="$PROJ/build/deps/openssl-3.5.9"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="net-snmp-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://downloads.sourceforge.net/project/net-snmp/net-snmp/$VERSION/$f"
echo "8b4de01391e74e3c7014beb43961a2d6d6fa03acc34280b9585f4930745b0544  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/net-snmp-$VERSION" "$OUT"
tar -C "$SRCDIR" -xzf "$DL/$f"
mkdir -p "$OUT/root/opt/snmpwalk/bin"
cd "$SRCDIR/net-snmp-$VERSION"
# The probes of configure rebuild LIBS and link only one of the static libraries; linker scripts make each of them bring what it needs.
SHIM="$OUT/openssl"
mkdir -p "$SHIM/lib"
cp -r "$SSL/include" "$SHIM/include"
echo "GROUP ( $SSL/lib/libssl.a $SSL/lib/libcrypto.a -ldl -lpthread )" > "$SHIM/lib/libssl.a"
echo "GROUP ( $SSL/lib/libcrypto.a -ldl -lpthread )" > "$SHIM/lib/libcrypto.a"
export MAEMO_DEPS="$SHIM"
export CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h"
./configure --host=arm-linux-gnueabi --build="$(gcc -dumpmachine)" --prefix=/opt/snmpwalk \
    --with-defaults --disable-agent --disable-manuals --disable-scripts --disable-embedded-perl --without-perl-modules \
    --disable-shared --without-rpm --without-pcre --with-openssl="$SHIM" --with-endianness=little --with-persistent-directory=/tmp/snmp > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
make -j1 > "$OUT/make.log" 2>&1 || { grep -E 'error:|Error [0-9]|undefined reference' "$OUT/make.log" | head -20; tail -10 "$OUT/make.log"; exit 1; }
make -C mibs mibsinstall DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
for b in snmpwalk snmpget snmpbulkwalk; do
    ./libtool --mode=install install -m 755 "apps/$b" "$OUT/root/opt/snmpwalk/bin/$b" >> "$OUT/make.log" 2>&1
    arm-linux-gnueabi-strip "$OUT/root/opt/snmpwalk/bin/$b"
    echo -n "$b: highest glibc symbol "; arm-linux-gnueabi-objdump -T "$OUT/root/opt/snmpwalk/bin/$b" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
done
du -sh "$OUT/root/opt/snmpwalk"
