"""find_origin_offset.py -- find the field that actually tracks a moving entity.

The driver currently reads the entity origin at +0x376C, but the published
positions barely change (1.5-5 Hz) while the model moves, so that field is a
stale copy. Sample a window around it at 20 Hz and rank every 4-byte offset by
how much its float triple varies: the live origin is the one that moves.
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

BASE = 0x3600
SPAN = 0x600          # 0x3600 .. 0x3C00
SAMPLES = 40
DT = 0.05


def main():
    # 取 findteam 里的假人列表
    insts = []
    try:
        for line in open(r"C:\ProgramData\sc_findteam.txt", encoding="utf-8",
                         errors="replace"):
            if "hp=100" in line and "inst=0x" in line:
                insts.append(int(line.split("inst=0x")[1].split()[0], 16))
    except OSError:
        pass
    if not insts:
        print("no dummy list; run findteam first")
        return
    print("entities:", [hex(i) for i in insts])

    data = {i: [] for i in insts}
    for s in range(SAMPLES):
        res = read_batch([(i + BASE, SPAN) for i in insts], timeout=0.6,
                         tries=1)
        for inst, blob in zip(insts, res):
            data[inst].append(blob if blob else b"")
        time.sleep(DT)

    for inst in insts:
        blobs = data[inst]
        n = min(len(b) for b in blobs)
        best = []
        for off in range(0, n - 12, 4):
            vals = []
            ok = True
            for b in blobs:
                x = struct.unpack_from("<f", b, off)[0]
                y = struct.unpack_from("<f", b, off + 4)[0]
                z = struct.unpack_from("<f", b, off + 8)[0]
                if not (-20000 < x < 20000 and -20000 < y < 20000 and
                        -5000 < z < 5000):
                    ok = False
                    break
                vals.append((x, y, z))
            if not ok or len(vals) < 10:
                continue
            sp = 0.0
            for a, b in zip(vals, vals[1:]):
                sp += abs(b[0] - a[0]) + abs(b[1] - a[1]) + abs(b[2] - a[2])
            if sp > 0.5:
                best.append((sp, BASE + off, vals[0], vals[-1]))
        best.sort(reverse=True)
        print(f"\nentity 0x{inst:X}: top moving offsets")
        for sp, off, v0, v1 in best[:6]:
            print(f"  +0x{off:04X} travel={sp:8.1f} "
                  f"from=({v0[0]:.1f},{v0[1]:.1f},{v0[2]:.1f}) "
                  f"to=({v1[0]:.1f},{v1[1]:.1f},{v1[2]:.1f})")
        if not best:
            print("  (nothing varied - this entity was not moving)")


if __name__ == "__main__":
    main()
