import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# diag 行加 rm/miss/reselect 数据
old = '''            Log("diag ok=%lu cnt=%lu n=%d cam=(%.0f,%.0f,%.0f) ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f loot=%ld/%ld",
                snap.Ok, snap.Count, n, snap.Cam[0], snap.Cam[1], snap.Cam[2],
                snap.Ang[0], snap.Ang[1], sw, sh, (float)g_tanHEff,
                (long)g_lootCls1, (long)g_lootGathered);'''

new = '''            Log("diag ok=%lu cnt=%lu n=%d cam=(%.0f,%.0f,%.0f) ang=(%.1f,%.1f) sw=%d sh=%d tanH=%.4f loot=%ld/%ld rm=%ld miss=%ld reselect=%ld",
                snap.Ok, snap.Count, n, snap.Cam[0], snap.Cam[1], snap.Cam[2],
                snap.Ang[0], snap.Ang[1], sw, sh, (float)g_tanHEff,
                (long)g_lootCls1, (long)g_lootGathered,
                (long)InterlockedExchange(&g_rmOk, 0),
                (long)InterlockedExchange(&g_rmMiss, 0),
                (long)InterlockedExchange(&g_rmReselect, 0));'''

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("diag now reports rm/miss/reselect")
