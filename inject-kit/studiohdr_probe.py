"""studiohdr_probe.py -- parse the bone table out of studiohdr for this build.

We already reach the header with entity+0xFD0 -> mid, mid+0x08 -> studiohdr.
What we still lack is the bone table: names, parents, and the model-space
facing direction. This script brute-forces the (numbones, boneindex) pair and
the mstudiobone_t stride, then prints the names it decodes together with the
parent indices, so the layout is proven by data instead of assumed.

Both name-offset encodings seen in the wild are tried:
    absolute      offset = nameindex
    compressed    offset = (nameindex & 0xFFFE) << (4 * (nameindex & 1))
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

HDR_SPAN = 0x20000


def cstr(buf, off, maxlen=48):
    if off < 0 or off >= len(buf):
        return None
    end = buf.find(b"\0", off, min(off + maxlen, len(buf)))
    if end < 0:
        return None
    s = buf[off:end]
    if len(s) < 3:
        return None
    ok = all(0x61 <= c <= 0x7A or 0x30 <= c <= 0x39 or c in b"_./-" for c in s)
    return s.decode("ascii") if ok else None


def dec_names(blob, nameidx):
    out = []
    for enc, off in (("abs", nameidx),
                     ("cmp", (nameidx & 0xFFFE) << (4 * (nameidx & 0x1)))):
        s = cstr(blob, off)
        if s:
            out.append((enc, off, s))
    return out


def try_layout(blob, off, stride, num):
    names, parents = [], []
    for k in range(min(num, 16)):
        rec = off + k * stride
        if rec + 8 > len(blob):
            return None
        ni, par = struct.unpack_from("<ii", blob, rec)
        cand = dec_names(blob, ni)
        if not cand:
            return None
        names.append(cand)
        if not (par == -1 or 0 <= par < num):
            return None
        parents.append(par)
    encs = {c[0][0] for c in names}
    if len(encs) != 1:
        return None
    return encs.pop(), names, parents


def main():
    ent = int(sys.argv[1], 16)
    b = read_batch([(ent + 0xFD0, 8)])[0]
    mid = struct.unpack("<Q", b)[0]
    m = read_batch([(mid, 0x20)])[0]
    hdr = struct.unpack_from("<Q", m, 8)[0]
    print(f"entity 0x{ent:X}\n  mid 0x{mid:X}\n  studiohdr 0x{hdr:X}")
    blob = read_batch([(hdr, HDR_SPAN)])[0]
    if not blob:
        print("  header unreadable")
        return
    modelname = blob[0x0C:0x40].split(b"\0")[0]
    print(f"  model {modelname!r}")

    for foff in range(0x40, 0x140, 4):
        v = struct.unpack_from("<i", blob, foff)[0]
        if 40 <= v <= 300:
            nxt = struct.unpack_from("<i", blob, foff + 4)[0]
            print(f"  +0x{foff:03X} = {v:5d}   next={nxt} (0x{nxt & 0xFFFFFFFF:X})")

    found = None
    for foff in range(0x40, 0x200, 4):
        num = struct.unpack_from("<i", blob, foff)[0]
        if not (40 <= num <= 300):
            continue
        for boff in range(foff + 4, min(foff + 0x20, 0x200), 4):
            bi = struct.unpack_from("<i", blob, boff)[0]
            if not (0x100 <= bi < 0x20000):
                continue
            for stride in (0xB4, 0xB0, 0x5C, 0x60, 0x64, 0x90, 0x94, 0x98,
                           0xA8, 0xAC):
                r = try_layout(blob, bi, stride, num)
                if r:
                    print(f"\n  MATCH num@{foff:#x}={num} boneindex@{boff:#x}"
                          f"=0x{bi:X} stride=0x{stride:X} enc={r[0]}")
                    if found is None:
                        found = (num, bi, stride, r[0], r[1], r[2])

    if not found:
        print("\n  no layout matched")
        return
    num, bi, stride, enc, names, parents = found
    print(f"\n  numbones={num} stride=0x{stride:X} enc={enc}")
    for k in range(num):
        rec = bi + k * stride
        ni = struct.unpack_from("<i", blob, rec)[0]
        nm = dict(dec_names(blob, ni)).get(enc, "?")
        print(f"   [{k:3d}] parent={parents[k] if k < len(parents) else '?':>4}"
              f"  {nm}")


if __name__ == "__main__":
    main()
