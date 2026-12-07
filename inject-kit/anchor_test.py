"""anchor_test.py -- anchor joint indices on the padding boundary instead of the
run start.

Real bones are followed by identity matrices (rotation 1,0,0 / 0,1,0 / 0,0,1
with zero translation). The last real bone therefore has an absolute index
regardless of where the matrix run begins, which makes it a far better anchor
than the run start.

In the verified array the layout relative to the last real bone (index 45) is:
    head -33, neck -34, hip -41,
    l_sho -31, l_elb -29, l_wri -27,
    r_sho -24, r_elb -22, r_wri -20,
    l_thi -18, l_knee -17, l_ank -16,
    r_thi -15, r_knee -14, r_ank -13,
    l_ball -1, r_ball 0
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch

REL = dict(head=-33, neck=-34, hip=-41, l_sho=-31, l_elb=-29, l_wri=-27,
           r_sho=-24, r_elb=-22, r_wri=-20, l_thi=-18, l_knee=-17,
           l_ank=-16, r_thi=-15, r_knee=-14, r_ank=-13)


def is_identity_rot(m):
    return (abs(m[0] - 1.0) < 1e-3 and abs(m[5] - 1.0) < 1e-3 and
            abs(m[10] - 1.0) < 1e-3 and abs(m[1]) < 1e-3 and
            abs(m[2]) < 1e-3 and abs(m[4]) < 1e-3 and abs(m[6]) < 1e-3 and
            abs(m[8]) < 1e-3 and abs(m[9]) < 1e-3)


def main():
    arrays = {}
    for lo, hi in F.SCAN_WINDOWS:
        arrays.update(F.scan_range(lo, hi))
    print(f"{len(arrays)} arrays")
    ok = 0
    for a in sorted(arrays)[:12]:
        blob = read_batch([(a, F.STEPS * 80)])[0]
        if not blob:
            continue
        mats = [struct.unpack_from("<12f", blob, i * F.STEPS)
                for i in range(len(blob) // F.STEPS)]
        # 最后一个非恒等旋转的索引 = 最后一根真骨骼
        last = -1
        for i, m in enumerate(mats):
            if not is_identity_rot(m):
                last = i
        if last < 40:
            print(f"  0x{a:X} last_real={last}  <-- too short")
            continue
        z = lambda k: mats[last + k][11]
        head, lank = z(REL["head"]), z(REL["l_ank"])
        yaw = F.yaw_of(mats, last + REL["head"] if False else 0) if False else None
        f = mats[last + REL["head"]]
        yaw = (180.0 / 3.14159265) * __import__("math").atan2(f[6], f[4]) % 360.0
        good = (40.0 <= head <= 70.0 and -2.0 <= lank <= 12.0)
        ok += 1 if good else 0
        print(f"  0x{a:X} last_real={last:3d} head_z={head:7.2f} "
              f"l_ank_z={lank:7.2f} yaw={yaw:6.1f} {'OK' if good else 'BAD'}")
    print(f"\nanchored sane: {ok}")


if __name__ == "__main__":
    main()
