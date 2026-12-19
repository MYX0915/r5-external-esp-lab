import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

old = """    if (v == 0) return TRUE;
    return (v == BUILD_GEN);
}"""
new = """    /* 语义从「必须完全相等」改成「谁 gen 大谁是主」：
     * 旧实例的线程可能在新实例 DeclareGen 之后又写回旧值，
     * 用相等判断会把新实例误杀（实测 gen43 就是这么自己退出的）。
     * 现在：文件里的 gen 更大 -> 让位；更小 -> 我更新，抢回所有权。 */
    if (v == 0) return TRUE;
    if (v > BUILD_GEN) return FALSE;
    if (v < BUILD_GEN) {
        DeclareGen();
        return TRUE;
    }
    return TRUE;
}"""
assert s.count(old) == 1
s = s.replace(old, new)

# StillOwner 里调用了 DeclareGen，需要前置声明
s = s.replace("static BOOLEAN StillOwner(void)",
              "static VOID DeclareGen(void);\n\nstatic BOOLEAN StillOwner(void)", 1)

s = s.replace("#define BUILD_GEN 43", "#define BUILD_GEN 44")
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("StillOwner fixed, gen 44")
