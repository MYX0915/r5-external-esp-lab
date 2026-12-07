"""trace_owner.py -- link an entity to the structure that owns a bone array.

scanptr found many identical structures, each holding the bone pointer at
+0x08. Every hit address is one of those +0x08 fields, so the structure base is
hit-0x08. This scans the entity (and any intermediate candidates) for a qword
equal to one of those bases, which would complete the chain

    entity -> owner structure -> bone array
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

TXT = r"C:\ProgramData\sc_scanptr.txt"


def load_bases():
    bases = []
    for line in open(TXT, encoding="utf-8", errors="replace"):
        if line.startswith("hit=0x"):
            hit = int(line.split("hit=0x")[1].split()[0], 16)
            bases.append(hit - 0x8)
    return bases


def scan_range(who, base, size, targets):
    hits = 0
    off = 0
    while off < size:
        n = min(0x4000, size - off)
        b = read_batch([(base + off, n)])[0]
        if not b:
            break
        for p in range(0, len(b) - 8, 8):
            v = struct.unpack_from("<Q", b, p)[0]
            if v in targets:
                print(f"  {who}+0x{off + p:05X} -> 0x{v:X}")
                hits += 1
        off += len(b)
    return hits


def main():
    ent = int(sys.argv[1], 16)
    bases = load_bases()
    print(f"entity 0x{ent:X}")
    print(f"owner-structure bases from scanptr: {len(bases)}")
    for b in bases[:8]:
        print(f"  0x{b:X}")

    target_set = set(bases)
    print("\nscanning entity 0..0x40000 for pointers to those bases:")
    n = scan_range("entity", ent, 0x40000, target_set)
    if n == 0:
        print("  none -- owner is not referenced directly from the entity")

    # the structures also hold pointers of their own; walk one level up from them
    print("\npointers stored inside the first owner structure:")
    if bases:
        b0 = bases[0]
        blob = read_batch([(b0 - 0x40, 0xA0)])[0]
        if blob:
            for p in range(0, len(blob) - 8, 8):
                v = struct.unpack_from("<Q", blob, p)[0]
                if 0x10000 < v < 0x7FFFFFFFFFFF:
                    note = "  <== entity!" if v == ent else ""
                    print(f"  0x{b0 - 0x40 + p:X}  0x{v:X}{note}")

    # do any of those intermediate pointers get referenced from the entity?
    print("\nscanning entity for pointers into 0x19ACE0000..0x19AD00000:")
    found = 0
    off = 0
    while off < 0x40000:
        b = read_batch([(ent + off, 0x4000)])[0]
        if not b:
            break
        for p in range(0, len(b) - 8, 8):
            v = struct.unpack_from("<Q", b, p)[0]
            if 0x19ACE0000 <= v < 0x19AD00000:
                print(f"  entity+0x{off + p:05X} -> 0x{v:X}")
                found += 1
        off += len(b)
    if not found:
        print("  none")


if __name__ == "__main__":
    main()
