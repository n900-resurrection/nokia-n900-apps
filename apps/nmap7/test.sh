TEST_NAME=nmap7
need_pkg nmap7
ok in-path sh -c 'command -v nmap7 && command -v ncat7 && command -v nping7'
ok no-missing-libs sh -c '! ldd /opt/nmap7/bin/nmap 2>&1 | grep -q "not found"'
contains version "Nmap version 7.98" sh -c 'nmap7 --version'
contains openssl "openssl-3" sh -c 'nmap7 --version'
ok stock-nmap-untouched sh -c 'nmap --version | grep -q "5.50"'
# loopback only: a port scan with service detection and a script (the TLS-free sshd of the phone)
contains scan-service "OpenSSH" sh -c 'nmap7 -n -Pn -sV -p 22 127.0.0.1'
contains script-engine "SSH-2.0" sh -c 'nmap7 -n -Pn -p 22 --script banner 127.0.0.1'
contains syn-scan "22/tcp open" sh -c 'nmap7 -n -Pn -sS -p 22 127.0.0.1'
contains ncat "relay-ok" sh -c 'ncat7 -l 127.0.0.1 5296 -c "echo relay-ok" & sleep 2; ncat7 127.0.0.1 5296 </dev/null'
summary
