"""crop_zoom.py -- crop a region of a capture and upscale it for inspection."""

import sys

import cv2

src = sys.argv[1] if len(sys.argv) > 1 else r"obj\ovl_vis.png"
x0, y0, x1, y1 = (int(v) for v in (sys.argv[2:6] if len(sys.argv) > 5
                                   else (820, 380, 1030, 660)))
scale = float(sys.argv[6]) if len(sys.argv) > 6 else 3.0
out = sys.argv[7] if len(sys.argv) > 7 else r"obj\zoom.png"

img = cv2.imread(src)
if img is None:
    print("cannot read", src)
    raise SystemExit(1)
crop = img[y0:y1, x0:x1]
z = cv2.resize(crop, None, fx=scale, fy=scale,
               interpolation=cv2.INTER_NEAREST)
cv2.imwrite(out, z)
print(f"{src}[{x0}:{x1},{y0}:{y1}] x{scale} -> {out}  {z.shape[1]}x{z.shape[0]}")
