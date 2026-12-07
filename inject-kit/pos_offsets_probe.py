"""pos_offsets_probe.py -- which candidate carries the LIVE origin?

ReadEntPos tries 0x978 / 0x7830 / 0x376C. Sample all three per dummy at 30 Hz
and report how many times each one changes: the live one tracks the moving
model, the stale ones stay put.
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

OFFS = (0x978, 0x7830, 0x376C)
SAMPLES = 90
DT = 0.033


def main():
    insts = []
    try:
        for line in open(r"C:\ProgramData\sc_findteam.txt", encoding="utf-8",
                         errors="replace"):
            if "hp=100" in line and "inst=0x" in line:
                insts.append(int(line.split("inst=0x")[1].split()[0], 16))
    except OSError:
        pass
    if not insts:
        print("no dummies; run findteam 97 first")
        return
    print("dummies:", [hex(i) for i in insts])

    seq = {i: {o: [] for o in OFFS} for i in insts}
    for _ in range(SAMPLES):
        ops = [(i + o, 12) for i in insts for o in OFFS]
        res = read_batch(ops, timeout=0.5, tries=1)
        k = 0
        for i in insts:
            for o in OFFS:
                blob = res[k] if k < len(res) else None
                k += 1
                if blob and len(blob) >= 12:
                    seq[i][o].append(struct.unpack("<3f", blob))
                else:
                    seq[i][o].append(None)
        time.sleep(DT)

    print(f"\n{'dummy':>12} {'offset':>8} {'changes':>8}  first -> last")
    for i in insts:
        for o in OFFS:
            vals = [v for v in seq[i][o] if v]
            if len(vals) < 5:
                print(f"{i:#012x}  +0x{o:04X}   unreadable")
                continue
            ch = sum(1 for a, b in zip(vals, vals[1:])
                     if a and b and (abs(b[0]-a[0]) + abs(b[1]-a[1]) +
                                     abs(b[2]-a[2])) > 0.01)
            v0, v1 = vals[0], vals[-1]
            print(f"{i:#012x}  +0x{o:04X}  {ch:8d}  "
                  f"({v0[0]:.0f},{v0[1]:.0f},{v0[2]:.0f}) -> "
                  f"({v1[0]:.0f},{v1[1]:.0f},{v1[2]:.0f})")


if __name__ == "__main__":
    main()
