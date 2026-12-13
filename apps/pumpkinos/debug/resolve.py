#!/usr/bin/env python3
"""Turn a file written by crashtrace.so into function names (run inside the Workshop).
usage: resolve.py crashtrace.txt DIR_WITH_UNSTRIPPED_LIBS_AND_BINARY...
The stack is scanned, not unwound: it also shows left-overs of earlier calls, so trust pc and lr most."""
import os
import subprocess
import sys

maps, stack, regs = [], [], {}
in_maps = False
for line in open(sys.argv[1], errors="replace"):
    parts = line.split()
    if not parts:
        continue
    if parts[0] == "maps":
        in_maps = True
    elif parts[0] == "stack":
        stack.append(int(parts[1], 16))
    elif in_maps and "-" in parts[0]:
        low, high = (int(x, 16) for x in parts[0].split("-"))
        if "x" in parts[1] and len(parts) > 5:
            maps.append((low, high, int(parts[2], 16), parts[5]))
    elif len(parts) == 2:
        regs[parts[0]] = int(parts[1], 16)


def where(address):
    for low, high, offset, name in maps:
        if low <= address < high:
            base = os.path.basename(name)
            relative = address - low + offset
            for directory in sys.argv[2:]:
                path = os.path.join(directory, base)
                if os.path.exists(path):
                    out = subprocess.check_output(["arm-linux-gnueabi-addr2line", "-f", "-C", "-e", path, "0x%x" % relative], text=True)
                    function, source = out.split("\n")[:2]
                    return "%-32s %s %s" % (function, base, source.split("/src/")[-1])
            return "%-32s %s+0x%x" % ("?", base, relative)
    return None


print("signal %d, fault address 0x%x" % (regs.get("signal", 0), regs.get("fault", 0)))
for register in ("pc", "lr"):
    print("%s  %s" % (register, where(regs.get(register, 0)) or hex(regs.get(register, 0))))
print("stack:")
last = None
for address in stack:
    found = where(address)
    if found and found != last:
        print("  " + found)
        last = found
