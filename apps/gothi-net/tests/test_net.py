import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import net  # noqa: E402

# made-up devices and addresses
ARP = ("10.1.2.20\t02:00:00:00:00:14\t(Unknown: locally administered)\n"
       "10.1.2.1\t00:11:22:33:44:55\tExample Router Maker Incorporated\n"
       "10.1.2.20\t02:00:00:00:00:14\t(Unknown: locally administered)\n")
MTR = """Start: 2026-01-01T00:00:00+0100
HOST: phone                       Loss%   Snt   Last   Avg  Best  Wrst StDev
  1.|-- 10.1.2.1                   0.0%     5    2.1   2.4   2.0   3.1   0.4
  2.|-- ???                       100.0     5    0.0   0.0   0.0   0.0   0.0
  3.|-- 203.0.113.9               20.0%     5   11.0  12.6  10.9  15.0   1.5
"""


class Who(unittest.TestCase):
    def test_one_line_per_device_in_address_order(self):
        self.assertEqual(net.who_lines(net.parse_who(ARP)), ["2 devices", ".1 Example Router Mak", ".20 private MAC"])

    def test_the_command_is_exactly_the_one_of_the_sudo_rule(self):
        calls = []
        net.who(lambda cmd, t: calls.append(cmd) or (0, ARP, ""))
        self.assertEqual(calls[0], ["sudo", "/opt/arp-scan/bin/arp-scan", "-I", "wlan0", "--localnet", "--plain"])

    def test_error(self):
        self.assertEqual(net.who(lambda c, t: (1, "", "x\nsudo: a password is required\n")), (1, ["sudo: a password is required"]))


class Targets(unittest.TestCase):
    def test_options_and_shell_text_are_refused(self):
        for bad in ("", "  ", "-c", "--help", "a b", "x;reboot", "$(id)", "a" * 80):
            self.assertIsNone(net.target(bad), bad)
        for good in ("10.1.2.1", "host.lan", "fe80::1", " example.org "):
            self.assertEqual(net.target(good), good.strip())

    def test_nothing_runs_without_a_target(self):
        def never(cmd, t):
            raise AssertionError(cmd)
        self.assertEqual(net.speed("-s", never)[0], 2)
        self.assertEqual(net.route("", never)[0], 2)


class Results(unittest.TestCase):
    def test_speed(self):
        out = json.dumps({"end": {"sum_sent": {"bits_per_second": 21400000}, "sum_received": {"bits_per_second": 20900000}}})
        self.assertEqual(net.speed("10.1.2.5", lambda c, t: (0, out, ""))[1], ["10.1.2.5", "up 21.4 Mbit/s", "received 20.9 Mbit/s"])
        refused = json.dumps({"error": "unable to connect to server: Connection refused"})
        code, lines = net.speed("10.1.2.5", lambda c, t: (1, refused, ""))
        self.assertEqual((code, lines[1]), (1, "unable to connect to server: Connection refused"))

    def test_route(self):
        self.assertEqual(net.route("203.0.113.9", lambda c, t: (0, MTR.replace("100.0     5", "100.0%    5"), ""))[1],
                         ["1 10.1.2.1 0% 2ms", "2 ???", "3 203.0.113.9 20% 13ms"])
        self.assertEqual(net.route("x", lambda c, t: (1, "", "mtr: Failed to resolve host"))[1], ["mtr: Failed to resolve host"])


if __name__ == "__main__":
    unittest.main()
