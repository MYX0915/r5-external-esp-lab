/* ================= dtbcheck：连续采样对比两条读取路径（Shadow CR3 诊断）=================
 * 用法： dtbcheck <hexVa> [采样毫秒，默认 5000]
 *
 * 路径A  MmCopyVirtualMemory(proc, va, ...)   —— 当前主线（内核按上下文翻译）
 * 路径B  MemReadPhys(va, ...)                —— 用 EPROCESS+0x28 静态 DTB 自走页表 + 物理读
 *
 * 说明：MmCopyVirtualMemory 内部 KeStackAttachProcess 用的也是 EPROCESS DTB，
 *       所以「A==B」是预期结果，不能作为「无影子 CR3」的判据；
 *       它只用于确认手动步进实现正确。真正的判据是「同一页表下，
 *       一部分字段实时刷新、另一部分不动」——影子页表是 PTE/4K 粒度，
 *       做不到在同一地址空间里一部分 stale、一部分 live。
 *
 * 输出统计行：
 *   [dtbstat] ms=<采样时长> samples=<次数> mismatch=<A!=B 次数>
 *             a_chg=<A 变化次数> b_chg=<B 变化次数>
 *             b_fail=<B 读失败次数> a_fail=<A 失败次数>
 * 只读诊断，不改动任何业务路径。
 */

#define DTBCHECK_MAXSAMP 200

static VOID DtbCheckRun(PEPROCESS proc, U64 va, ULONG totalMs)
{
    UCHAR aPrev[16] = { 0 }, bPrev[16] = { 0 }, aCur[16], bCur[16];
    UCHAR havePrev = 0, haveBPrev = 0;
    SIZE_T got = 0;
    U64 dtb;
    ULONG elapsed = 0, samples = 0;
    ULONG mism = 0, aChg = 0, bChg = 0, bFail = 0, aFail = 0;
    ULONG stepMs = totalMs / DTBCHECK_MAXSAMP;
    int i;

    if (!proc) { K("[dtbcheck] no target process\n"); return; }
    if (totalMs < 200) totalMs = 200;
    if (totalMs > 60000) totalMs = 60000;
    if (stepMs < 10) stepMs = 10;

    dtb = TargetDtb(proc);
    KF("[dtbcheck] va=0x%llX  dtb=0x%llX (EPROCESS+0x28)  ms=%lu step=%lu\n",
       va, dtb, totalMs, stepMs);
    KF("[dtbcheck] dtn low12=0x%llX  pagewalk uses (dtb & ~0xFFF)\n",
       dtb & 0xFFFULL);
    KF("[dtbcheck] mmCopyMemory=%p  physReadOn=%d\n",
       (PVOID)g_mmCopyMemoryX, g_physReadOn);

    /* 同 4KB 页内相邻地址对照：va+8 / va+0x40 / va+0x100 各采一次 */
    {
        UCHAR pa[16], pb[16];
        U64 offs[3] = { 8, 0x40, 0x100 };
        int k;
        for (k = 0; k < 3; k++) {
            SIZE_T g2 = 0;
            RtlZeroMemory(pa, 16); RtlZeroMemory(pb, 16);
            if (NT_SUCCESS(MmCopyVirtualMemory(proc,
                    (PVOID)(ULONG_PTR)(va + offs[k]), PsGetCurrentProcess(),
                    pa, 16, KernelMode, &g2)) &&
                g_mmCopyMemoryX && dtb && MemReadPhys(va + offs[k], pb, 16)) {
                int same2 = (RtlCompareMemory(pa, pb, 16) == 16);
                KF("[dtbcheck] neighbor +0x%llX identical=%d\n",
                   offs[k], same2);
            }
        }
    }

    while (elapsed < totalMs) {
        BOOLEAN okA = FALSE, okB = FALSE;

        got = 0;
        okA = NT_SUCCESS(MmCopyVirtualMemory(proc, (PVOID)(ULONG_PTR)va,
                                             PsGetCurrentProcess(), aCur, 16,
                                             KernelMode, &got));
        okB = (g_mmCopyMemoryX && dtb) ? MemReadPhys(va, bCur, 16) : FALSE;

        if (okA && okB) {
            if (RtlCompareMemory(aCur, bCur, 16) != 16) mism++;
        } else if (okA != okB) {
            mism++;
        }
        if (!okA) aFail++;
        if (!okB) bFail++;

        if (havePrev && okA && RtlCompareMemory(aCur, aPrev, 16) != 16) aChg++;
        if (haveBPrev && okB && RtlCompareMemory(bCur, bPrev, 16) != 16) bChg++;

        if (okA) { RtlCopyMemory(aPrev, aCur, 16); havePrev = 1; }
        if (okB) { RtlCopyMemory(bPrev, bCur, 16); haveBPrev = 1; }

        samples++;
        if (samples >= DTBCHECK_MAXSAMP) break;

        {
            LARGE_INTEGER d;
            d.QuadPart = -(LONGLONG)stepMs * 10000LL;
            KeDelayExecutionThread(KernelMode, FALSE, &d);
        }
        elapsed += stepMs;
    }

    KF("[dtbstat] ms=%lu samples=%lu mismatch=%lu a_chg=%lu b_chg=%lu "
       "a_fail=%lu b_fail=%lu\n",
       elapsed, samples, mism, aChg, bChg, aFail, bFail);
    if (mism == 0 && aChg > 0 && bChg > 0)
        K("[dtbstat] RESULT: A==B across samples, both saw changes\n");
    else if (mism > 0)
        K("[dtbstat] RESULT: mismatch seen (A!=B)\n");
    else
        K("[dtbstat] RESULT: no change observed (value static or reads failed)\n");
}

/* 兼容旧用法：不带时长参数时默认 5000ms */
static VOID DtbCheck(PEPROCESS proc, U64 va)
{
    DtbCheckRun(proc, va, 5000);
}
