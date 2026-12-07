"""weapon_probe.py -- what weapon is in hand, and is it a grenade?

Chain found earlier: local player + 0x1D98 -> weapon instance.
Candidate fields on the weapon:
    +0x18B0  m_weaponClassName   (likely a char* to "weapon_...")
    +0x15D4  m_weaponClassIndex
    +0x15E0  m_weaponNameIndex
    +0x0478  m_iSignifierName    (char*)
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

DEBUG = {}


def cstr(addr, n=64):
    b = read_batch([(addr, n)], timeout=1.0)[0]
    if not b:
        return None
    s = b.split(b"\0")[0]
    try:
        t = s.decode("latin1")
    except Exception:
        return None
    return t if t.isprintable() and len(t) >= 3 else None


def main():
    last = None
    for line in open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                     errors="replace"):
        if "feed scan" in line and "local=0x" in line:
            last = line
    local = int(last.split("local=0x")[1].split()[0], 16)
    print(f"local 0x{local:X}")

    w = read_batch([(local + 0x1D98, 8)])[0]
    weapon = struct.unpack("<Q", w)[0] if w else 0
    print(f"  local+0x1D98 -> 0x{weapon:X}")

    for cand in (weapon,):
        if not (0x10000 < cand < 0x7FFFFFFFFFFF):
            continue
        print("\nweapon instance fields:")
        for off, name, kind in ((0x18B0, "m_weaponClassName", "ptr"),
                                (0x478, "m_iSignifierName", "ptr"),
                                (0x15D4, "m_weaponClassIndex", "u32"),
                                (0x15E0, "m_weaponNameIndex", "u32")):
            b = read_batch([(cand + off, 8)])[0]
            if not b:
                print(f"  +0x{off:04X} {name}: unreadable")
                continue
            if kind == "ptr":
                p = struct.unpack_from("<Q", b)[0]
                s = cstr(p) if 0x10000 < p < 0x7FFFFFFFFFFF else None
                print(f"  +0x{off:04X} {name}: ptr 0x{p:X} -> {s!r}")
            else:
                v = struct.unpack_from("<I", b)[0]
                print(f"  +0x{off:04X} {name}: {v} (0x{v:X})")


if __name__ == "__main__":
    main()
