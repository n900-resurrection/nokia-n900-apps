#!/opt/python3/bin/python3
"""The commands behind the network modules of gothi (package gothi-net): short output for its small screen.

    net.py who      the devices of the local network (arp-scan, through the narrow sudo rule of the package)
    net.py speed    TCP throughput to an iperf3 server; its address comes in GOTHI_INPUT (typed in gothi)
    net.py route    the hops to a host (mtr); the host comes in GOTHI_INPUT

Only for networks you manage or are allowed to test."""
import json
import os
import re
import subprocess
import sys

ARP_SCAN = ["/opt/arp-scan/bin/arp-scan", "-I", "wlan0", "--localnet", "--plain"]        # exactly the command of the sudo rule
HOST = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._:-]{0,63}$")                                 # a name or an address, never an option


def run(cmd, timeout):
    try:
        p = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired:
        return 124, "", "no answer in %d s" % timeout
    except OSError as e:
        return 127, "", str(e)
    return p.returncode, p.stdout, p.stderr


def target(text):
    text = (text or "").strip()
    return text if HOST.match(text) else None


def error_line(err):
    lines = [x.strip() for x in err.splitlines() if x.strip()]
    return lines[-1] if lines else "failed"


def parse_who(out):
    """`arp-scan --plain`: address, MAC, maker, separated by tabs. One line per address (a device may answer twice), sorted by address."""
    seen = {}
    for line in out.splitlines():
        f = line.split("\t")
        if len(f) >= 3 and re.match(r"^\d+(\.\d+){3}$", f[0]):
            seen.setdefault(f[0], (f[1], f[2]))
    return sorted(seen.items(), key=lambda kv: [int(n) for n in kv[0].split(".")])


def who_lines(devices):
    lines = ["%d devices" % len(devices)]
    for ip, (mac, maker) in devices:
        name = "private MAC" if "locally administered" in maker else maker.strip("()")
        lines.append(".%s %s" % (ip.rsplit(".", 1)[1], name[:18]))
    return lines


def speed_lines(data):
    """The JSON of `iperf3 -c ... -J` -> what was sent and received."""
    if data.get("error"):
        return [data["error"]]
    end = data.get("end", {})
    out = []
    for label, key in (("up", "sum_sent"), ("received", "sum_received")):
        bits = end.get(key, {}).get("bits_per_second")
        if bits is not None:
            out.append("%s %.1f Mbit/s" % (label, bits / 1e6))
    return out or ["no result"]


def route_lines(out):
    """`mtr -r -n` -> "hop address loss% average ms"."""
    lines = []
    for line in out.splitlines():
        m = re.match(r"\s*(\d+)\.\|--\s+(\S+)\s+([\d.]+)%\s+\d+\s+[\d.]+\s+([\d.]+)", line)
        if m:
            hop, host, loss, avg = m.groups()
            lines.append("%s %s %d%% %dms" % (hop, host, round(float(loss)), round(float(avg))) if host != "???" else "%s ???" % hop)
    return lines


def who(runner=run):
    code, out, err = runner(["sudo"] + ARP_SCAN, 60)
    if code != 0:
        return code, [error_line(err)]
    return 0, who_lines(parse_who(out))


def speed(text, runner=run):
    host = target(text)
    if not host:
        return 2, ["type the address of", "a running iperf3 -s"]
    code, out, err = runner(["iperf3", "-c", host, "-t", "5", "-J", "--connect-timeout", "5000"], 40)
    try:
        lines = speed_lines(json.loads(out))
    except ValueError:
        return code or 1, [error_line(err)]
    return code, [host] + lines


def route(text, runner=run):
    host = target(text)
    if not host:
        return 2, ["type a name or an", "address"]
    code, out, err = runner(["mtr", "-r", "-n", "-c", "5", host], 60)
    lines = route_lines(out)
    return (0, lines) if code == 0 and lines else (code or 1, [error_line(err)])


def main(argv):
    typed = os.environ.get("GOTHI_INPUT", "")
    actions = {"who": who, "speed": lambda: speed(typed), "route": lambda: route(typed)}
    if len(argv) != 1 or argv[0] not in actions:
        print("usage: net.py who|speed|route")
        return 2
    code, lines = actions[argv[0]]()
    print("\n".join(lines))
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
