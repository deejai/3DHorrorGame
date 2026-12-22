"""Puts a finished (unpainted) picture into the polaroid frame, with faded instant-film colours.
usage: python3 polaroid.py picture.png out.png centre_x centre_y zoom     (centre in 0..1, zoom 1 = full height)"""
import sys
from pathlib import Path
import cv2, numpy as np
FRAME = str(Path(__file__).resolve().parents[2] / 'Images/placeholder/polaroid_front.png')
src, out, cx, cy, zoom = sys.argv[1], sys.argv[2], *map(float, sys.argv[3:6])
frame = cv2.resize(cv2.imread(FRAME), (700, 840), interpolation=cv2.INTER_CUBIC).astype(np.float32)
x0, y0, x1, y1 = 50, 40, 650, 690
p = cv2.imread(src); h, w = p.shape[:2]; ch = h / zoom; cw = ch * (x1 - x0) / (y1 - y0)
if cw > w: cw = w; ch = cw * (y1 - y0) / (x1 - x0)
l = int(np.clip(cx * w - cw / 2, 0, w - cw)); t = int(np.clip(cy * h - ch / 2, 0, h - ch))
f = cv2.resize(p[t:t + int(ch), l:l + int(cw)], (x1 - x0, y1 - y0), interpolation=cv2.INTER_CUBIC).astype(np.float32) / 255
f = cv2.GaussianBlur(f, (0, 0), 0.8); g = f.mean(axis=2, keepdims=True); f = g + (f - g) * 0.7
f = 0.07 + f * 0.86; f *= np.array([0.86, 0.98, 1.05], np.float32)     # lifted blacks, a little yellow
yy, xx = np.mgrid[-1:1:(y1 - y0) * 1j, -1:1:(x1 - x0) * 1j]; f *= (1 - 0.28 * np.clip(xx * xx + yy * yy - 0.5, 0, 1))[..., None]
frame[y0:y1, x0:x1] = (f * 255).clip(0, 255); frame *= np.array([0.9, 0.96, 1.0], np.float32)
Path(out).parent.mkdir(parents=True, exist_ok=True); cv2.imwrite(out, frame.clip(0, 255).astype(np.uint8))
