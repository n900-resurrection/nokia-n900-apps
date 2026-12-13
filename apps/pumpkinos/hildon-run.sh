# Name: PumpkinOS
# PumpkinOS in the emulator (scripts/hildon-run.sh), from the build in build/out (make -C apps/pumpkinos build).
# The data directory build/emu-pumpkinos stands for ~/.pumpkinos of the phone; delete it for a fresh start.
# Portrait layout needs a 480x800 screen: start "Xvfb :98 -screen 0 480x800x24" and use DESKTOP=0 XDISPLAY=:98.
PUMPKIN_OUT=$(ls -d "$PROJ"/build/out/pumpkinos-* 2>/dev/null | sort -V | tail -1)
[ -x "$PUMPKIN_OUT/pumpkin" ] || { echo "no build of PumpkinOS: make -C apps/pumpkinos build"; exit 1; }
PUMPKIN_DATA="$PROJ/build/emu-pumpkinos"
if [ ! -d "$PUMPKIN_DATA" ]; then
    mkdir -p "$PUMPKIN_DATA/vfs/app_card/PALM/Programs" "$PUMPKIN_DATA/vfs/app_install" "$PUMPKIN_DATA/vfs/app_storage"
    cp "$PUMPKIN_OUT"/app_install/*.prc "$PUMPKIN_DATA/vfs/app_install/"
fi
for l in bin script pumpkin; do ln -sfn "$PUMPKIN_OUT/$l" "$PUMPKIN_DATA/$l"; done
cd "$PUMPKIN_DATA" || exit 1
PUMPKIN_SDL=${PUMPKIN_SDL:-$(ls -d "$PROJ"/build/out/sdl2-2.*/root/opt/sdl2/lib | tail -1)}
export LD_LIBRARY_PATH="./bin:$PUMPKIN_SDL"
RUN_SCRIPT=./pumpkin
set -- -s libscriptlua ./script/pumpkin_n900_portrait.lua
