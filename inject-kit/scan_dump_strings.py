"""scan_dump_strings.py -- 在 PAGEDU64 dump 里搜驱动/模块名（ASCII + UTF-16）

目的：看故障时系统加载了哪些驱动模块（尤其是否含我们的 mdump、第三方驱动）。
"""
import re
import sys

path = sys.argv[1] if len(sys.argv) > 1 else r"E:\Users\MYX\AppData\Local\Temp\dmp_1723.dmp"
data = open(path, "rb").read()
print("size:", len(data))

# 1) ASCII 的 .sys
pat_a = re.compile(rb"[A-Za-z0-9_\-\.]{3,40}\.sys", re.I)
# 2) UTF-16LE 的 .sys
pat_u = re.compile(rb"(?:[A-Za-z0-9_\-]\x00){3,40}\.\x00s\x00y\x00s\x00", re.I)

names = {}
for m in pat_a.finditer(data):
    s = m.group(0).decode("ascii", "replace")
    names[s] = names.get(s, 0) + 1
for m in pat_u.finditer(data):
    try:
        s = m.group(0).decode("utf-16-le", "replace")
    except Exception:
        continue
    names[s] = names.get(s, 0) + 1

print("distinct .sys names:", len(names))
for n, c in sorted(names.items(), key=lambda kv: -kv[1])[:400]:
    print("  %-50s x%d" % (n, c))

# 3) 找 ntoskrnl 之类的核心模块名（无 .sys 后缀的常见写法）
for probe in (b"ntoskrnl", b"mdump", b"WdFilter", b"ci.dll"):
    cnt = data.count(probe)
    print("count %-12s = %d" % (probe.decode(), cnt))
