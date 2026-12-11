TEST_NAME=iftop
need_pkg iftop
ok in-path sh -c 'command -v iftop'
ok no-missing-libs sh -c '! ldd /opt/iftop/sbin/iftop 2>&1 | grep -q "not found"'
contains version "interface" sh -c 'iftop -h 2>&1'
summary
