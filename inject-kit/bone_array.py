"""bone_array.py -- find the mstudiobone_t array by locating references to the
bone-name offsets found in the string table."""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

HDR = 0x13D2A0E00

# name offsets observed in the string table
NAME_OFFS = {
    0x1334: "flesh_dummie",
    0x1342: "jx_c_delta",
    0x134E: "jx_c_start",
    0x135A: "jx_c_pov",
    0x1364: "jx_c_camera",
    0x1370: "def_c_hip",
    0x137A: "def_c_spineA",
    0x1388: "def_c_spineB",
}


def main():
    size = 0x20000
    data = read_batch([(HDR, size)])[0]
    if not data:
        print("read failed")
        return
    print(f"read 0x{len(data):X} bytes from 0x{HDR:X}")

    # find every u32 that equals one of the known name offsets
    hits = {}
    for off in range(0, len(data) - 4, 4):
        v = struct.unpack_from("<I", data, off)[0]
        if v in NAME_OFFS:
            hits.setdefault(v, []).append(off)

    print("\nreferences to known name offsets:")
    for v in sorted(hits):
        locs = hits[v]
        print(f"  name@0x{v:04X} {NAME_OFFS[v]:14s} referenced at "
              f"{[hex(x) for x in locs[:6]]}{' ...' if len(locs) > 6 else ''}")

    # a bone array has consecutive entries whose first u32 points to
    # increasing name offsets; look for a run of such references spaced evenly
    all_refs = sorted((off, v) for v, locs in hits.items() for off in locs)
    if len(all_refs) < 3:
        print("\nnot enough references")
        return

    print("\ncandidate runs (evenly spaced references):")
    for i in range(len(all_refs) - 2):
        o0, v0 = all_refs[i]
        o1, v1 = all_refs[i + 1]
        o2, v2 = all_refs[i + 2]
        s1, s2 = o1 - o0, o2 - o1
        if 0x20 <= s1 <= 0x100 and s1 == s2:
            print(f"  bones at 0x{o0:X} stride 0x{s1:X}  "
                  f"names {NAME_OFFS.get(v0)} / {NAME_OFFS.get(v1)} / "
                  f"{NAME_OFFS.get(v2)}")

    # also scan for a plausible numbones + boneindex pair near the top
    print("\nfields 0x00..0x200 with value < 0x10000 (potential offsets):")
    for off in range(0, 0x200, 4):
        v = struct.unpack_from("<I", data, off)[0]
        if 0x100 <= v < 0x20000 and v % 4 == 0:
            tgt = data[v:v + 8]
            if tgt and any(0x20 <= c < 127 for c in tgt):
                s = tgt.split(b"\0")[0][:24]
                if len(s) >= 4 and all(32 <= c < 127 for c in s):
                    print(f"  +0x{off:03X} = 0x{v:X} -> {s!r}")


if __name__ == "__main__":
    main()
