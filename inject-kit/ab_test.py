import sys, time, numpy as np, onnxruntime as ort
sys.path.insert(0, "bin")
from yolo_esp import letterbox_blob
import dxcam

M = r"E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx"
so = ort.SessionOptions(); so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
s = ort.InferenceSession(M, so, providers=["DmlExecutionProvider","CPUExecutionProvider"])
n = s.get_inputs()[0].name
s.run(None, {n: np.zeros((1,3,640,640), dtype=np.float32)})

cam = dxcam.create(region=(0,0,1920,1080), output_color="BGR")
cam.start(target_fps=60, video_mode=True)
time.sleep(1.0)
img = None
for _ in range(20):
    img = cam.get_latest_frame()
    if img is not None: break
    time.sleep(0.02)
print("  抓到帧", img is not None)

# A) dxcam 运行中测推理
ts = []
for _ in range(20):
    img = cam.get_latest_frame()
    if img is None: img = cam.get_latest_frame()
    t0 = time.perf_counter()
    blob, _, _, _ = letterbox_blob(img, 640)
    s.run(None, {n: blob})
    ts.append((time.perf_counter()-t0)*1000)
ts.sort()
print(f"  A) dxcam 采集运行中   推理中位 {ts[len(ts)//2]:6.1f}ms  最小 {ts[0]:6.1f}  → {1000/ts[len(ts)//2]:.0f} fps")

# B) 停止 dxcam 后测推理（用同一帧）
cam.stop(); cam.release()
del cam
time.sleep(1.0)
ts = []
for _ in range(20):
    t0 = time.perf_counter()
    blob, _, _, _ = letterbox_blob(img, 640)
    s.run(None, {n: blob})
    ts.append((time.perf_counter()-t0)*1000)
ts.sort()
print(f"  B) dxcam 已停止       推理中位 {ts[len(ts)//2]:6.1f}ms  最小 {ts[0]:6.1f}  → {1000/ts[len(ts)//2]:.0f} fps")
