TEST_NAME=socat
need_pkg socat
ok in-path sh -c 'command -v socat'
ok no-missing-libs sh -c '! ldd /opt/socat/bin/socat 2>&1 | grep -q "not found"'
contains version "socat version 1.8.0.3" sh -c 'socat -V 2>&1'
contains openssl-built-in "#define WITH_OPENSSL 1" sh -c 'socat -V'
contains tcp-relay "relay-ok" sh -c 'socat TCP-LISTEN:5298,bind=127.0.0.1 SYSTEM:"echo relay-ok" & sleep 1; socat - TCP:127.0.0.1:5298 </dev/null'
summary
