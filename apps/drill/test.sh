TEST_NAME=drill
need_pkg drill
ok in-path sh -c 'command -v drill'
ok no-missing-libs sh -c '! ldd /opt/drill/bin/drill 2>&1 | grep -q "not found"'
contains version "drill version 1.8.4" sh -c 'drill -v 2>&1'
# a query to a name server that is not there: the packet is built and the error is reported (no network needed)
contains no-server "error" sh -c 'drill -p 5297 example.org @127.0.0.1 2>&1; true'
summary
