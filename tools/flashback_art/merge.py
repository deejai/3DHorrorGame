"""Adds only the new person from a new picture to the last good one, for when adding a person changed somebody else.
usage: python3 merge.py good.png new.png out.png x0 y0 x1 y1 [all]     (where the new person is, in 0..1)
Finds people with Robust Video Matting (rvm_mobilenetv3_fp32.onnx, set RVM_MODEL to its path; needs onnxruntime).
People who were already in the good picture stay in front. With "all", the whole area is taken, not just the person."""
import os, sys
import cv2, numpy as np, onnxruntime as ort
MODEL = os.environ.get("RVM_MODEL", os.path.expanduser("~/.cache/fmvgame/models/rvm_resnet50_fp32.onnx"))
net = ort.InferenceSession(MODEL, providers=["CPUExecutionProvider"])

def people(img):
    x = cv2.cvtColor(img, cv2.COLOR_BGR2RGB).astype(np.float32).transpose(2, 0, 1)[None] / 255; z = np.zeros((1, 1, 1, 1), np.float32); r = [z] * 4
    for _ in range(3): _, a, *r = net.run(None, {"src": x, "r1i": r[0], "r2i": r[1], "r3i": r[2], "r4i": r[3], "downsample_ratio": np.array([0.6], np.float32)})
    return a[0, 0]

good, new = cv2.imread(sys.argv[1]), cv2.imread(sys.argv[2]); h, w = good.shape[:2]; new = cv2.resize(new, (w, h)); x0, y0, x1, y1 = (float(v) for v in sys.argv[4:8])
k = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))
area = np.zeros((h, w), np.float32); area[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w)] = 1; area = cv2.GaussianBlur(area, (0, 0), 3)
there = cv2.GaussianBlur((people(good) > 0.5).astype(np.float32), (0, 0), 1.0)
added = np.ones((h, w), np.float32) if sys.argv[8:] == ["all"] else cv2.GaussianBlur(cv2.dilate((people(new) > 0.35).astype(np.float32), k(7)), (0, 0), 2.0)
m = area * added * (1 - there)
cv2.imwrite(sys.argv[3], (good * (1 - m[..., None]) + new * m[..., None]).clip(0, 255).astype(np.uint8)); cv2.imwrite(sys.argv[3].replace(".png", "_mask.png"), (m * 255).astype(np.uint8))
print("new person covers %.1f%% of the picture" % (100 * m.mean()))
