import sys, time, numpy as np, onnxruntime as ort, cv2
sys.path.insert(0, 'bin')
from yolo_esp import letterbox_blob, nms

img = cv2.imread(r'obj\snap2.png')
print(f'  测试图 {img.shape}  （含 4 个假人）')
models = [
    ('apex 36MB', r'E:\Users\MYX\Desktop\apex-yolo\comeoutside-nophotos apex.onnx'),
    ('person_640 9MB', r'E:\Users\MYX\Desktop\apex-yolo\models\person_640.onnx'),
]
for tag, path in models:
    so = ort.SessionOptions()
    so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
    s = ort.InferenceSession(path, so, providers=['DmlExecutionProvider','CPUExecutionProvider'])
    n = s.get_inputs()[0].name
    shp = s.get_inputs()[0].shape
    size = shp[2] if isinstance(shp[2], int) else 640
    nc = s.get_outputs()[0].shape[1] - 4
    s.run(None, {n: np.zeros((1,3,size,size), dtype=np.float32)})
    blob, scale, px, py = letterbox_blob(img, size)
    ts = []
    for _ in range(10):
        t0 = time.perf_counter(); out = s.run(None, {n: blob})[0]; ts.append((time.perf_counter()-t0)*1000)
    ts.sort()
    pred = out[0].T
    cs = pred[:, 4:4+nc]; cid = cs.argmax(1); conf = cs.max(1)
    for thr in (0.15, 0.25, 0.40):
        m = conf >= thr
        if not m.any():
            print(f'  {tag:14s} conf>={thr}: 0'); continue
        p = pred[m]; c = cid[m]; sc = conf[m]
        cx,cy,bw,bh = p[:,0],p[:,1],p[:,2],p[:,3]
        x0=(cx-bw/2-px)/scale; y0=(cy-bh/2-py)/scale
        x1=(cx+bw/2-px)/scale; y1=(cy+bh/2-py)/scale
        boxes = np.stack([x0,y0,x1,y1],1)
        keep=[]
        for k in range(nc):
            idx = np.where(c==k)[0]
            if idx.size:
                keep.extend(idx[nms(boxes[idx], sc[idx], 0.5)].tolist())
        print(f'  {tag:14s} conf>={thr}: NMS后 {len(keep)} 个   conf: {[round(float(sc[i]),2) for i in keep]}')
    print(f'  {tag:14s} 推理中位 {ts[5]:.1f}ms  最小 {ts[0]:.1f}ms  → 最高 {1000/ts[0]:.0f} fps')
    print()
