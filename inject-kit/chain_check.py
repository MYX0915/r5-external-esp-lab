"""chain_check.py -- verify entity+0xFD0 -> +0x08 -> studiohdr on any instance.

Also looks for a per-instance bone matrix array: 3x4 float matrices whose
translation column sits near the entity origin.
"""

import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities
import ctypes

k32 = ctypes.WinDLL("kernel32")


def get_entities():
    h, base = open_shm()
    if not base:
        return None, None, []
    try:
        cam, ang, ents = read_entities(base)
        return cam, ang, ents
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(base))
        k32.CloseHandle(ctypes.c_void_p(h))


def u32(b, o=0):
    return struct.unpack_from("<I", b, o)[0]


def u64(b, o=0):
    return struct.unpack_from("<Q", b, o)[0]


def f32(b, o=0):
    return struct.unpack_from("<f", b, o)[0]


def main():
    cam, ang, ents = get_entities()
    if not ents:
        print("no entities (driver down?)")
        return
    print(f"cam=({cam[0]:.1f},{cam[1]:.1f},{cam[2]:.1f})  ents={len(ents)}")

    # local player = the one whose position matches the camera closest
    target = None
    for e in ents:
        d = sum((e["pos"][i] - cam[i]) ** 2 for i in range(3)) ** 0.5
        print(f"  0x{e['inst']:012X} {e['name']!r:28s} hp={e['hp']:3d} "
              f"team={e['team']:3d} dist={d:.0f}")
        if target is None and d < 300:
            target = e

    cands = [e for e in ents if e["name"] == "npc_dummie"] or ents[:3]
    print(f"\ndummies: {[hex(e['inst']) for e in cands]}")
    if not cands:
        return

    # follow the chain on the first dummy
    d0 = cands[0]["inst"]
    r = read_batch([(d0 + 0xFD0, 8)])
    if not r[0]:
        print("0xFD0 unreadable")
        return
    mid = u64(r[0])
    print(f"\nentity 0x{d0:X} +0xFD0 = 0x{mid:X}")
    r2 = read_batch([(mid, 0x20)])
    if not r2[0]:
        print("mid unreadable")
        return
    b = r2[0]
    print(f"  mid+0x00 = 0x{u32(b,0):X}")
    print(f"  mid+0x04 = 0x{u32(b,4):X}")
    print(f"  mid+0x08 = 0x{u64(b,8):X}   <- studiohdr")
    hdr = u64(b, 8)
    if not (0x10000 < hdr < 0x7FFFFFFFFFFF):
        print("  not a pointer")
        return
    r3 = read_batch([(hdr, 0x40)])
    if r3[0]:
        hb = r3[0]
        print(f"  hdr magic = 0x{u32(hb):08X}")
        nm = hb[0x0C:0x2C].split(b"\0")[0].decode("latin1", "replace")
        print(f"  hdr name  = {nm!r}")

    # ---- look for a bone matrix array in the entity ----
    print("\nscanning entity for a matrix3x4 array near the origin...")
    origin = cands[0]["pos"]
    ent = read_batch([(d0, 0x3000)])[0]
    if not ent:
        print("  entity unreadable")
        return
    ptrs = []
    for i in range(0, len(ent) - 8, 8):
        p = u64(ent, i)
        if 0x10000 < p < 0x7FFFFFFFFFFF and p % 8 == 0:
            ptrs.append((i, p))
    print(f"  {len(ptrs)} pointer candidates")

    # probe the first 0x30 bytes of each, look for 12 plausible floats
    hits = []
    B = 100
    for s in range(0, len(ptrs), B):
        batch = ptrs[s:s + B]
        res = read_batch([(p, 0x60) for _, p in batch])
        for (off, ptr), blob in zip(batch, res):
            if not blob or len(blob) < 0x30:
                continue
            vals = struct.unpack_from("<12f", blob, 0)
            if any(v != v or abs(v) > 1e5 for v in vals):
                continue
            # translation column of matrix3x4
            tx, ty, tz = vals[3], vals[7], vals[11]
            d = ((tx - origin[0]) ** 2 + (ty - origin[1]) ** 2 +
                 (tz - origin[2]) ** 2) ** 0.5
            if d < 300:
                hits.append((off, ptr, d, (tx, ty, tz)))

    print(f"\n  candidates with translation near origin: {len(hits)}")
    for off, ptr, d, t in sorted(hits, key=lambda x: x[2])[:10]:
        print(f"    entity+0x{off:04X} -> 0x{ptr:X}  dist={d:.0f} "
              f"t=({t[0]:.0f},{t[1]:.0f},{t[2]:.0f})")


if __name__ == "__main__":
    main()
