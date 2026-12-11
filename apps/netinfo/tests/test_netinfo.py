import importlib.machinery
import importlib.util
import os
import shutil
import tempfile
import unittest

PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "netinfo")
loader = importlib.machinery.SourceFileLoader("netinfo_cli", PATH)
spec = importlib.util.spec_from_loader("netinfo_cli", loader)
ni = importlib.util.module_from_spec(spec)
loader.exec_module(ni)

# made-up network
IP = """1: lo: <LOOPBACK,UP> mtu 16436 qdisc noqueue
    inet 127.0.0.1/8 scope host lo
3: wlan0: <BROADCAST,MULTICAST,UP> mtu 1500 qdisc pfifo_fast
    link/ether 02:00:00:00:00:01 brd ff:ff:ff:ff:ff:ff
    inet 10.1.2.3/24 brd 10.1.2.255 scope global wlan0
"""
ROUTE = """Iface\tDestination\tGateway\tFlags\tRefCnt\tUse\tMetric\tMask\tMTU\tWindow\tIRTT
wlan0\t0002010A\t00000000\t0001\t0\t0\t0\t00FFFFFF\t0\t0\t0
wlan0\t00000000\t0102010A\t0003\t0\t0\t0\t00000000\t0\t0\t0
"""
IWCONFIG = '''wlan0     IEEE 802.11bg  ESSID:"Example Net"
          Mode:Managed  Frequency:2.437 GHz  Access Point: 02:00:00:00:00:02
          Bit Rate=54 Mb/s   Tx-Power=20 dBm
          Encryption key:AAAA-BBBB-CCCC [2]   Security mode:open
          Link Quality=89/100  Signal level:-37 dBm  Noise level=-86 dBm
'''


class Parsing(unittest.TestCase):
    def test_addresses_without_the_loopback(self):
        self.assertEqual(ni.parse_addresses(IP), [("wlan0", "10.1.2.3/24")])

    def test_default_gateway(self):
        self.assertEqual(ni.parse_gateway(ROUTE), ("10.1.2.1", "wlan0"))
        self.assertIsNone(ni.parse_gateway(ROUTE.splitlines()[0] + "\n"))
        self.assertIsNone(ni.parse_gateway(""))

    def test_wifi_without_the_key(self):
        w = ni.parse_wifi(IWCONFIG)
        self.assertEqual((w["network"], w["channel"], w["signal"], w["quality"], w["rate"]), ("Example Net", 6, "-37", "89/100", "54 Mb/s"))
        self.assertNotIn("AAAA", " ".join(str(v) for v in w.values()))
        self.assertEqual(ni.parse_wifi('wlan0  ESSID:""'), {})

    def test_dns_of_the_interface_before_the_local_resolver(self):
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d)
        os.makedirs(d + "/var/run")
        os.makedirs(d + "/etc")
        with open(d + "/etc/resolv.conf", "w") as f:
            f.write("nameserver 127.0.0.1\n")
        self.assertEqual(ni.dns_servers("wlan0", d), ["127.0.0.1"])
        with open(d + "/var/run/resolv.conf.wlan0", "w") as f:
            f.write("domain home\nnameserver 10.1.2.1\n")
        self.assertEqual(ni.dns_servers("wlan0", d), ["10.1.2.1"])


class Report(unittest.TestCase):
    def test_full_and_public_only_when_asked(self):
        lines = ni.report(ni.parse_addresses(IP), ni.parse_gateway(ROUTE), ["10.1.2.1"], ni.parse_wifi(IWCONFIG))
        self.assertEqual(lines[:4], ["wlan0 10.1.2.3/24", "gateway 10.1.2.1", "dns 10.1.2.1", "wifi Example Net"])
        self.assertIn("  ch 6, -37 dBm", lines)
        self.assertFalse(any(line.startswith("public") for line in lines))
        self.assertEqual(ni.report([], None, [], {}, public="203.0.113.7"), ["no network", "public 203.0.113.7"])
        self.assertEqual(ni.report([], None, [], {}, public=None)[-1], "public not reachable")


if __name__ == "__main__":
    unittest.main()
