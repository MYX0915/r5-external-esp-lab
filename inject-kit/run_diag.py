"""run_diag.py -- why do only some candidate blocks pass the rig profile?

Prints every contiguous valid-matrix run in each scanmat candidate block with
its length, the best shift found, the score, and the resulting heights.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch


def main():
    path = r"C:\ProgramData\sc_scanmat.txt"
    cands = [int(l.split()[0].split("0x")[1], 16)
             for l in open(path, encoding="utf-8", errors="replace")
             if l.startswith("cand=")]
    print(f"{len(cands)} candidates")
    for base in cands:
        lo = max(0, base - F.STEPS * 70)
        blob = read_batch([(lo, F.STEPS * 200)])[0]
        if not blob:
            continue
        n = len(blob) // F.STEPS
        mats = [struct.unpack_from("<12f", blob, i * F.STEPS)
                for i in range(n)]
        valid = [F.is_mat(m) for m in mats]
        i = 0
        while i < n:
            if not valid[i]:
                i += 1
                continue
            j = i
            while j < n and valid[j]:
                j += 1
            if j - i >= 20:
                m = mats[i:i + F.NB]
                if len(m) >= F.NB:
                    s = F.fit_shift(m)
                    z = [x[11] for x in m]
                    print(f"  0x{lo + i * F.STEPS:08X} run={j - i:3d} "
                          f"shift={s}  z0={z[0]:6.1f} z12={z[12]:6.1f} "
                          f"z4={z[4]:6.1f} z27={z[27]:6.1f} z29={z[29]:6.1f}")
                else:
                    print(f"  0x{lo + i * F.STEPS:08X} run={j - i:3d} too short")
            i = j


if __name__ == "__main__":
    main()
