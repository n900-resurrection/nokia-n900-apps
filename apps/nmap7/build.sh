#!/bin/bash
# Cross-build nmap 7 for Maemo 5 (armel, glibc 2.5). Run INSIDE the Workshop (make -C apps/nmap7 build).
# Our libpcap 1.9.1 on purpose: the one bundled with nmap is 1.10, which needs memory-mapped capture that the kernel of the phone lacks.
set -euo pipefail
VERSION="${VERSION:-7.98}"
PROJ=/project
SR="$PROJ/sysroot"
DL="$PROJ/build/downloads"
SRCDIR="$PROJ/build/src"
OUT="$PROJ/build/out/nmap7-$VERSION"
PCAP="$PROJ/build/deps/libpcap-1.9.1"
SSL="$PROJ/build/deps/openssl-3.5.9"
ZLIB="$PROJ/build/deps/zlib-1.3.2"

[ -d "$SR/usr/include" ] || { echo "Missing sysroot, run: make sysroot"; exit 1; }
mkdir -p "$DL" "$SRCDIR"
f="nmap-$VERSION.tar.bz2"
[ -s "$DL/$f" ] || curl -fL --retry 3 -o "$DL/$f" "https://nmap.org/dist/$f"
echo "ce847313eaae9e5c9f21708e42d2ab7b56c7e0eb8803729a3092f58886d897e6  $DL/$f" | sha256sum -c -
rm -rf "$SRCDIR/nmap-$VERSION" "$OUT"
tar -C "$SRCDIR" -xjf "$DL/$f"
mkdir -p "$OUT/root"
cd "$SRCDIR/nmap-$VERSION"
export MAEMO_DEPS="$PCAP:$SSL:$ZLIB"
export CC="$PROJ/scripts/maemo-gcc" CXX="$PROJ/scripts/maemo-g++" AR=arm-linux-gnueabi-ar RANLIB=arm-linux-gnueabi-ranlib
export CFLAGS="-Os -D_GNU_SOURCE -include $PROJ/scripts/maemo-compat.h" CXXFLAGS="-Os -D_GNU_SOURCE" LIBS="-ldl -lpthread"
./configure --host=arm-linux-gnueabi --build="$(gcc -dumpmachine)" --prefix=/opt/nmap7 \
    --without-zenmap --without-ndiff --without-libssh2 --with-openssl="$SSL" --with-libpcap="$PCAP" --with-libz="$ZLIB" \
    --with-libpcre=included --with-liblua=included --with-libdnet=included --with-liblinear=included \
    > "$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log"; exit 1; }
grep -q "Using included libpcap\|using the included libpcap" "$OUT/configure.log" && { echo "configure took the bundled libpcap"; exit 1; }
make -j"$(nproc)" > "$OUT/make.log" 2>&1 || { grep -E 'error:|Error [0-9]|undefined reference' "$OUT/make.log" | head -20; tail -10 "$OUT/make.log"; exit 1; }
make install DESTDIR="$OUT/root" >> "$OUT/make.log" 2>&1 || { tail -20 "$OUT/make.log"; exit 1; }
for b in nmap ncat nping; do arm-linux-gnueabi-strip "$OUT/root/opt/nmap7/bin/$b"; done
echo "== Check"
for b in nmap ncat nping; do
    echo -n "$b: highest glibc symbol "; arm-linux-gnueabi-objdump -T "$OUT/root/opt/nmap7/bin/$b" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1
done
du -sh "$OUT/root/opt/nmap7"
