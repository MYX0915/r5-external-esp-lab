"""shield_hunt.py -- find the field that actually tracks current shield.

m_shieldHealth at 0x18C turned out not to follow damage (the bar stayed full
while the target's armour was broken). So: poll a window of each dummy's struct
and report every u32 slot that starts high and drops as the target takes damage.
The health field at 0x328 is included as a control -- it must drop, which proves
the sampling is working.

usage: python shield_hunt.py [seconds]
"""

import ctypes
import struct
import sys
import time

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch
from shm_entities import open_shm, read_entities

k32 = ctypes.WinDLL("kernel32")
SPAN = 0xC00
STEP = 4
POLL = 0.12


def players():
    h, shm = open_shm()
    if not shm:
        return []
    try:
        _, _, ents = read_entities(shm)
    finally:
        k32.UnmapViewOfFile(ctypes.c_void_p(shm))
        k32.CloseHandle(ctypes.c_void_p(h))
    return [e for e in ents if e["name"] and
            not e["name"].startswith("prop") and e["hp"] > 0]


def main():
    secs = float(sys.argv[1]) if len(sys.argv) > 1 else 90.0
    hist = {}          # (inst, off) -> list of values
    t0 = time.time()
    polls = 0
    print(f"polling for {secs:.0f}s -- shoot a dummy's armour down now", flush=True)
    while time.time() - t0 < secs:
        ps = players()
        if not ps:
            time.sleep(0.2)
            continue
        blobs = read_batch([(e["inst"], SPAN) for e in ps], timeout=2.0)
        polls += 1
        for e, b in zip(ps, blobs):
            if not b:
                continue
            inst = e["inst"]
            for off in range(0, len(b) - 4, STEP):
                v = struct.unpack_from("<i", b, off)[0]
                if 0 <= v <= 300:
                    hist.setdefault((inst, off), []).append(v)
                elif off in (0x328, 0x18C, 0x190):
                    hist.setdefault((inst, off), []).append(v)
        time.sleep(POLL)

    print(f"polls={polls}")
    # 控制项
    print("\ncontrol fields (last value per entity):")
    for (inst, off), seq in sorted(hist.items()):
        if off in (0x18C, 0x190, 0x328):
            print(f"  0x{inst:X} +0x{off:03X}: {seq[0]} -> {seq[-1]}  "
                  f"min={min(seq)} max={max(seq)} n={len(seq)}")

    print("\ncandidates that dropped (>=100 then <=30):")
    out = []
    for (inst, off), seq in hist.items():
        if len(seq) < 5:
            continue
        if max(seq) >= 100 and min(seq) <= 30 and seq[-1] < seq[0]:
            drops = sum(1 for a, b in zip(seq, seq[1:]) if b < a)
            rises = sum(1 for a, b in zip(seq, seq[1:]) if b > a)
            out.append((inst, off, seq[0], seq[-1], min(seq), drops, rises))
    out.sort(key=lambda x: (x[1], x[0]))
    for inst, off, first, last, mn, dr, ri in out:
        print(f"  0x{inst:X} +0x{off:04X}: {first} -> {last} (min {mn}) "
              f"drops={dr} rises={ri}")


if __name__ == "__main__":
    main()
