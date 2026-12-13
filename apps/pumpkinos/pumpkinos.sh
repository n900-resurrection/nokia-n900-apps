#!/bin/sh
# Start PumpkinOS. It writes into its own directory, so every user gets one in $HOME (not in MyDocs: that is vfat and cannot run the
# libraries PumpkinOS unpacks there). Palm applications put into MyDocs/palm are installed at the start.
# usage: pumpkinos [--landscape]
APP=/opt/pumpkinos
DATA="$HOME/.pumpkinos"
banner() { run-standalone.sh dbus-send --type=method_call --dest=org.freedesktop.Notifications /org/freedesktop/Notifications \
    org.freedesktop.Notifications.SystemNoteInfoprint string:"$1" >/dev/null 2>&1; }

case "$1" in
    "") SCRIPT=pumpkin_n900_portrait.lua ;;
    --landscape) SCRIPT=pumpkin_n900.lua ;;
    *) echo "usage: pumpkinos [--landscape]"; exit 1 ;;
esac
[ "$(id -u)" != 0 ] || { echo "pumpkinos: run it as the user 'user', not as root"; exit 1; }
# two copies do not fit into the memory of the phone
if pidof pumpkin >/dev/null; then banner "PumpkinOS is already running"; echo "pumpkinos: already running"; exit 1; fi

mkdir -p "$DATA/vfs/app_card/PALM/Programs" "$DATA/vfs/app_install" "$DATA/vfs/app_storage" || exit 1
for l in bin script pumpkin; do ln -sfn "$APP/$l" "$DATA/$l"; done
cp "$APP/app_install/"*.prc "$DATA/vfs/app_install/"
for f in "$HOME/MyDocs/palm/"*.[pP][rR][cCbB] "$HOME/MyDocs/palm/"*.[pP][dD][bB]; do
    [ -f "$f" ] && cp "$f" "$DATA/vfs/app_install/"
done

cd "$DATA" || exit 1
export DISPLAY="${DISPLAY:-:0}" LANG="${LANG:-en_US.UTF-8}" LD_LIBRARY_PATH=./bin:/opt/sdl2/lib
if [ "$SCRIPT" = pumpkin_n900_portrait.lua ]; then
    python2.5 "$APP/portrait.py" >/dev/null 2>&1 &
fi
exec ./pumpkin -s libscriptlua "./script/$SCRIPT"
