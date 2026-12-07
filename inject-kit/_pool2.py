import os, struct, sys
sys.path.insert(0, r'E:\Users\MYX\Desktop\test-game\inject-kit')
from prop_pos_probe import rdm

BASE = 0x1A0809CE0
STRIDE = 0x1610
N = 96
blob = rdm(BASE, STRIDE * N)
print('dump', len(blob) if blob else 0)
open('blobs/pool_big.bin','wb').write(blob)
u64 = lambda b,i: struct.unpack_from('<Q', b, i)[0]
groups = {}
order = []
for k in range(N):
    p = k * STRIDE
    if p + 0x480 > len(blob): break
    vt = u64(blob, p); sigp = u64(blob, p + 0x478)
    key = (vt, sigp)
    if key not in groups:
        groups[key] = []
        order.append(key)
    groups[key].append(BASE + p)
print('distinct (vt,sig) groups:', len(order))
for vt, sigp in order:
    ents = groups[(vt, sigp)]
    name = None
    if sigp:
        s = rdm(sigp, 32)
        if s:
            name = s.split(b'\0')[0].decode('ascii', 'replace')
    print('vt=0x%X sig=0x%X n=%-3d %-22s first=0x%X' % (vt, sigp, len(ents), name, ents[0]))
