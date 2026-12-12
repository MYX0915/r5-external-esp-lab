import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\loot_collect.py"
s = io.open(p, encoding="utf-8").read()

s = s.replace(
    'loot = [e for e in ents if e[6] == 1 and e[7].startswith("prop_survival")]',
    'loot = [e for e in ents if e[6] == 1]')

old_hdr = '    print("  距离    id     实例地址      世界坐标")'
new_hdr = '    print("  距离    id     实例地址      名字               世界坐标")'
s = s.replace(old_hdr, new_hdr)

old_row = """        print("  %5.1fm  %-6d 0x%-12X (%.0f, %.0f, %.0f)" %
              (d, lid, inst, x, y, z))"""
new_row = """        nm = name
        print("  %5.1fm  %-6d 0x%-12X %-18s (%.0f, %.0f, %.0f)" %
              (d, lid, inst, nm, x, y, z))"""
s = s.replace(old_row, new_row)

# rows 里也要带 name
s = s.replace("        rows.append((d, lid, inst, x, y, z))",
              "        rows.append((d, lid, inst, x, y, z, name))")
s = s.replace("    for d, lid, inst, x, y, z in rows:",
              "    for d, lid, inst, x, y, z, name in rows:")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("updated")
