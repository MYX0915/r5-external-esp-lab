import ctypes, ctypes.wintypes as wt, time, numpy as np, cv2, dxcam

u32 = ctypes.WinDLL("user32")
def find_game():
    found=[0]
    EP = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
    def cb(h,_):
        if not u32.IsWindowVisible(h): return True
        n=u32.GetWindowTextLengthW(h)
        if n<=0: return True
        b=ctypes.create_unicode_buffer(n+1); u32.GetWindowTextW(h,b,n+1)
        if "Apex Legends" in b.value: found[0]=h; return False
        return True
    u32.EnumWindows(EP(cb),0); return found[0]

h = find_game()
print('hwnd', hex(h) if h else 0)
if h:
    r = wt.RECT(); u32.GetClientRect(h, ctypes.byref(r))
    pt = wt.POINT(0,0); u32.ClientToScreen(h, ctypes.byref(pt))
    w, ht = r.right-r.left, r.bottom-r.top
    print(f'client rect = ({pt.x},{pt.y}) {w}x{ht}')
else:
    w = u32.GetSystemMetrics(0); ht = u32.GetSystemMetrics(1)
    pt = wt.POINT(0,0)
    print(f'no game window, using desktop {w}x{ht}')

cam = dxcam.create(region=(pt.x, pt.y, pt.x+w, pt.y+ht), output_color="BGR")
cam.start(target_fps=20, video_mode=True)
time.sleep(1.0)
img = None
for _ in range(40):
    img = cam.get_latest_frame()
    if img is not None: break
    time.sleep(0.02)
if img is None:
    print('!! no frame captured')
else:
    print('frame', img.shape, 'mean', float(img.mean()))
    cv2.imwrite(r'E:\Users\MYX\Desktop\test-game\inject-kit\obj\capture_test.png', img)
    print('saved obj\capture_test.png')
cam.stop(); cam.release()
