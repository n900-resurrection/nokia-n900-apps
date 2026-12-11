TEST_NAME=arp-scan
need_pkg arp-scan
ok in-path sh -c 'command -v arp-scan'
ok no-missing-libs sh -c '! ldd /opt/arp-scan/bin/arp-scan 2>&1 | grep -q "not found"'
contains version "arp-scan 1.10.0" sh -c 'arp-scan --version 2>&1'
ok oui-file sh -c 'test -s /opt/arp-scan/share/arp-scan/ieee-oui.txt'
summary
