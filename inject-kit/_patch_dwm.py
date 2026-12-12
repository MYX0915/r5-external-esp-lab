import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# 1) 链接 dwmapi
if "dwmapi.lib" not in s:
    anchor = "#pragma comment(lib, \"d3d11.lib\")"
    if anchor in s:
        s = s.replace(anchor, anchor + "\n#pragma comment(lib, \"dwmapi.lib\")", 1)
        print("linked dwmapi")

# 2) 两处 Present 前加 DwmFlush
s = s.replace("""        ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        g_sc->Present(0, 0);
        return;""",
              """        ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        DwmFlush();          /* 与桌面合成器同节拍，消除分层窗口的合成抖动 */
        g_sc->Present(0, 0);
        return;""")

n_present = s.count("g_sc->Present(0, 0);")
s = s.replace("""        ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        g_sc->Present(0, 0);""",
              """        ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        DwmFlush();          /* 与桌面合成器同节拍，消除分层窗口的合成抖动 */
        g_sc->Present(0, 0);""")
print("present sites total:", n_present, " now with DwmFlush:", s.count("DwmFlush()"))

# 3) 速度加 EMA 平滑，减少采样噪声导致的微抖
s = s.replace("""                                    if (nx * nx + ny * ny < 1200.0f * 1200.0f) {
                                        ovx = nx; ovy = ny; ovz = nz;
                                    }""",
              """                                    if (nx * nx + ny * ny < 1200.0f * 1200.0f) {
                                        /* EMA 平滑：单次采样噪声会让框微抖 */
                                        static float evx = 0, evy = 0, evz = 0;
                                        static unsigned long long eInst2 = 0;
                                        if (eInst2 != eInst[i]) {
                                            eInst2 = eInst[i];
                                            evx = nx; evy = ny; evz = nz;
                                        } else {
                                            evx = evx * 0.6f + nx * 0.4f;
                                            evy = evy * 0.6f + ny * 0.4f;
                                            evz = evz * 0.6f + nz * 0.4f;
                                        }
                                        ovx = evx; ovy = evy; ovz = evz;
                                    }""")

io.open(p, "w", encoding="utf-8", newline="").write(s)
print("patched")
