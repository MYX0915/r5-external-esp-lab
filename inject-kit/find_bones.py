"""find_bones.py -- locate the bone array inside the Apex studiohdr."""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

HDR = 0x13D2A0E00        # /medium/dummie_medium_training


def ascii_runs(b, minlen=4):
    out = []
    cur = []
    start = 0
    for i, c in enumerate(b):
        if 32 <= c < 127:
            if not cur:
                start = i
            cur.append(chr(c))
        else:
            if len(cur) >= minlen:
                out.append((start, "".join(cur)))
            cur = []
    if len(cur) >= minlen:
        out.append((start, "".join(cur)))
    return out


def main():
    hdr = HDR
    print(f"studiohdr 0x{hdr:X}")
    data = read_batch([(hdr, 0x4000)])[0]
    if not data:
        print("  read failed")
        return
    print(f"  read {len(data)} bytes")

    magic = struct.unpack_from("<I", data, 0)[0]
    print(f"  magic 0x{magic:08X}")
    nm = data[0x0C:0x2C].split(b"\0")[0].decode("latin1", "replace")
    print(f"  name  {nm!r}")

    runs = ascii_runs(data, 4)
    print(f"\n  ascii runs: {len(runs)}")
    for off, s in runs[:30]:
        print(f"    +0x{off:04X}  {s!r}")

    # bone-count candidates: small ints appearing early in the header
    print("\n  small int fields (0x20..0x200, value 40..400):")
    seen = []
    for off in range(0x20, 0x200, 4):
        v = struct.unpack_from("<I", data, off)[0]
        if 40 <= v <= 400:
            seen.append((off, v))
    for off, v in seen[:20]:
        print(f"    +0x{off:03X} = {v}")

    # candidate boneindex: a huge offset that lands on readable data
    print("\n  candidate bone arrays (u32 at 0x20..0x120 that is a huge "
          "offset landing on ascii):")
    for off in range(0x20, 0x120, 4):
        v = struct.unpack_from("<I", data, off)[0]
        if 0x200 <= v < len(data) - 0x100:
            # does the target look like bone entries? first u32 should be a
            # small offset that lands on ascii
            n0 = struct.unpack_from("<I", data, v)[0]
            if 0x0C < n0 < len(data) - 8:
                name = data[n0:n0 + 24].split(b"\0")[0]
                if name and all(32 <= c < 127 for c in name):
                    print(f"    +0x{off:03X} = 0x{v:X} -> bone[0].name at "
                          f"0x{n0:X} = {name!r}")


if __name__ == "__main__":
    main()
