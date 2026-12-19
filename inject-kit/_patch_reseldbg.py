import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 在 needReselect 判定处加原因变量
old = """                        if (needReselect) {
                            /* 候选里选：合法矩阵 + 离 shm 最近 */"""
new = """                        if (needReselect) {
                            static int dbgCnt = 0;
                            if ((dbgCnt++ % 50) == 0) {
                                Log("resel dbg: i=%d slot=%d got=%u frozen=%u shmMoving=%d "
                                    "bx=%.0f lastX=%.0f",
                                    i, R->slotIdx,
                                    (slotReq[i][R->slotIdx] >= 0 ?
                                     got[slotReq[i][R->slotIdx]] : 0u),
                                    R->frozenTicks, (int)shmMoving, bx, R->lastX);
                            }
                            /* 候选里选：合法矩阵 + 离 shm 最近 */"""
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("reselect reason log added")
