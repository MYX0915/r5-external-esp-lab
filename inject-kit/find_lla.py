"""find_lla.py -- 从游戏进程 PEB 找到 ntdll 基址，再解析导出表找到 LdrLoadDll 地址

PEB 结构（x64）：
  +0x18  Ldr          (PPEB_LDR_DATA)
前导: PEB->Ldr->InLoadOrderModuleList (+0x10) 是 LDR_DATA_TABLE_ENTRY 的链表
  条目里：
    +0x30  DllBase
    +0x58  BaseDllName.Length (USHORT)
    +0x60  BaseDllName.Buffer (PWCHAR)
    +0x40  FullDllName
然后 ntdll 的 PE 头 -> 导出目录 -> 找 "LdrLoadDll" 的 RVA -> 加基址。
"""
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch


def rd(addr, n):
    r = read_batch([(addr, n)], timeout=3.0, tries=1)[0]
    if not r or len(r) < n:
        raise RuntimeError("read fail @0x%X len %d" % (addr, n))
    return r


def u16(b, o): return struct.unpack_from("<H", b, o)[0]
def u32(b, o): return struct.unpack_from("<I", b, o)[0]
def u64(b, o): return struct.unpack_from("<Q", b, o)[0]


def wstr(addr, nbytes):
    if not addr or not nbytes:
        return ""
    return rd(addr, nbytes).decode("utf-16-le", "replace")


def main():
    peb = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x3FD000
    print("PEB 0x%X" % peb)

    ldr = u64(rd(peb + 0x18, 8), 0)
    print("Ldr 0x%X" % ldr)

    head = ldr + 0x10   # InLoadOrderModuleList
    first = u64(rd(head, 8), 0)     # Flink -> 第一个 LDR_DATA_TABLE_ENTRY (entry 起点是 InLoadOrderLinks)
    cur = first
    found = []
    for i in range(256):
        if cur == head or cur == 0:
            break
        e = rd(cur, 0x80)
        base = u64(e, 0x30)
        nlen = u16(e, 0x58)
        nbuf = u64(e, 0x60)
        name = ""
        if nbuf and nlen:
            try:
                name = wstr(nbuf, nlen)
            except Exception:
                name = "?"
        found.append((name, base))
        if name.lower().endswith("ntdll.dll"):
            print("FOUND ntdll:", name, "base=0x%X" % base)
        # 下一个
        cur = u64(e, 0x00)
    print("modules:", len(found))
    for n, b in found[:12]:
        print("  %-40s 0x%X" % (n, b))

    # 找 ntdll
    nt = next((b for n, b in found if n.lower().endswith("ntdll.dll")), 0)
    if not nt:
        print("ntdll not found")
        return

    # 解析导出表
    hdr = rd(nt, 0x1000)
    e_lfanew = u32(hdr, 0x3C)
    dd = e_lfanew + 24 + 0x70   # DataDirectory 起点 (PE32+ optional header 有 0x70 偏移?)
    # PE32+: optional header 起始 = e_lfanew+24
    # DataDirectory 在 optional header + 0x70 (112)
    exp_dir_rva = u32(hdr, e_lfanew + 24 + 0x70)
    exp_dir_size = u32(hdr, e_lfanew + 24 + 0x74)
    print("export dir rva=0x%X size=0x%X" % (exp_dir_rva, exp_dir_size))

    ed = rd(nt + exp_dir_rva, 40)
    nfunc = u32(ed, 0x14)
    nname = u32(ed, 0x18)
    afunc = u32(ed, 0x1C)
    anames = u32(ed, 0x20)
    aords = u32(ed, 0x24)
    print("nfunc=%d nname=%d" % (nfunc, nname))

    names = rd(nt + anames, nname * 4)
    ords = rd(nt + aords, nname * 2)
    funcs = rd(nt + afunc, nfunc * 4)
    for i in range(nname):
        nrva = u32(names, i * 4)
        nm = rd(nt + nrva, 64).split(b"\0")[0].decode("ascii", "replace")
        if nm == "LdrLoadDll":
            o = u16(ords, i * 2)
            frva = u32(funcs, o * 4)
            print("LdrLoadDll: name_idx=%d ord=%d rva=0x%X addr=0x%X" %
                  (i, o, frva, nt + frva))
            return
    print("LdrLoadDll not found")


if __name__ == "__main__":
    main()
