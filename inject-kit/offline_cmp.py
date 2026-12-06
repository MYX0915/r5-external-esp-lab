import sys, numpy as np, onnxruntime as ort, cv2
sys.path.insert(0, 'bin')
from yolo_esp import letterbox_blob, nms
img = cv2.imread(r'obj\capture_test.png')
print('  image', img.shape)
for tag, path, size in [('320','E:/Users/MYX/Desktop/apex-yolo/models/person_320.onnx',320),
                        ('416','E:/Users/MYX/Desktop/apex-yolo/models/person_416.onnx',416),
                        ('640','E:/Users/MYX/Desktop/apex-yolo/models/person_640.onnx',640)]:
    so = ort.SessionOptions(); so.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
    s = ort.InferenceSession(path, so, providers=['DmlExecutionProvider','CPUExecutionProvider'])
    n = s.get_inputs()[0].name
    blob, scale, px, py = letterbox_blob(img, size)
    out = s.run(None, {n: blob})[0]
    pred = out[0].T
    nc = pred.shape[1]-4
    cs = pred[:,4:4+nc]; cid = cs.argmax(1); conf = cs.max(1)
    for thr in (0.25, 0.40):
        m = conf >= thr
        if not m.any():
            print(f'  {tag}  conf>={thr}: 0 个'); continue
        p=pred[m]; c=cid[m]; sc=conf[m]
        cx,cy,bw,bh = p[:,0],p[:,1],p[:,2],p[:,3]
        x0=(cx-bw/2-px)/scale; y0=(cy-bh/2-py)/scale
        x1=(cx+bw/2-px)/scale; y1=(cy+bh/2-py)/scale
        boxes=np.stack([x0,y0,x1,y1],1)
        keep=[]
        for k in range(nc):
            idx=np.where(c==k)[0]
            if idx.size:
                sub=nms(boxes[idx],sc[idx],0.5); keep.extend(idx[sub].tolist())
        print(f'  {tag}  conf>={thr}: NMS 后 {len(keep)} 个  top conf={sorted(sc[keep])[::-1][:4]}')
