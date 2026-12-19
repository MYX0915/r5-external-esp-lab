"""find_ldr.py -- 从游戏进程 PEB 找 ntdll 基址，并解析其导出表找到 LdrLoadDll 地址

驱动命令：rdm <n> <addrHex> <len>...   (批量读，二进制返回)
我们直接用 probe_bones.read_batch 即可。
"""
import struct
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import read_batch

# 从 kmaplog 取当前进程的 local/模块基址（用于 sanity）
KLOG = r"C:\ProgramData\kmaplog.txt"


def modbase():
    for l in reversed(open(KLOG, encoding="utf-8", errors="replace").read().splitlines()):
        if "mb=0x" in l:
            return int(l.split("mb=0x")[1].split()[0], 16)
    return 0


def u64(b, o):
    return struct.unpack_from("<Q", b, o)[0]


def u32(b, o):
    return struct.unpack_from("<I", b, o)[0]


def u16(b, o):
    return struct.unpack_from("<H", b, o)[0]


def read(addr, n):
    r = read_batch([(addr, n)], timeout=3.0, tries=1)[0]
    return r


def cstr17(addr, n=64):
    b = read(addr, n)
    if not b:
        return ""
    s = b.split(b"\0")[0].decode("utf-16-le", "replace")
    return s


def find_ntdll(pidsz=0):
    """走 PEB -> Ldr -> InLoadOrderModuleList，找 ntdll.dll 的 DllBase"""
    # 先拿 PEB：需要 TEB->PEB。游戏进程的 TEB 不易得；
    # 但驱动已经能读游戏模块（mb），我们也可以从模块里找。
    # 另一个路：驱动 `peb` 命令会打印 peb 地址；或者：PEB 地址存在
    # EPROCESS->Peb 里。这里先用一个已知读得到的方式：
    # 从 mb 的导入表里找 ntdll.dll 的函数（不直接给基址）。
    #
    # 简单办法：读游戏的 PEB。驱动有 LogPeb 能拿，但没有把它写进可读的地方。
    # 于是：用 ntdll 的 LdrLoadDll 导出地址——它在任何进程里都是 ntdll 的
    # 同一个偏移。可以读游戏进程里已经加载的 ntdll：先找 PEB。
    return 0


def main():
    mb = modbase()
    print("game module base 0x%X" % mb)
    if not mb:
        print("no mb")
        return

    # ---- 找 PEB：通过 TEB 不易；改用已知 PEB 地址读法：
    # EPROCESS->Peb 偏移在 Win11 24H2 是 0x530（可能变化）。
    # 我们没有 EPROCESS 指针，跳不过。
    #
    # 但另一条路：驱动里已经读到了 peb（LogPeb 打印过 "[inject] peb=0x..."）。
    # 去看看 kmaplog 里有没有。
    print("(see kmaplog '[inject] peb=' line)")


if __name__ == "__main__":
    main()
