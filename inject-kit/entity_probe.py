"""entity_probe.py -- compare 0xFD0 across entities."""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

ARR = 0x7FF6575E1115D8       # entity array base reported in the driver log
LOCAL = 0x1886DDBE0


def main():
    arr = int(sys.argv[1], 16) if len(sys.argv) > 1 else ARR
    print(f"entity array 0x{arr:X}")

    # read 16 entity slots (stride 0x20)
    blobs = read_batch([(arr + i * 0x20, 8) for i in range(16)])
    ents = []
    for i, b in enumerate(blobs):
        if not b:
            continue
        p = struct.unpack_from("<Q", b, 0)[0]
        if 0x10000 < p < 0x7FFFFFFFFFFF:
            ents.append(p)
    print(f"non-null slots: {len(ents)}  {[hex(e) for e in ents[:6]]}")

    if not ents:
        return

    # for each entity read +0xFD0, +0xDD0 and the signifier name pointer
    ops = []
    for e in ents[:8]:
        ops += [(e + 0xFD0, 8), (e + 0xDD0, 8), (e + 0x478, 8)]
    res = read_batch(ops)

    print(f"\n  {'entity':>14}  {'+0xFD0':>14}  {'+0xDD0':>14}  {'+0x478(name)':>16}")
    for i, e in enumerate(ents[:8]):
        fd0, dd0, nam = res[i * 3], res[i * 3 + 1], res[i * 3 + 2]
        v_fd0 = struct.unpack_from("<Q", fd0)[0] if fd0 else 0
        v_dd0 = struct.unpack_from("<Q", dd0)[0] if dd0 else 0
        v_nam = struct.unpack_from("<Q", nam)[0] if nam else 0
        mark = " <- local" if e == LOCAL else ""
        print(f"  0x{e:X}  0x{v_fd0:X}  0x{v_dd0:X}  0x{v_nam:X}{mark}")

    # if the name pointers are sane, read the strings
    names = []
    for i, e in enumerate(ents[:8]):
        nam = res[i * 3 + 2]
        if nam:
            names.append(struct.unpack_from("<Q", nam)[0])
    nres = read_batch([(n, 32) for n in names if 0x10000 < n < 0x7FFFFFFFFFFF])
    print("\n  signifier names:")
    for n, b in zip([x for x in names if 0x10000 < x < 0x7FFFFFFFFFFF], nres):
        if b:
            s = b.split(b"\0")[0].decode("latin1", "replace")
            print(f"    0x{n:X}  {s!r}")

    # does the 0xFD0 target differ per entity?
    targets = [struct.unpack_from("<Q", res[i * 3])[0] for i in range(len(ents[:8]))
               if res[i * 3]]
    print(f"\n  unique 0xFD0 targets: {len(set(targets))} / {len(targets)}")


if __name__ == "__main__":
    main()
