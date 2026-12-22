"""Cuts a full-body figure out of its plain background and paints it, for the flat figures that stand in the house.
usage: python3 cutout.py photo.png out.png sepia|colour [eyes]     (needs the matting model, see merge.py; "eyes" also needs yunet.onnx, see faces.py)"""
import os, sys
import cv2, numpy as np, onnxruntime as ort
sys.argv, args = [sys.argv[0]], sys.argv[1:]
src, out, look, eyes = args[0], args[1], args[2], "eyes" in args[3:]
i = cv2.imread(src); h, w = i.shape[:2]
net = ort.InferenceSession(os.environ.get("RVM_MODEL", os.path.expanduser("~/.cache/fmvgame/models/rvm_resnet50_fp32.onnx")), providers=["CPUExecutionProvider"])
x = cv2.cvtColor(i, cv2.COLOR_BGR2RGB).astype(np.float32).transpose(2, 0, 1)[None] / 255; r = [np.zeros((1, 1, 1, 1), np.float32)] * 4
for _ in range(3): _, a, *r = net.run(None, {"src": x, "r1i": r[0], "r2i": r[1], "r3i": r[2], "r4i": r[3], "downsample_ratio": np.array([0.5], np.float32)})
a = a[0, 0]
# The background is plain, so anything that differs from it (a chair, a sheet) belongs to the figure too
bg = cv2.GaussianBlur(cv2.inpaint(cv2.resize(i, None, fx=.25, fy=.25), (cv2.dilate(cv2.resize((a > .05).astype(np.uint8), None, fx=.25, fy=.25, interpolation=cv2.INTER_NEAREST), np.ones((25, 25))) * 255), 5, cv2.INPAINT_TELEA), (0, 0), 12)
bg = cv2.resize(bg, (w, h)).astype(np.float32); d = np.abs(cv2.GaussianBlur(i, (0, 0), 1).astype(np.float32) - bg).max(axis=2); sat = cv2.cvtColor(i, cv2.COLOR_BGR2HSV)[..., 1]
m = np.full((h, w), cv2.GC_PR_BGD, np.uint8); m[(d > 40) | (sat > 70)] = cv2.GC_PR_FGD; m[a > .92] = cv2.GC_FGD; m[(d < 12) & (a < .05)] = cv2.GC_BGD; m[:6] = m[:, :6] = m[:, -6:] = cv2.GC_BGD
cv2.grabCut(i, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK); f = ((m == 1) | (m == 3)).astype(np.uint8)
# Background seen through a gap, such as between the legs, isn't part of the figure
near = np.linalg.norm(cv2.GaussianBlur(i, (0, 0), 1.5).astype(np.float32) - np.median(i[:, np.r_[4:24, w - 24:w - 4]].reshape(-1, 3), axis=0), axis=1 + 1)
low = np.mgrid[0:h, 0:w][0] > .52 * h; pale = (sat < 60) & (i.min(axis=2) > 95) & (a < .85)        # between the legs the background is in shadow
gap = cv2.morphologyEx((((near < 62) & (a < .5)) | (low & pale)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); f[cv2.dilate(gap, np.ones((3, 3), np.uint8)) > 0] = 0
n, l, s, _ = cv2.connectedComponentsWithStats(f); f = (l == 1 + np.argmax(s[1:, 4])).astype(np.uint8); f = cv2.morphologyEx(f, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
k = 2; big = cv2.resize(i, None, fx=k, fy=k, interpolation=cv2.INTER_LANCZOS4); al = cv2.GaussianBlur(cv2.erode(cv2.resize(f.astype(np.float32), None, fx=k, fy=k, interpolation=cv2.INTER_LINEAR), np.ones((3, 3))), (0, 0), 1.2)

def brush(p, q):
    kk = q + 1; best = np.zeros_like(p); calm = np.full(p.shape[:2], 1e9, np.float32)
    for ax in (0, q):
        for ay in (0, q):
            mean = cv2.boxFilter(p, -1, (kk, kk), anchor=(ax, ay), borderType=cv2.BORDER_REFLECT); var = np.abs(cv2.boxFilter(p * p, -1, (kk, kk), anchor=(ax, ay), borderType=cv2.BORDER_REFLECT) - mean * mean).sum(axis=2)
            pick = var < calm; calm[pick] = var[pick]; best[pick] = mean[pick]
    return best
p = cv2.edgePreservingFilter(big, flags=1, sigma_s=8, sigma_r=0.15).astype(np.float32) / 255
for q in (4, 2): p = brush(p, q)
g = cv2.cvtColor(p, cv2.COLOR_BGR2GRAY); e = cv2.GaussianBlur(g, (0, 0), 1.4); ink = np.clip((np.hypot(cv2.Sobel(e, cv2.CV_32F, 1, 0), cv2.Sobel(e, cv2.CV_32F, 0, 1)) - .1) / .25, 0, 1)[..., None] * .5
if look == "sepia": p = np.stack([g ** 1.9 * .62, g ** 1.35 * .84, g ** 1.05 * .98], 2)
else: p = g[..., None] + (p - g[..., None]) * .75
p = p * (1 - ink) + np.array([.02, .04, .07], np.float32) * ink
if eyes:
    D = os.environ.get("FACE_DIR", os.path.expanduser("~/.cache/fmvgame/qa")); det = cv2.FaceDetectorYN.create(D + "/yunet.onnx", "", (w * k, h * k), 0.6); _, fc = det.detect(big); c = fc[0][4:8].reshape(2, 2); dd = np.linalg.norm(c[0] - c[1])
    core, halo = np.zeros(g.shape, np.float32), np.zeros(g.shape, np.float32)
    for q in c: q = tuple(int(v) for v in q); cv2.ellipse(core, q, (int(dd * .2), int(dd * .1)), 0, 0, 360, 1, -1, cv2.LINE_AA); cv2.circle(halo, q, int(dd * .34), 1, -1, cv2.LINE_AA)
    core, halo = cv2.GaussianBlur(core, (0, 0), 1.2)[..., None], cv2.GaussianBlur(halo, (0, 0), dd * .16)[..., None]; p = p * .75 + halo * np.array([.5, .8, .95], np.float32) * .7; p = p * (1 - core) + core
o = np.dstack([(p.clip(0, 1) * 255), al * 255]).astype(np.uint8); ys, xs = np.where(al > .3); mid = (xs.min() + xs.max()) // 2; half = max(mid - xs.min(), xs.max() - mid) + 14
o = cv2.copyMakeBorder(o, 0, 0, 40, 40, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0)); cv2.imwrite(out, o[max(ys.min() - 14, 0):ys.max() + 3, 40 + mid - half:40 + mid + half]); print(out, o.shape, "figure", xs.max() - xs.min(), "x", ys.max() - ys.min())
