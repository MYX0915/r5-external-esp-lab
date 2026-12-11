import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\test\mdump.c"
s = io.open(p, encoding="utf-8").read()
block = io.open(r"E:\Users\MYX\Desktop\test-game\inject-kit\_ioctl_block.c",
                encoding="utf-8").read()

# 1) 代码块插到 DriverEntry 之前
anchor = "NTSTATUS DriverEntry(PDRIVER_OBJECT D, PUNICODE_STRING R)"
assert s.count(anchor) == 1
s = s.replace(anchor, block + "\n" + anchor)

# 2) DriverEntry 里调用设备创建（去掉 UNREFERENCED_PARAMETER(D)）
s = s.replace("    UNREFERENCED_PARAMETER(D); UNREFERENCED_PARAMETER(R);",
              "    UNREFERENCED_PARAMETER(R);")
s = s.replace("    ShmInit();\n    DeclareGen();",
              "    MdDevCreate(D);\n    ShmInit();\n    DeclareGen();")

# 3) 代号升到 40
s = s.replace("#define BUILD_GEN 39", "#define BUILD_GEN 40")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("ioctl patch applied, gen 40")
