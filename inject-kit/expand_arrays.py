"""expand_arrays.py -- enumerate every bone array inside each scanmat candidate.

scanmat reports the start of a run of orthonormal matrices, so two adjacent
per-entity arrays merge into one long run and only one address is reported.
This script slides a 70-matrix window along each candidate's neighbourhood and
keeps every offset that looks like a complete character skeleton (feet at z~0,
head 55..70, sensible lateral span), together with the yaw baked into it.
"""

import ctypes
import math
import struct
import sys

import numpy as np

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
STEPS = 0x30
NB = 46
SPAN = 0x6000


def yaw_of(f):
    return math.degrees(math.atan2(f[6], f[4])) % 360.0


def eval_window(mats):
    t0 = np.array([mats[0][3], mats[0][7], mats[0][11]])
    if abs(t0[2]) > 2.0 or math.hypot(t0[0], t0[1]) > 3.0:
        return None
    t = np.array([[f[3], f[7], f[11]] for f in mats[:NB]])
    z = t[:, 2]
    zmax = z.max()
    # feet: lowest bone of the first 46 entries
    fz = z.min()
    if not (55 <= zmax <= 72):
        return None
    if abs(fz) > 4:
        return None
    body = t[(z > 10) & (z < 60)]
    if len(body) < 20:
        return None
    if np.ptp(body[:, 0]) > 40 or np.ptp(body[:, 1]) > 40:
        return None
    return dict(zmax=zmax, fz=fz, yaw=yaw_of(mats[11]))


def main():
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    yaws = {}
    for e in ents:
        if e["name"].startswith("npc"):
            q = read_batch([(e["inst"] + 0x390, 12)])[0]
            if q:
                yaws[e["inst"]] = struct.unpack("<3f", q)[1]
    print("entity yaws:", sorted(round(v, 1) for v in yaws.values()))

    path = r"C:\ProgramData\sc_scanmat.txt"
    cands = [int(l.split()[0].split("0x")[1], 16)
             for l in open(path, encoding="utf-8", errors="replace")
             if l.startswith("cand=")]

    found = []
    for base in cands:
        blob = read_batch([(base - 0xCF0, SPAN + 0xCF0)])[0]
        if not blob:
            continue
        nwin = (len(blob) - STEPS * NB) // STEPS
        for k in range(nwin):
            mats = [struct.unpack_from("<12f", blob, (k + i) * STEPS)
                    for i in range(NB)]
            ok = all(0.85 < np.linalg.norm(m[0:3]) < 1.15 and
                     0.85 < np.linalg.norm(m[4:7]) < 1.15 for m in mats)
            if not ok:
                continue
            r = eval_window(mats)
            if not r:
                continue
            addr = base - 0xCF0 + k * STEPS
            found.append((addr, r))

    # dedupe: same skeleton detected at overlapping windows -> keep the one
    # whose feet sit exactly on z=0 and whose head is highest
    found.sort(key=lambda x: (x[0]))
    uniq = []
    for a, r in found:
        if uniq and a - uniq[-1][0] < STEPS * NB:
            prev = uniq[-1]
            better = (abs(r["fz"]) + abs(63 - r["zmax"])) < (
                abs(prev[1]["fz"]) + abs(63 - prev[1]["zmax"]))
            if better:
                uniq[-1] = (a, r)
            continue
        uniq.append((a, r))

    print(f"\n{len(uniq)} skeletons inside candidates:")
    for a, r in uniq:
        match = ""
        for inst, y in yaws.items():
            d = abs((r["yaw"] - y + 180) % 360 - 180)
            if d < 8:
                match = f"  -> entity 0x{inst:X} (yaw {y:.1f}, d={d:.1f})"
                break
        print(f"  0x{a:08X}  yaw={r['yaw']:6.1f}  head={r['zmax']:5.1f}  "
              f"feet={r['fz']:5.2f}{match}")


if __name__ == "__main__":
    main()
