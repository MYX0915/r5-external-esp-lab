"""static_bones.py -- locate the mstudiobone_t array inside the model header.

Each bone entry starts with sznameindex, a u32 offset into the same header that
points at a C string such as "def_c_spineA". So the bone array shows up as a
run of u32 values all of which point at name-like strings, at a fixed stride.
Finding that run gives every bone's index and its rest-pose transform.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

CHUNK = 0x4000


def read_range(addr, size):
    out = b""
    off = 0
    while off < size:
        n = min(CHUNK, size - off)
        b = read_batch([(addr + off, n)])[0]
        if not b:
            break
        out += b
        off += len(b)
    return out


def main():
    hdr = int(sys.argv[1], 16)
    size = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x4000

    data = read_range(hdr, size)
    print(f"hdr 0x{hdr:X}  read 0x{len(data):X}")

    # collect name-like c-strings with their offsets
    names = {}
    i = 0
    while i < len(data) - 4:
        if 32 <= data[i] < 127:
            j = i
            while j < len(data) and 32 <= data[j] < 127:
                j += 1
            s = data[i:j].decode("latin1")
            if 3 <= len(s) <= 40 and (s.startswith(("def_", "jx_", "ja_", "vb_",
                                                   "bip_", "ValveBiped"))
                                     or "_" in s):
                names[i] = s
            i = j
        else:
            i += 1
    print(f"name-like strings: {len(names)}")
    for o in sorted(names)[:12]:
        print(f"  +0x{o:05X}  {names[o]}")

    if not names:
        return

    # find every u32 that points at one of those strings
    refs = []
    for p in range(0, len(data) - 4, 4):
        v = struct.unpack_from("<I", data, p)[0]
        if v in names:
            refs.append((p, v, names[v]))

    print(f"\nu32 references to those names: {len(refs)}")
    for p, v, nm in refs[:20]:
        print(f"  +0x{p:05X} -> +0x{v:05X}  {nm}")

    if len(refs) < 3:
        print("\nnot enough references to infer a stride")
        return

    # stride histogram
    strides = {}
    for (a, _, _), (b, _, _) in zip(refs, refs[1:]):
        d = b - a
        if 0x20 <= d <= 0x200:
            strides[d] = strides.get(d, 0) + 1
    top = sorted(strides.items(), key=lambda x: -x[1])[:6]
    print(f"\ncommon strides: {[(hex(s), c) for s, c in top]}")

    if top:
        stride = top[0][0]
        base = refs[0][0]
        print(f"\nassumed bone array at +0x{base:05X}, stride 0x{stride:X}")
        n = int(sys.argv[3]) if len(sys.argv) > 3 else 8
        for k in range(n):
            off = base + k * stride
            if off + 4 > len(data):
                break
            v = struct.unpack_from("<I", data, off)[0]
            nm = names.get(v, "?")
            # a Source mstudiobone_t carries pos at +0x20 as three floats
            pos = "?"
            if off + 0x2C <= len(data):
                px, py, pz = struct.unpack_from("<3f", data, off + 0x20)
                if all(abs(x) < 1e4 for x in (px, py, pz)):
                    pos = f"({px:+.1f},{py:+.1f},{pz:+.1f})"
            print(f"  bone[{k:2d}] @+0x{off:05X}  name=+0x{v:05X} {nm:22s} pos={pos}")


if __name__ == "__main__":
    main()
