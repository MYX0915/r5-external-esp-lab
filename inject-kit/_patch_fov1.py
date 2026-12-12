import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 全局：实时 tan(FOV/2)
anchor = "static float g_fovH     = 106.1f;"
assert s.count(anchor) == 1
s = s.replace(anchor,
              anchor + """
/* 实时投影缩放：游戏在 *(base+0x5269E40)+0xD0 存 tan(FOV/2)，
 * 不开镜 1.3333 (=tan(106.3/2))，开镜按倍率压小（实测 0.9395）。
 * 用它做 W2S，开镜/变倍自动跟随，框不再相对缩小。 */
static volatile LONG g_tanHRaw = 0;   /* 浮点位模式，0 = 无效 */
static volatile LONG g_tanHTick = 0;  /* 写入时刻 */""")

# 2) W2S 投影处改用实时值
old_proj = """        const float fovRad = g_fovH * 3.14159265f / 180.0f;"""
new_proj = """        float tanH = 0.0f;
        {
            LONG bits = g_tanHRaw;
            LONG when = g_tanHTick;
            if (bits && when && (LONG)(GetTickCount() - when) < 500) {
                float v;
                memcpy(&v, &bits, 4);
                if (v > 0.05f && v < 8.0f) tanH = v;
            }
        }
        const float fovRad = (tanH > 0.0f)
                                 ? (2.0f * atanf(tanH))
                                 : (g_fovH * 3.14159265f / 180.0f);"""
assert s.count(old_proj) == 1
s = s.replace(old_proj, new_proj)

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("W2S uses live tan(FOV/2)")
