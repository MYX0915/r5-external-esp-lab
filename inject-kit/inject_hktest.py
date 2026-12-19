"""inject_hktest.py -- 用驱动的 injpid 把 hktest.dll 注入游戏进程

injpid <pid> <lla_hex> <path_hex>
  pid        : 游戏 PID
  lla_hex    : LdrLoadDll 的地址（十六进制，前面不加 0x）
  path_hex   : DLL 全路径的 ASCII 字节，每个字节两位数十六进制（无空格）
"""
import os
import sys

sys.path.insert(0, r"E:\Users\MYX\Desktop\test-game\inject-kit")
from probe_bones import send


def main():
    pid = int(sys.argv[1]) if len(sys.argv) > 1 else 10820
    lla = sys.argv[2] if len(sys.argv) > 2 else "7FFFAF52E550"
    dll = sys.argv[3] if len(sys.argv) > 3 else r"E:\Users\MYX\Desktop\test-game\inject-kit\bin\hktest.dll"
    hexpath = dll.encode("ascii").hex()
    cmd = "injpid %u %s %s\r\n" % (pid, lla, hexpath)
    print("cmd len=%d : %s..." % (len(cmd), cmd[:80]))
    send(cmd)
    print("sent")


if __name__ == "__main__":
    main()
