TEST_NAME=gothi-net
need_pkg gothi-net
modules() { PYTHONPATH=/opt/gothi/lib python3 -W ignore -m gothi --modules; }
contains module-who "Who is on the net" modules
contains module-speed "Speed test (iperf3)" modules
contains module-route "Route (mtr)" modules
contains no-module-errors "0 failed" modules
ok sudo-rule grep -q -- "arp-scan -I wlan0 --localnet --plain" /etc/sudoers.d/gothi-net.sudoers
# the real scan, as the normal user through the rule (passive for the others: ARP requests on the own network)
contains who-as-user "devices" su user -c '/opt/python3/bin/python3 /opt/gothi-net/net.py who'
ok sudo-nothing-else sh -c '! echo | su user -c "sudo /opt/arp-scan/bin/arp-scan --version" >/dev/null 2>&1'
contains route-loopback "127.0.0.1" su user -c 'GOTHI_INPUT=127.0.0.1 /opt/python3/bin/python3 /opt/gothi-net/net.py route'
contains speed-loopback "Mbit/s" sh -c 'iperf3 -s -1 -p 5201 -B 127.0.0.1 >/dev/null 2>&1 & sleep 1; su user -c "GOTHI_INPUT=127.0.0.1 /opt/python3/bin/python3 /opt/gothi-net/net.py speed"'
summary
