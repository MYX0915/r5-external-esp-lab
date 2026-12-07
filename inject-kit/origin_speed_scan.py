"""origin_speed_scan.py -- find the position field that updates fastest.

+0x978 tracks the dummy but only changes ~1 Hz, which is why the box lags a
full step behind. Scan 0x900..0xB00 and rank offsets by how often their float
triple changes: the per-frame origin will win by a large margin.
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

BASE = 0x900
SPAN = 0x200          # 0x900 .. 0xB00
SAMPLES = 60
DT = 0.03


def dummy_list():
    out = []
    for line in open(r"C:\ProgramData\sc_findteam.txt", encoding="utf-8",
                     errors="replace"):
        if "hp=100" in line and "inst=0x" in line:
            out.append(int(line.split("inst=0x")[1].split()[0], 16))
    return out


def main():
    insts = dummy_list()[:4]
    if not insts:
        print("no dummies")
        return
    print("sampling", [hex(i) for i in insts])

    hist = {o: 0 for o in range(BASE, BASE + SPAN - 12, 4)}
    prev = {o: {} for o in hist}
    good = {o: 0 for o in hist}

    for _ in range(SAMPLES):
        res = read_batch([(i + BASE, SPAN) for i in insts], timeout=0.6,
                         tries=1)
        for inst, blob in zip(insts, res):
            if not blob or len(blob) < SPAN:
                continue
            for o in hist:
                x = struct.unpack_from("<f", blob, o - BASE)[0]
                y = struct.unpack_from("<f", blob, o - BASE + 4)[0]
                z = struct.unpack_from("<f", blob, o - BASE + 8)[0]
                if not (-20000 < x < 20000 and -20000 < y < 20000 and
                        -5000 < z < 5000):
                    continue
                good[o] += 1
                p = prev[o].get(inst)
                if p and (abs(x - p[0]) + abs(y - p[1]) + abs(z - p[2])) > 0.01:
                    hist[o] += 1
                prev[o][inst] = (x, y, z)
        time.sleep(DT)

    rank = sorted(hist.items(), key=lambda kv: -kv[1])[:10]
    print(f"\n{'offset':>8} {'changes':>8} {'valid reads':>12}  sample")
    for o, c in rank:
        sample = next(iter(prev[o].values()), None)
        s = (f"({sample[0]:.0f},{sample[1]:.0f},{sample[2]:.0f})"
             if sample else "-")
        print(f"  +0x{o:04X} {c:8d} {good[o]:12d}  {s}")


if __name__ == "__main__":
    main()
