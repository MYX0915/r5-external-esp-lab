"""cmp_fd0.py -- compare +0xFD0 across the local player and the dummies."""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

ENTS = [
    ("local", 0x1886DDBE0),
    ("dummie1", 0x1A7F3AF30),
    ("dummie2", 0x1720DC900),
    ("dummie3", 0x0298D1240),
]

OFFS = [0x0DD0, 0x0FD0, 0x1000]


def main():
    ops = []
    for _, e in ENTS:
        for off in OFFS:
            ops.append((e + off, 8))
    res = read_batch(ops)

    print(f"  {'name':10s} {'entity':>14s}  " +
          "  ".join(f"+0x{o:04X}".rjust(14) for o in OFFS))
    targets = {o: [] for o in OFFS}
    for i, (name, e) in enumerate(ENTS):
        vals = []
        for j, off in enumerate(OFFS):
            b = res[i * len(OFFS) + j]
            v = struct.unpack_from("<Q", b)[0] if b else 0
            vals.append(v)
            targets[off].append(v)
        print(f"  {name:10s} 0x{e:012X}  " +
              "  ".join(f"0x{v:012X}" for v in vals))

    print()
    for off in OFFS:
        uniq = len(set(targets[off]))
        print(f"  +0x{off:04X}: {uniq} unique value(s) across {len(ENTS)} entities")

    # probe the 0xFD0 targets for a magic
    ptrs = [v for v in targets[0xFD0] if 0x10000 < v < 0x7FFFFFFFFFFF]
    if ptrs:
        blobs = read_batch([(p, 16) for p in ptrs])
        print("\n  first 16 bytes at each +0xFD0 target:")
        for p, b in zip(ptrs, blobs):
            if not b:
                print(f"    0x{p:X}  <unreadable>")
                continue
            magic = struct.unpack_from("<I", b, 0)[0]
            tag = "IDST" if magic == 0x54534448 else "----"
            print(f"    0x{p:X}  {b.hex(' ')}  {tag}")

    # compare the raw bytes of the two dummy targets
    if len(ptrs) >= 2:
        blobs = read_batch([(p, 0x60) for p in ptrs[:3]])
        print("\n  diff between targets (first 0x60 bytes):")
        base = blobs[0]
        for k in range(1, min(3, len(blobs))):
            if not base or not blobs[k]:
                continue
            diff = [i for i in range(min(len(base), len(blobs[k])))
                    if base[i] != blobs[k][i]]
            print(f"    [0] vs [{k}]: {len(diff)} bytes differ "
                  f"{diff[:12]}")


if __name__ == "__main__":
    main()
