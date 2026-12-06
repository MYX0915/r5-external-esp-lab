import sys, time, numpy as np, onnxruntime as ort
sys.path.insert(0, "bin")
from yolo_esp import letterbox_blob
from capture_bench import GdiCapture

cap = GdiCapture(0, 0, 1920, 1080)
img = None
for _ in range(5):
    img = cap.grab(); time.sleep(0.01)

M = r"E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx"
so = ort.SessionOptions(); so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
s = ort.InferenceSession(M, so, providers=["DmlExecutionProvider","CPUExecutionProvider"])
n = s.get_inputs()[0].name
s.run(None, {n: np.zeros((1,3,640,640), dtype=np.float32)})

ts = []
for _ in range(20):
    img = cap.grab()
    t0 = time.perf_counter()
    blob, sc, px, py = letterbox_blob(img, 640)
    s.run(None, {n: blob})
    ts.append((time.perf_counter()-t0)*1000)
ts.sort()
print(f"  GDI 抓屏 + 推理  中位 {ts[len(ts)//2]:.1f}ms  最小 {ts[0]:.1f}ms  → 最高 {1000/ts[0]:.0f} fps")
cap.close()
