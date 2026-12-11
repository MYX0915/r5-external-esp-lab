/* ================= 页表步进诊断（命令：pa <hexVa>）=================
 * 逐级打印 PML4E / PDPTE / PDE / PTE 与最终 PA，用来定位
 * 「arena 页读不到」到底是 DTB 错、某级不存在，还是物理读失败。
 */
static VOID PaTest(PEPROCESS proc, U64 va)
{
    U64 dtb = TargetDtb(proc);
    U64 e, table, pa = 0;
    BOOLEAN ok;

    KF("[pa] va=0x%llX dtb=0x%llX copy=%p\n", va, dtb, (PVOID)g_mmCopyMemoryX);
    if (!dtb) { K("[pa] dtb=0 -> EPROCESS+0x28 不是 DirectoryTableBase\n"); return; }

    table = dtb & PTE_PFN_MASK;
    e = PageTableEntry(table, (ULONG)((va >> 39) & 0x1FF));
    KF("[pa] pml4e=0x%llX (base tab 0x%llX idx %lu)\n", e, table,
       (ULONG)((va >> 39) & 0x1FF));
    if (!(e & 1)) { K("[pa] PML4E 不存在\n"); return; }

    table = e & PTE_PFN_MASK;
    e = PageTableEntry(table, (ULONG)((va >> 30) & 0x1FF));
    KF("[pa] pdpte=0x%llX\n", e);
    if (!(e & 1)) { K("[pa] PDPTE 不存在\n"); return; }
    if (e & 0x80) { K("[pa] 1GB 大页\n"); }
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 21) & 0x1FF));
    KF("[pa] pde=0x%llX\n", e);
    if (!(e & 1)) { K("[pa] PDE 不存在\n"); return; }
    if (e & 0x80) { K("[pa] 2MB 大页\n"); }
    table = e & PTE_PFN_MASK;

    e = PageTableEntry(table, (ULONG)((va >> 12) & 0x1FF));
    KF("[pa] pte=0x%llX\n", e);
    if (!(e & 1)) { K("[pa] PTE 不存在（这页没映射）\n"); return; }

    ok = VaToPa(va, &pa);
    KF("[pa] VaToPa ok=%d pa=0x%llX\n", (int)ok, pa);
    if (ok) {
        UCHAR b[16];
        RtlZeroMemory(b, sizeof(b));
        if (PhysReadBytes(pa, b, sizeof(b)))
            KF("[pa] phys read OK: %02X %02X %02X %02X %02X %02X %02X %02X\n",
               b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7]);
        else
            K("[pa] phys read FAIL（物理读失败）\n");
    }
}
