TEST_NAME=mtr
need_pkg mtr
ok in-path sh -c 'command -v mtr'
ok no-missing-libs sh -c '! ldd /opt/mtr/sbin/mtr 2>&1 | grep -q "not found"'
contains version "mtr 0.96" sh -c 'mtr --version 2>&1'
ok packet-setuid sh -c 'test -u /opt/mtr/sbin/mtr-packet'
contains report-as-user "127.0.0.1" su user -c 'mtr -r -n -c 2 127.0.0.1'
summary
