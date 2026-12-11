TEST_NAME=iperf3
need_pkg iperf3
ok in-path sh -c 'command -v iperf3'
ok no-missing-libs sh -c '! ldd /opt/iperf3/bin/iperf3 2>&1 | grep -q "not found"'
contains version "iperf 3.19.1" sh -c 'iperf3 --version 2>&1'
# server and client on the loopback, one second
ok loopback sh -c 'iperf3 -s -1 -p 5299 -B 127.0.0.1 >/dev/null 2>&1 & sleep 1; iperf3 -c 127.0.0.1 -p 5299 -t 1 | grep -q receiver'
summary
