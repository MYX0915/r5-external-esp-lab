/* ================= 物理读兜底（等价 KDU 的 OP_PREAD）=================
 * 背景：arena 槽等页在 MmCopyVirtualMemory 路径下直接失败（实测
 *       *(lp+0x170)=0x1E1B80002D64 整页读不到，而模块基址/实体结构正常），
 *       必须按目标进程 CR3 手动翻译 VA -> PA 再读物理内存。
 *
 * 做法：动态解析 MmCopyMemory，用 MM_COPY_MEMORY_PHYSICAL 读页表与数据；
 *       四级步进，支持 1GB / 2MB 大页。
 * 触发：只在虚拟路径失败时兜底，成功路径零开销。
 */

typedef struct _MM_COPY_ADDR_X {
    union {
        PVOID         VirtualAddress;
        LARGE_INTEGER PhysicalAddress;
    } u;
} MM_COPY_ADDR_X;

typedef NTSTATUS (NTAPI *PFN_MMCOPYMEMORY_X)(PVOID Target, MM_COPY_ADDR_X Source,
                                             SIZE_T NumberOfBytes, ULONG Flags,
                                             PSIZE_T NumberOfBytesTransferred);

#define MM_COPY_MEMORY_PHYSICAL_X 0x00000001UL
#define PTE_PFN_MASK              0x000FFFFFFFFFF000ULL

static PFN_MMCOPYMEMORY_X g_mmCopyMemoryX = NULL;
static BOOLEAN  g_mmCopyTried = FALSE;
static PEPROCESS g_dtbProc = NULL;
static U64       g_dtbVal  = 0;

static PFN_MMCOPYMEMORY_X ResolveMmCopyMemory(VOID)
{
    UNICODE_STRING name;
    /* 名字拆开拼，避免明文出现在镜像里 */
    static const WCHAR part1[] = { 'M','m','C','o','p','y','M','e',0 };
    static const WCHAR part2[] = { 'm','o','r','y',0 };
    WCHAR full[32];
    ULONG i = 0, j = 0;

    while (part1[i] && i < 24) { full[i] = part1[i]; i++; }
    while (part2[j] && i < 30) { full[i++] = part2[j++]; }
    full[i] = 0;

    RtlInitUnicodeString(&name, full);
    return (PFN_MMCOPYMEMORY_X)MmGetSystemRoutineAddress(&name);
}

static BOOLEAN PhysReadBytes(U64 pa, PVOID dst, SIZE_T len)
{
    MM_COPY_ADDR_X src;
    SIZE_T got = 0;

    if (!g_mmCopyMemoryX) return FALSE;
    src.u.PhysicalAddress.QuadPart = (LONGLONG)pa;
    if (!NT_SUCCESS(g_mmCopyMemoryX(dst, src, len, MM_COPY_MEMORY_PHYSICAL_X, &got)))
        return FALSE;
    return got >= len;
}

static U64 PageTableEntry(U64 tablePa, ULONG index)
{
    U64 e = 0;
    if (!PhysReadBytes(tablePa + (U64)index * 8, &e, 8)) return 0;
    return e;
}

static BOOLEAN VaToPa(U64 va, U64* outPa)
{
    U64 e, table;

    if (!g_dtbVal || !outPa) return FALSE;
    table = g_dtbVal & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 39) & 0x1FF));      /* PML4E */
    if (!(e & 1)) return FALSE;
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 30) & 0x1FF));      /* PDPTE */
    if (!(e & 1)) return FALSE;
    if (e & 0x80) {                                              /* 1GB 大页 */
        *outPa = (e & 0x000FFFFFC0000000ULL) | (va & 0x3FFFFFFFULL);
        return TRUE;
    }
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 21) & 0x1FF));      /* PDE */
    if (!(e & 1)) return FALSE;
    if (e & 0x80) {                                              /* 2MB 大页 */
        *outPa = (e & 0x000FFFFFFFE00000ULL) | (va & 0x1FFFFFULL);
        return TRUE;
    }
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 12) & 0x1FF));      /* PTE */
    if (!(e & 1)) return FALSE;
    *outPa = (e & PTE_PFN_MASK) | (va & 0xFFFULL);
    return TRUE;
}

/* 跨页读：逐 4KB 翻译，页内不连续也能读 */
static BOOLEAN MemReadPhys(U64 va, PVOID dst, SIZE_T len)
{
    SIZE_T off = 0;

    while (off < len) {
        U64 pa = 0;
        SIZE_T chunk;
        if (!VaToPa(va + off, &pa)) return FALSE;
        chunk = 0x1000 - (SIZE_T)((va + off) & 0xFFF);
        if (chunk > len - off) chunk = len - off;
        if (!PhysReadBytes(pa, (PUCHAR)dst + off, chunk)) return FALSE;
        off += chunk;
    }
    return TRUE;
}

static U64 TargetDtb(PEPROCESS proc)
{
    if (proc != g_dtbProc) {
        g_dtbProc = proc;
        g_dtbVal = 0;
    }
    if (!g_dtbVal && proc) {
        __try {
            g_dtbVal = *(volatile U64*)((PUCHAR)proc + 0x28);   /* KPROCESS.DirectoryTableBase */
        }
        __except (1) {
            g_dtbVal = 0;
        }
    }
    return g_dtbVal;
}
