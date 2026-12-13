TEST_NAME=pumpkinos
need_pkg pumpkinos
ok binary sh -c 'test -x /usr/bin/pumpkinos'
ok desktop sh -c 'grep -q "Exec=/usr/bin/pumpkinos" /usr/share/applications/hildon/pumpkinos.desktop'
ok icon sh -c 'test -s /usr/share/icons/hicolor/64x64/apps/pumpkinos.png'
ok libs sh -c 'for f in /opt/pumpkinos/pumpkin /opt/pumpkinos/bin/*.so; do LD_LIBRARY_PATH=/opt/pumpkinos/bin:/opt/sdl2/lib ldd $f | grep "not found" && exit 1; done; true'
ok not-as-root sh -c '! /usr/bin/pumpkinos >/dev/null 2>&1'
# starts in the X session of the user and is still alive after 20 s; the process is the one started here
t runs-20s alive sh -c 'pidof pumpkin >/dev/null && { echo busy; exit; }; su user -c "/usr/bin/pumpkinos >/dev/null 2>&1 &"; sleep 20; p=$(pidof pumpkin) && { echo alive; kill $p; sleep 3; kill -9 $p 2>/dev/null; true; }'
summary
