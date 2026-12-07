"""chain_hunt.py -- find the pointer chain entity -> its own bone array.

Yaw matching cannot tell which buffer belongs to which body, and the buffers are
reallocated constantly, so the only stable association is the pointer chain.
This walks breadth-first from the per-entity studiohdr wrapper
(entity+0xFD0 -> mid) and looks for a qword that equals one of the bone array
addresses found by a range scan. When it hits, the node is the owner struct and
owner+0x08 should be the array itself.

usage: python chain_hunt.py [depth] [bytes_per_node]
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
MODLO, MODHI = 0x7FF000000000, 0x800000000000
BATCH = 100
CAP_PER_LEVEL = 400


def plausible(p):
    return 0x10000 < p < 0x7FFFFFFFFFFF and not (MODLO <= p < MODHI)


def read_many(addrs, size):
    out = {}
    for i in range(0, len(addrs), BATCH):
        chunk = addrs[i:i + BATCH]
        res = read_batch([(a, size) for a in chunk], timeout=4.0)
        for a, b in zip(chunk, res):
            if b:
                out[a] = b
    return out


def main():
    depth = int(sys.argv[1]) if len(sys.argv) > 1 else 5
    node_size = int(sys.argv[2]) if len(sys.argv) > 2 else 0x600

    h, shm = open_shm()
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    players = [e for e in ents if e["name"] and
               not e["name"].startswith("prop") and e["hp"] > 0][:4]
    if not players:
        print("no players")
        return

    print("scanning arrays ...")
    arrays = {}
    for lo, hi in F.SCAN_WINDOWS:
        arrays.update(F.scan_range(lo, hi))
    print(f"  {len(arrays)} arrays: { {hex(a): round(y, 1) for a, y in arrays.items()} }")
    if not arrays:
        print("no arrays, cannot hunt")
        return
    targets = set(arrays)

    for e in players:
        b = read_batch([(e["inst"] + 0xFD0, 8)])[0]
        if not b:
            continue
        mid = struct.unpack("<Q", b)[0]
        print(f"\nentity 0x{e['inst']:X}  mid 0x{mid:X}  yaw={read_yaw(e)}")

        level = {mid: "mid"}
        seen = {mid}
        found = None
        for d in range(depth):
            if not level:
                break
            t0 = time.time()
            blobs = read_many(list(level), node_size)
            nxt = {}
            for addr, path in level.items():
                blob = blobs.get(addr)
                if not blob:
                    continue
                for off in range(0, len(blob) - 7, 8):
                    q = struct.unpack_from("<Q", blob, off)[0]
                    if q in targets:
                        print(f"  HIT depth {d + 1}: {path}+0x{off:03X} -> "
                              f"array 0x{q:X}")
                        found = (path, off, q, addr)
                        break
                    if plausible(q) and q not in seen and len(nxt) < CAP_PER_LEVEL:
                        seen.add(q)
                        nxt[q] = f"{path}+0x{off:03X}"
                if found:
                    break
            print(f"  depth {d + 1}: {len(nxt)} new nodes, "
                  f"{len(blobs)} readable, {time.time() - t0:.1f}s")
            if found:
                break
            level = nxt

        if found:
            path, off, arr, parent = found
            print(f"  chain: {path} (node 0x{parent:X}) +0x{off:03X} -> 0x{arr:X}")
            # 检查这个节点是否符合 owner 形态：+0x08 就是数组指针
            b2 = read_batch([(parent, 0x40)])[0]
            if b2:
                q = struct.unpack("<8Q", b2)
                print("  node contents:")
                for i, v in enumerate(q):
                    print(f"    +0x{i * 8:02X} = 0x{v:016X}")
        else:
            print(f"  no chain found within depth {depth}")


def read_yaw(e):
    q = read_batch([(e["inst"] + 0x390, 12)])[0]
    if not q:
        return None
    return round(struct.unpack("<3f", q)[1], 1)


if __name__ == "__main__":
    main()
