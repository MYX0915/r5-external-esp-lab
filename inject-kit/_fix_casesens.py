import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\sa_offscan_fast.py"
s = io.open(p, encoding="utf-8").read()

# 修：capstone 的 op_str 是小写 0x...
s = s.replace('if ins and ("0x%X" % off) in ins.op_str:',
              'if ins and ("0x%x" % off) in ins.op_str.lower():')
s = s.replace('if ins and ("0x%X" % off) in ins.op_str:',
              'if ins and ("0x%x" % off) in ins.op_str.lower():')
s = s.replace('if ins and ("0x%X" % off) in ins.op_str:',
              'if ins and ("0x%x" % off) in ins.op_str.lower():')

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("fixed case sensitivity; occurrences now:",
      s.count('("0x%x" % off) in ins.op_str.lower()'))
