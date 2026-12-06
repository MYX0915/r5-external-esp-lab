import sys, numpy as np, onnxruntime as ort, cv2
sys.path.insert(0, r'bin')
from yolo_esp import letterbox_blob, nms, MODEL

img = cv2.imread(r'obj\capture_test.png')
so = ort.SessionOptions(); so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
s = ort.InferenceSession(MODEL, so, providers=['DmlExecutionProvider','CPUExecutionProvider'])
name = s.get_inputs()[0].name
blob, scale, px, py = letterbox_blob(img, 640)
out = s.run(None, {name: blob})[0]
pred = out[0].T
cs = pred[:,4:6]; cid = cs.argmax(1); conf = cs.max(1)
for thr in (0.25, 0.40, 0.55):
    m = conf >= thr
    print(f'  conf>={thr}: 候选 {int(m.sum())}')
m = conf >= 0.40
p = pred[m]; c = cid[m]; sc = conf[m]
cx,cy,bw,bh = p[:,0],p[:,1],p[:,2],p[:,3]
x0=(cx-bw/2-px)/scale; y0=(cy-bh/2-py)/scale
x1=(cx+bw/2-px)/scale; y1=(cy+bh/2-py)/scale
boxes = np.stack([x0,y0,x1,y1],1)
keep=[]
for k in (0,1):
    idx = np.where(c==k)[0]
    if idx.size:
        sub = nms(boxes[idx], sc[idx], 0.5)
        keep.extend(idx[sub].tolist())
names={0:'diren',1:'duiyou'}
print(f'\n  NMS 后 {len(keep)} 个目标:')
vis = img.copy()
for i in sorted(keep, key=lambda q:-sc[q]):
    col = (0,0,255) if int(c[i])==0 else (255,160,0)
    print(f'    {names[int(c[i])]:7s} conf={sc[i]:.3f}  ({x0[i]:.0f},{y0[i]:.0f})-({x1[i]:.0f},{y1[i]:.0f})  {x1[i]-x0[i]:.0f}x{y1[i]-y0[i]:.0f}')
    cv2.rectangle(vis,(int(x0[i]),int(y0[i])),(int(x1[i]),int(y1[i])),col,3)
cv2.imwrite(r'obj\yolo_live_test.png', vis)
print('\n  预览: obj\\yolo_live_test.png')
