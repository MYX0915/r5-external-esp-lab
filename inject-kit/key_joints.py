"""key_joints.py -- extract a stick-figure joint set from the bone point cloud.

MST over all bones produces messy short chains because hands and feet contain
dozens of near-duplicate joints. A stick figure only needs the trunk and the
limb extremities, so the joints are picked by their geometric position in the
cloud instead:

    head   highest bone
    neck   ~90% of the height, near the body axis
    chest  ~75% of the height, near the axis
    pelvis ~50% of the height, near the axis
    hands  the two bones furthest out on X
    feet   lowest bones, left and right
    knees  ~25% of the height, left and right
    elbows midway between shoulder and hand

That yields 14 joints and 13 edges, which is all a stick figure needs.
"""

import math
import struct
import sys


def pick_axis_pt(pts, zlo, zhi, cx, cy):
    """bone within a height band that is closest to the vertical axis"""
    band = [p for p in pts if zlo <= p[2] <= zhi]
    if not band:
        band = pts
    return min(band, key=lambda p: (p[0]-cx)**2 + (p[1]-cy)**2)


def side_pt(pts, zlo, zhi, sign):
    """bone within a height band, furthest out on the rotated X axis"""
    band = [p for p in pts if zlo <= p[2] <= zhi]
    if not band:
        band = pts
    return max(band, key=lambda p: sign * p[0])


def extract(pts):
    zs = [p[2] for p in pts]
    zmin, zmax = min(zs), max(zs)
    H = zmax - zmin
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)

    def band(a, b):
        return (zmin + H*a, zmin + H*b)

    head = max(pts, key=lambda p: p[2])
    neck = pick_axis_pt(pts, *band(0.80, 0.95), cx, cy)
    chest = pick_axis_pt(pts, *band(0.65, 0.80), cx, cy)
    pelvis = pick_axis_pt(pts, *band(0.40, 0.60), cx, cy)

    hands = [side_pt(pts, *band(0.30, 0.80), -1),
             side_pt(pts, *band(0.30, 0.80), +1)]

    feet = []
    low = [p for p in pts if p[2] <= zmin + H*0.15]
    if low:
        feet = [min(low, key=lambda p: p[0]),
                max(low, key=lambda p: p[0])]

    knees = [side_pt(pts, *band(0.15, 0.35), -1),
             side_pt(pts, *band(0.15, 0.35), +1)]

    joints = {
        "head": head, "neck": neck, "chest": chest, "pelvis": pelvis,
        "l_hand": hands[0], "r_hand": hands[1],
        "l_foot": feet[0] if feet else pelvis,
        "r_foot": feet[1] if feet else pelvis,
        "l_knee": knees[0], "r_knee": knees[1],
        "l_elbow": ((chest[0]+hands[0][0])/2, (chest[1]+hands[0][1])/2,
                    (chest[2]+hands[0][2])/2),
        "r_elbow": ((chest[0]+hands[1][0])/2, (chest[1]+hands[1][1])/2,
                    (chest[2]+hands[1][2])/2),
        "l_hip": ((pelvis[0]-abs(pelvis[0]-knees[0][0])*0.5), pelvis[1],
                  pelvis[2]),
        "r_hip": ((pelvis[0]+abs(knees[1][0]-pelvis[0])*0.5), pelvis[1],
                  pelvis[2]),
    }
    edges = [
        ("head", "neck"), ("neck", "chest"), ("chest", "pelvis"),
        ("neck", "l_elbow"), ("l_elbow", "l_hand"),
        ("neck", "r_elbow"), ("r_elbow", "r_hand"),
        ("pelvis", "l_hip"), ("l_hip", "l_knee"), ("l_knee", "l_foot"),
        ("pelvis", "r_hip"), ("r_hip", "r_knee"), ("r_knee", "r_foot"),
    ]
    return joints, edges


def main():
    sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
    from probe_bones import read_batch
    addr = int(sys.argv[1], 16)
    blob = read_batch([(addr, 0x30*140)])[0]
    if not blob:
        print("unreadable")
        return
    pts = []
    for k in range(len(blob)//0x30):
        f = struct.unpack_from("<12f", blob, k*0x30)
        t = (f[3], f[7], f[11])
        if all(x == x and abs(x) < 1e5 for x in t):
            pts.append(t)
    uniq = []
    for p in pts:
        if all(math.dist(p, q) > 1.5 for q in uniq):
            uniq.append(p)
    print(f"  {len(pts)} bones -> {len(uniq)} unique")
    joints, edges = extract(uniq)
    for k, v in joints.items():
        print(f"  {k:8s} ({v[0]:8.1f},{v[1]:8.1f},{v[2]:8.1f})")
    print(f"  {len(edges)} edges")
    with open(r"obj\stick_edges.txt", "w") as f:
        for k, v in joints.items():
            f.write(f"J {k} {v[0]} {v[1]} {v[2]}\n")
        for a, b in edges:
            f.write(f"E {a} {b}\n")


if __name__ == "__main__":
    main()
