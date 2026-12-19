import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

old = '''            if (!DrvBatch(addrs, lens, nop, outs, got)) { Sleep(20); continue; }
            {
                DWORD nowR = GetTickCount();'''

new = '''            if (!DrvBatch(addrs, lens, nop, outs, got)) { Sleep(20); continue; }
            {
                DWORD nowR = GetTickCount();
                if ((tick % 200) == 0) {
                    unsigned long long p0 = 0;
                    if (got[pBase] >= 8) memcpy(&p0, ptrBuf[0], 8);
                    Log("rmdbg tick=%d ne=%d nop=%d refreshPtr=%d pBase=%d gotp0=%u ptr0=0x%llX "
                        "slot0=%d",
                        tick, ne, nop, (int)refreshPtr, pBase,
                        pBase < nop ? got[pBase] : 0u, p0,
                        map[0] ? map[0]->slotIdx : -9);
                }'''

assert s.count(old) == 1
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("rmdbg log added")
