import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()
block = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_physread_block.c",
                encoding="utf-8").read()

old = """static NTSTATUS MemRead(PEPROCESS proc, U64 va, PVOID dst, SIZE_T len)
{
    SIZE_T done = 0;
    return MmCopyVirtualMemory(proc, (PVOID)(ULONG_PTR)va, PsGetCurrentProcess(), dst, len, KernelMode, &done);
}"""

new = block + """
static NTSTATUS MemRead(PEPROCESS proc, U64 va, PVOID dst, SIZE_T len)
{
    SIZE_T done = 0;
    NTSTATUS st = MmCopyVirtualMemory(proc, (PVOID)(ULONG_PTR)va,
                                      PsGetCurrentProcess(), dst, len,
                                      KernelMode, &done);
    if (NT_SUCCESS(st)) return st;

    /* 虚拟路径失败 -> 按目标 CR3 走物理读（等价 KDU 的 PREAD） */
    if (!g_mmCopyTried) {
        g_mmCopyTried = TRUE;
        g_mmCopyMemoryX = ResolveMmCopyMemory();
        K("[mdump] MmCopyMemory resolved\\n");
    }
    if (g_mmCopyMemoryX && TargetDtb(proc) && MemReadPhys(va, dst, len))
        return STATUS_SUCCESS;
    return st;
}"""

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("physread patched")
