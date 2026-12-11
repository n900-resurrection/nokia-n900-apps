#!/bin/bash
# Cross-build libpcap (static) for Maemo 5. Run INSIDE the Workshop (make -C apps/libpcap build).
# Why: the phone has libpcap 1.1.1 from 2010 and the SDK has no headers for it. NOT 1.10 or newer: those require memory-mapped capture, and the kernel of
# the phone is built without CONFIG_PACKET_MMAP ("Kernel doesn't support memory-mapped capture"); 1.9 still falls back to recvfrom().
set -euo pipefail
VERSION="${VERSION:-1.9.1}"
PROJ=/project
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
PREFIX="$PROJ/build/deps/libpcap-$VERSION"

mkdir -p "$DL" "$SRCDIR"
f="libpcap-$VERSION.tar.gz"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://www.tcpdump.org/release/$f"
echo "635237637c5b619bcceba91900666b64d56ecb7be63f298f601ec786ce087094  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/libpcap-$VERSION" "$PREFIX"
tar -C "$SRCDIR" -xzf "$DL/$f"
cd "$SRCDIR/libpcap-$VERSION"
# NETLINK_GENERIC (16) is not in the 2.6.28 headers of the SDK
log="$PROJ/build/libpcap-build.log"
# plain Linux capture (AF_PACKET, kernel 2.6.28); no USB, Bluetooth, D-Bus, RDMA or netlink
./configure --host=arm-linux-gnueabi --build="$(gcc -dumpmachine)" --prefix="$PREFIX" --disable-shared \
    --with-pcap=linux --without-libnl --disable-usb --disable-bluetooth --disable-dbus --disable-rdma \
    CC="$PROJ/scripts/maemo-gcc" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib \
    CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h -DNETLINK_GENERIC=16" > "$log" 2>&1 || { tail -30 "$log"; exit 1; }
make -j"$(nproc)" >> "$log" 2>&1 || { grep -E 'error|Error' "$log" | head -20; tail -15 "$log"; exit 1; }
make install >> "$log" 2>&1 || { tail -20 "$log"; exit 1; }
echo "libpcap $VERSION in $PREFIX: $(ls -l "$PREFIX/lib/libpcap.a" | awk '{print $5}') bytes"
