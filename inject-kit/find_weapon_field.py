"""find_weapon_field.py -- locate the field that names the held weapon.

Rather than trusting a stale offset, scan the local player struct for qwords
that point at a readable ASCII string starting with "weapon" (or containing
"grenade"). That is exactly what m_weaponClassName looks like, and it is
self-verifying.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

SPAN = 0x4000
BATCH = 48


def local_addr():
    last = None
    for line in open(r"C:\ProgramData\kmaplog.txt", encoding="utf-8",
                     errors="replace"):
        if "feed scan" in line and "local=0x" in line:
            last = line
    return int(last.split("local=0x")[1].split()[0], 16)


def main():
    a = local_addr()
    print(f"local 0x{a:X}")
    blob = read_batch([(a, SPAN)])[0]
    if not blob:
        print("local unreadable")
        return
    cands = []
    for off in range(0, len(blob) - 8, 8):
        p = struct.unpack_from("<Q", blob, off)[0]
        if 0x10000 < p < 0x7FFFFFFFFFFF and p % 8 == 0:
            cands.append((off, p))
    print(f"{len(cands)} pointer candidates in 0..0x{SPAN:X}")

    hits = 0
    for i in range(0, len(cands), BATCH):
        chunk = cands[i:i + BATCH]
        res = read_batch([(p, 32) for _, p in chunk], timeout=1.2, tries=1)
        for (off, p), b in zip(chunk, res):
            if not b:
                continue
            s = b.split(b"\0")[0]
            if len(s) < 4:
                continue
            try:
                t = s.decode("latin1")
            except Exception:
                continue
            if not t.isprintable():
                continue
            low = t.lower()
            if "weapon" in low or "grenade" in low or "frag" in low:
                hits += 1
                print(f"  local+0x{off:04X} -> 0x{p:X}  {t!r}")
    if not hits:
        print("no weapon-name pointer found in the first 0x4000 bytes")


if __name__ == "__main__":
    main()
