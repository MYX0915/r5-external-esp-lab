import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()

# ---------- 修 1：IoCreateDeviceSecure 原型漏了 BOOLEAN Exclusive ----------
old_sig = """    typedef NTSTATUS (*PFN_DEV_SECURE)(PDRIVER_OBJECT, ULONG, PUNICODE_STRING,
                                       DEVICE_TYPE, ULONG, PCUNICODE_STRING,
                                       LPGUID, PDEVICE_OBJECT*);"""
new_sig = """    /* 真实原型（漏掉 BOOLEAN Exclusive 会让后面参数整体错位 -> 0x1E 蓝屏）：
     * NTSTATUS IoCreateDeviceSecure(PDRIVER_OBJECT, ULONG, PUNICODE_STRING,
     *     DEVICE_TYPE, ULONG, BOOLEAN Exclusive, PCUNICODE_STRING,
     *     LPCGUID, PDEVICE_OBJECT*) */
    typedef NTSTATUS (*PFN_DEV_SECURE)(PDRIVER_OBJECT, ULONG, PUNICODE_STRING,
                                       DEVICE_TYPE, ULONG, BOOLEAN,
                                       PCUNICODE_STRING, LPGUID,
                                       PDEVICE_OBJECT*);"""
assert s.count(old_sig) == 1
s = s.replace(old_sig, new_sig)

old_call = """        st = pfn(D, 0, &dn, FILE_DEVICE_UNKNOWN, FILE_DEVICE_SECURE_OPEN,
                 &sddl, &guid, &dev);"""
new_call = """        st = pfn(D, 0, &dn, FILE_DEVICE_UNKNOWN, FILE_DEVICE_SECURE_OPEN,
                 FALSE, &sddl, &guid, &dev);"""
assert s.count(old_call) == 1
s = s.replace(old_call, new_call)

# ---------- 修 2：整个建设备过程包 SEH，任何异常只记日志不蓝屏 ----------
old_head = """static VOID MdDevCreate(PDRIVER_OBJECT D)
{
    UNICODE_STRING dn, sl, sddl;"""
new_head = """static VOID MdDevCreate(PDRIVER_OBJECT D)
{
    __try {
    UNICODE_STRING dn, sl, sddl;"""
assert s.count(old_head) == 1
s = s.replace(old_head, new_head)

old_tail = """    st = IoCreateSymbolicLink(&sl, &dn);
    KF("[mdump] device ready st=0x%X dev=%p\\n", (ULONG)st, (PVOID)dev);
}"""
new_tail = """    st = IoCreateSymbolicLink(&sl, &dn);
    KF("[mdump] device ready st=0x%X dev=%p\\n", (ULONG)st, (PVOID)dev);
    }
    __except (1) {
        K("[mdump] MdDevCreate exception, device disabled\\n");
        g_mdDev = NULL;
    }
}"""
assert s.count(old_tail) == 1
s = s.replace(old_tail, new_tail)

# ---------- 修 3：物理读兜底改为「默认关闭、只能手动命令开启」 ----------
old_fb = """    /* 只对小读走物理兜底：
     * 大块扫描（骨骼 256KB、dump）落到未映射区时，每 4KB 都要走一次四级页表，
     * 比直接失败慢几十倍（实测 2MB 读从毫秒级掉到秒级）。 */
    if (len <= 0x2000 &&
        g_mmCopyMemoryX && TargetDtb(proc) && MemReadPhys(va, dst, len))
        return STATUS_SUCCESS;"""
new_fb = """    /* 物理读兜底默认关闭。
     * 理由：该路径会自己走四级页表并读物理内存，一旦 DTB 或页表项判断有偏差，
     * 就可能碰到不该碰的物理页（0x1A/MEMORY_MANAGEMENT 0x3F 的典型成因）。
     * 实测它也没能救回 arena（那页 PML4E=0，根本不存在）。
     * 需要时用命令 `physon 1` 手动开启，仅用于单点诊断。 */
    if (g_physReadOn && len <= 0x2000 &&
        g_mmCopyMemoryX && TargetDtb(proc) && MemReadPhys(va, dst, len))
        return STATUS_SUCCESS;"""
assert s.count(old_fb) == 1
s = s.replace(old_fb, new_fb)

# 声明开关变量
s = s.replace("static PDEVICE_OBJECT g_mdDev = NULL;",
              "static PDEVICE_OBJECT g_mdDev = NULL;\nstatic int  g_physReadOn = 0;   /* 物理读兜底开关，默认关 */")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("ioctl signature fixed, SEH guard added, physread disabled by default")
