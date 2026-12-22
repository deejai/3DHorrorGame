"""Takes the bright studio light off people in a night picture: darker, bluer, less colour, with a little moonlight on their edges.
usage: python3 moonlight.py in.png out.png [darken_foreground_from_y foreground_right_edge]     (needs the matting model, see merge.py)"""
import os, sys
import cv2, numpy as np, onnxruntime as ort
net = ort.InferenceSession(os.environ.get("RVM_MODEL", os.path.expanduser("~/.cache/fmvgame/models/rvm_resnet50_fp32.onnx")), providers=["CPUExecutionProvider"])
i = cv2.imread(sys.argv[1]); h, w = i.shape[:2]; x = cv2.cvtColor(i, cv2.COLOR_BGR2RGB).astype(np.float32).transpose(2, 0, 1)[None] / 255; r = [np.zeros((1, 1, 1, 1), np.float32)] * 4
for _ in range(3): _, a, *r = net.run(None, {"src": x, "r1i": r[0], "r2i": r[1], "r3i": r[2], "r4i": r[3], "downsample_ratio": np.array([0.6], np.float32)})
a = cv2.GaussianBlur(a[0, 0], (0, 0), 1.2)[..., None]; f = i.astype(np.float32) / 255; g = f.mean(axis=2, keepdims=True); o = f
if len(sys.argv) > 4:
    y0, x1 = float(sys.argv[3]), float(sys.argv[4]); yy, xx = np.mgrid[0:1:h * 1j, 0:1:w * 1j]
    near = (np.clip((yy - y0) / 0.3, 0, 1) * np.clip((x1 - xx) / 0.12, 0, 1))[..., None].astype(np.float32); o = f * (1 - near) + (g + (f - g) * 0.6) ** 1.15 * np.array([0.6, 0.5, 0.42], np.float32) * near
person = (g + (f - g) * 0.45) ** 1.25 * np.array([0.62, 0.50, 0.42], np.float32); s = cv2.GaussianBlur(a[..., 0], (0, 0), 2)
rim = np.clip(s - np.roll(s, (5, -4), (0, 1)), 0, 1)[..., None]; o = o * (1 - a) + person * a + rim * a * np.array([0.30, 0.25, 0.20], np.float32)
cv2.imwrite(sys.argv[2], (o * 255).clip(0, 255).astype(np.uint8))
