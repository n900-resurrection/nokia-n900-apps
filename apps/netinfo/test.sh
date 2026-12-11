TEST_NAME=netinfo
need_pkg netinfo
ok in-path sh -c 'command -v netinfo'
contains version "netinfo 0.1.0" sh -c 'netinfo --version'
contains address "wlan0" su user -c 'netinfo'
contains gateway "gateway" su user -c 'netinfo'
ok no-public-address-unasked sh -c '! netinfo | grep -q "^public"'
ok wifi-key-never-shown sh -c '! netinfo | grep -qi -E "key|encryption"'
ok module-manifest test -f /opt/gothi/modules/netinfo/module.json
contains gothi-module "Network info" sh -c 'PYTHONPATH=/opt/gothi/lib python3 -W ignore -m gothi --modules'
summary
