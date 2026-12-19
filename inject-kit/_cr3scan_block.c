/* ================= cr3scan：物理扫描找真实 PML4 =================
 * 用法： cr3scan <hexVa>
 *
 * 思路（参考 hLunaaa 2025-04-25 "Bypassing CR3 Abuse with Physical R/W"）：
 *   遍历所有物理页，找「自引用 PML4 条目」→ 用已知 VA 走 4 级页表 →
 *   最终物理地址处是 'MZ' 就认为这张 PML4 属于该进程。
 *
 * 意义：如果游戏进程存在多张有效 PML4，则说明有 CR3 影子/多份页表；
 *       如果只有一张，且它与 EPROCESS.DirectoryTableBase 一致，则无影子。
 *
 * 只读：只用 PhysReadBytes（MmCopyMemory PHYSICAL）+ VaToPa。
 */

typedef struct _CR3RNG { U64 Base; U64 Len; } CR3RNG;
typedef struct _CR3RNGS {
    U64 NumberOfRuns;
    U64 Reserved;
    CR3RNG Run[1];
} CR3RNGS;

static BOOLEAN IsSelfRefPml4(U64 pa, ULONG* outIdx)
{
    ULONG i;
    U64 e;
    for (i = 0; i < 512; i++) {
        if (!PhysReadBytes(pa + (U64)i * 8, &e, 8)) return FALSE;
        if (!(e & 1)) continue;
        /* 自引用：entry 的 PFN 等于这一页自己的 PFN */
        if ((e & PTE_PFN_MASK) == pa) {
            if (outIdx) *outIdx = i;
            return TRUE;
        }
    }
    return FALSE;
}

/* 用给定 PML4 物理地址翻译 va；返回 0 表示失败 */
static U64 VaToPaWith(U64 pml4Pa, U64 va)
{
    U64 e, table = pml4Pa & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 39) & 0x1FF));
    if (!(e & 1)) return 0;
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 30) & 0x1FF));
    if (!(e & 1)) return 0;
    if (e & 0x80) return (e & 0x000FFFFFC0000000ULL) | (va & 0x3FFFFFFFULL);
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 21) & 0x1FF));
    if (!(e & 1)) return 0;
    if (e & 0x80) return (e & 0x000FFFFFFFE00000ULL) | (va & 0x1FFFFFULL);
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 12) & 0x1FF));
    if (!(e & 1)) return 0;
    return (e & PTE_PFN_MASK) | (va & 0xFFFULL);
}

static void Cr3Scan(PEPROCESS proc, U64 va)
{
    static CR3RNGS* pmr = NULL;
    U64 dtb;
    ULONG i, j, found = 0, tested = 0;

    dtb = TargetDtb(proc);
    KF("[cr3scan] va=0x%llX  EPROCESS.dtb=0x%llX\n", va, dtb);

    if (!g_mmCopyMemoryX) { K("[cr3scan] no MmCopyMemory\n"); return; }

    /* 物理内存范围（MmGetPhysicalMemoryRanges 非导出，用 MmGetPhysicalMemoryRanges）
     * 若拿不到，用保守范围 0..0x80000000 (2GB) 也可以，但慢。 */
    if (!pmr) {
        UNICODE_STRING fn;
        void* pfn;
        RtlInitUnicodeString(&fn, L"MmGetPhysicalMemoryRanges");
        pfn = MmGetSystemRoutineAddress(&fn);
        if (pfn) {
            typedef CR3RNGS* (*PFN)(VOID);
            pmr = ((PFN)pfn)();
        }
    }
    if (!pmr) {
        K("[cr3scan] MmGetPhysicalMemoryRanges unavailable -> using 0..0x80000000\n");
        {
            static CR3RNG one;
            static CR3RNGS fallback;
            one.Base = 0;
            one.Len = 0x80000000ULL;
            fallback.NumberOfRuns = 1;
            fallback.Run[0] = one;
            pmr = &fallback;
        }
    }

    KF("[cr3scan] physical runs=%llu\n", pmr->NumberOfRuns);

    for (i = 0; i < (ULONG)pmr->NumberOfRuns; i++) {
        U64 base = pmr->Run[i].Base;
        U64 len  = pmr->Run[i].Len;
        U64 it;
        for (it = base; it + 0x1000 <= base + len; it += 0x1000) {
            ULONG sr = 0;
            U64 pa, mz;
            if (!IsSelfRefPml4(it, &sr)) continue;
            tested++;
            pa = VaToPaWith(it, va);
            if (!pa) continue;
            if (!PhysReadBytes(pa & ~0xFFFULL, &mz, 2)) continue;
            if ((mz & 0xFFFF) == 0x5A4D) {   /* 'MZ' little-endian = 0x5A4D */
                found++;
                KF("[cr3scan] HIT pml4Pa=0x%llX selfIdx=%lu  va->pa=0x%llX  MZ=0x%X\n",
                   it, sr, pa, (ULONG)(mz & 0xFFFF));
            }
        }
    }

    KF("[cr3scan] done: candidates=%lu hits=%lu (va=0x%llX)\n", tested, found, va);
}
