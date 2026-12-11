TEST_NAME=snmpwalk
need_pkg snmpwalk
ok in-path sh -c 'command -v snmpwalk && command -v snmpget && command -v snmpbulkwalk'
ok no-missing-libs sh -c '! ldd /opt/snmpwalk/bin/snmpwalk 2>&1 | grep -q "not found"'
contains version "NET-SNMP version: 5.9.4" sh -c 'snmpwalk -V 2>&1'
# nobody listens on that port of the loopback: the request is built and sent, and the timeout is reported
contains timeout "Timeout" sh -c 'snmpget -v2c -c public -t 1 -r 0 127.0.0.1:5295 .1.3.6.1.2.1.1.1.0 2>&1; true'
contains mib-names "Timeout" sh -c 'snmpget -v2c -c public -t 1 -r 0 127.0.0.1:5295 SNMPv2-MIB::sysDescr.0 2>&1; true'
summary
