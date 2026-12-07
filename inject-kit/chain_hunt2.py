"""chain_hunt2.py -- focused BFS from the per-entity anim state.

mid+0x18 differs per entity (mid+0x08 is the shared studiohdr), so it is the
per-entity animation object and the natural place to look for the bone buffer.

Most qwords inside these structs are packed u32 pairs, not pointers, so every
candidate is probed with a short timeout and only readable pointers are
followed. That keeps a level from burning minutes on dead addresses.
"""

import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
import skel_feed as F
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

import ctypes

k32 = ctypes.WinDLL("kernel32")
LO, HI = 0x1000000, 0x7F0000000000
BATCH = 24
PROBE = 0.4
CAP = 120


def cands(blob):
    out = []
    for off in range(0, len(blob) - 7, 8):
        q = struct.unpack_from("<Q", blob, off)[0]
        if LO < q < HI and q % 0x10 == 0:
            out.append((off, q))
    return out


def probe(addrs, size=0x200):
    """returns {addr: bytes} for the readable ones"""
    got = {}
    for i in range(0, len(addrs), BATCH):
        chunk = addrs[i:i + BATCH]
        res = read_batch([(a, size) for a in chunk], timeout=PROBE, tries=1)
        for a, b in zip(chunk, res):
            if b and len(b) >= 0x40:
                got[a] = b
    return got


def main():
    depth = int(sys.argv[1]) if len(sys.argv) > 1 else 6
    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    players = [e for e in ents if e["name"] and
               not e["name"].startswith("prop") and e["hp"] > 0][:3]

    print("scanning arrays ...")
    arrays = {}
    for lo, hi in F.SCAN_WINDOWS:
        arrays.update(F.scan_range(lo, hi))
    print(f"  {len(arrays)} arrays")
    targets = dict(arrays)

    for e in players:
        b = read_batch([(e["inst"] + 0xFD0, 8)])[0]
        mid = struct.unpack("<Q", b)[0]
        b2 = read_batch([(mid + 0x18, 8)])[0]
        seed = struct.unpack("<Q", b2)[0] if b2 else 0
        print(f"\nentity 0x{e['inst']:X} mid 0x{mid:X} anim 0x{seed:X}")

        level = {seed: "anim"} if seed else {mid: "mid"}
        seen = set(level)
        found = None
        for d in range(depth):
            if not level:
                break
            t0 = time.time()
            blobs = probe(list(level))
            nxt = {}
            for addr, path in level.items():
                blob = blobs.get(addr)
                if not blob:
                    continue
                for off, q in cands(blob):
                    if q in targets:
                        print(f"  HIT depth {d + 1}: {path}+0x{off:03X} "
                              f"-> array 0x{q:X} (yaw {targets[q]:.1f})")
                        found = (path, off, q, addr)
                        break
                    if q not in seen and len(nxt) < CAP:
                        seen.add(q)
                        nxt[q] = f"{path}+0x{off:03X}"
                if found:
                    break
            print(f"  depth {d + 1}: readable {len(blobs)}/{len(level)}, "
                  f"new {len(nxt)}, {time.time() - t0:.1f}s")
            if found:
                break
            level = nxt
        if not found:
            print(f"  no array reference within depth {depth}")


if __name__ == "__main__":
    main()
