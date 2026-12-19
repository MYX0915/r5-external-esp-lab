import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\dtbrun.py"
s = io.open(p, encoding="utf-8").read()

old = '''            b = read_batch([(q + 0x330, 4)], timeout=0.3, tries=1)[0]
            if not b:
                continue
            hp = struct.unpack("<i", b)[0]
            if 0 < hp <= 200:
                return q'''

new = '''            # 再校验 signifier 以 player/npc_ 开头，避免选到随机对象
            sp = read_batch([(q + 0x478, 8)], timeout=0.3, tries=1)[0]
            if not sp:
                continue
            sm = struct.unpack("<Q", sp)[0]
            if not (0x10000 < sm < 0x7FFFFFFFFFFF):
                continue
            nm = read_batch([(sm, 16)], timeout=0.3, tries=1)[0]
            if not nm or not (nm.startswith(b"player") or nm.startswith(b"npc_")):
                continue
            b = read_batch([(q + 0x330, 4)], timeout=0.3, tries=1)[0]
            if not b:
                continue
            hp = struct.unpack("<i", b)[0]
            if 0 < hp <= 200:
                return q'''

assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("first_enemy filter fixed")
