/* ================= dtbcheck：对比两条读取路径，判定 Shadow CR3 =================
 * 用法： dtbcheck <hexVa>
 *
 * 路径A  MmCopyVirtualMemory(proc, va, ...)   —— 当前主线（内核按上下文翻译）
 * 路径B  MemReadPhys(va, ...)                —— 用 EPROCESS+0x28 静态 DTB 自走页表 + 物理读
 *
 * 判定：
 *   A == B  且值在变   -> 静态 DTB 与 MmCopyVirtualMemory 看到同一份数据，无影子页表
 *   A != B             -> 两条路径看到的地址空间不同（Shadow CR3 嫌疑）
 *   B 读不到           -> 静态 DTB 不认这个地址（可能已被替换/或该页在别处映射）
 *
 * 只读，不修改任何业务路径。
 */

static VOID DtbCheck(PEPROCESS proc, U64 va)
{
    UCHAR a1[16] = { 0 }, a2[16] = { 0 }, b1[16] = { 0 }, b2[16] = { 0 };
    SIZE_T got = 0;
    NTSTATUS stA, stB;
    BOOLEAN okPhys;
    U64 dtb;
    int i;
    UCHAR same = 1;

    if (!proc) { K("[dtbcheck] no target process\n"); return; }

    dtb = TargetDtb(proc);
    KF("[dtbcheck] va=0x%llX  dtb=0x%llX (EPROCESS+0x28)\n", va, dtb);
    KF("[dtbcheck] mmCopyMemory=%p  physReadOn=%d\n",
       (PVOID)g_mmCopyMemoryX, g_physReadOn);

    /* 路径 A：当前主线 */
    stA = MmCopyVirtualMemory(proc, (PVOID)(ULONG_PTR)va, PsGetCurrentProcess(),
                              a1, sizeof(a1), KernelMode, &got);
    KF("[dtbcheck] A MmCopyVirtualMemory  st=0x%X got=%Iu\n",
       (ULONG)stA, got);

    /* 路径 B：静态 DTB 自走页表（不依赖 g_physReadOn 开关，诊断专用） */
    okPhys = FALSE;
    if (dtb && g_mmCopyMemoryX) {
        okPhys = MemReadPhys(va, b1, sizeof(b1));
    }
    KF("[dtbcheck] B manual-walk+phys          ok=%d\n", (int)okPhys);

    if (!NT_SUCCESS(stA) && !okPhys) {
        K("[dtbcheck] both paths failed\n");
        return;
    }

    for (i = 0; i < 16; i++) if (a1[i] != b1[i]) { same = 0; break; }

    KF("[dtbcheck] A: %02X %02X %02X %02X %02X %02X %02X %02X | "
       "%02X %02X %02X %02X %02X %02X %02X %02X\n",
       a1[0], a1[1], a1[2], a1[3], a1[4], a1[5], a1[6], a1[7],
       a1[8], a1[9], a1[10], a1[11], a1[12], a1[13], a1[14], a1[15]);
    KF("[dtbcheck] B: %02X %02X %02X %02X %02X %02X %02X %02X | "
       "%02X %02X %02X %02X %02X %02X %02X %02X\n",
       b1[0], b1[1], b1[2], b1[3], b1[4], b1[5], b1[6], b1[7],
       b1[8], b1[9], b1[10], b1[11], b1[12], b1[13], b1[14], b1[15]);
    KF("[dtbcheck] identical=%d\n", (int)same);

    /* 再读一次，看两路是否都在更新（区分「相同但都冻结」与「相同且在动」） */
    {
        LARGE_INTEGER d;
        d.QuadPart = -2000000LL;   /* 200ms */
        KeDelayExecutionThread(KernelMode, FALSE, &d);
    }
    got = 0;
    MmCopyVirtualMemory(proc, (PVOID)(ULONG_PTR)va, PsGetCurrentProcess(),
                        a2, sizeof(a2), KernelMode, &got);
    {
        BOOLEAN ok2 = (dtb && g_mmCopyMemoryX) ? MemReadPhys(va, b2, sizeof(b2)) : FALSE;
        UCHAR chA = 0, chB = 0;
        for (i = 0; i < 16; i++) {
            if (a1[i] != a2[i]) chA = 1;
            if (b1[i] != b2[i]) chB = 1;
        }
        KF("[dtbcheck] after 200ms: A_changed=%d  B_changed=%d (B_ok2=%d)\n",
           (int)chA, (int)chB, (int)ok2);
    }

    if (!same) {
        K("[dtbcheck] RESULT: A != B  -> shadow CR3 / different address space suspected\n");
    } else if (okPhys) {
        K("[dtbcheck] RESULT: A == B  -> static DTB and current context see identical data\n");
    }
}
