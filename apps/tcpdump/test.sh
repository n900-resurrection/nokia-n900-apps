TEST_NAME=tcpdump
need_pkg tcpdump
ok in-path sh -c 'command -v tcpdump'
ok no-missing-libs sh -c '! ldd /opt/tcpdump/bin/tcpdump 2>&1 | grep -q "not found"'
contains version "tcpdump version 4.99.5" sh -c 'tcpdump --version 2>&1'
ok interfaces sh -c 'tcpdump -D | grep -q lo'
# a real capture on the loopback only: two pings, written to a file and read back
ok capture-and-read sh -c '(sleep 1; ping -c 2 127.0.0.1 >/dev/null) & timeout -t 20 tcpdump -i lo -c 2 -w /tmp/tcpdump-t.pcap icmp 2>/dev/null; tcpdump -r /tmp/tcpdump-t.pcap -n 2>/dev/null | grep -q ICMP; r=$?; rm -f /tmp/tcpdump-t.pcap; exit $r'
summary
