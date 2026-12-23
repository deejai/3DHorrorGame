"""Cleans the demon's texture for Shaders/Demon.gdshader. The original has export noise all over it (white specks and holes).
Out: Textures/Demon/demon_albedo.png (alpha: where hair and cloth are frayed) and demon_normal.jpg (folds and strands).
usage: python3 build.py        (needs opencv and numpy)"""
import os
import cv2, numpy as np
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); out = f"{root}/Textures/Demon"; rng = np.random.default_rng(7)
src = cv2.imread(f"{root}/3D_Imports/Monster/ladymonstermodel_color1c-alphamaskDef1.png", -1)
grey = cv2.cvtColor(src[..., :3], cv2.COLOR_BGR2GRAY).astype(np.float32); alpha = src[..., 3].astype(np.float32) / 255
H, W = grey.shape
blur = lambda i, s, t=0: cv2.GaussianBlur(i, (0, 0), s, sigmaY=t or s)

# The noise is white wherever the picture is see-through: fill those pixels from their solid neighbours
solid = (alpha > 0.5).astype(np.float32); near = blur(solid, 2.2)
clean = np.where(solid > 0, grey, blur(grey * solid, 2.2) / np.maximum(near, 1e-3)); clean = np.where(near < 0.02, grey, clean); clean = cv2.medianBlur(clean.astype(np.uint8), 5).astype(np.float32)

# Face, hands, legs and blouse are solid. Hair and the strips of the skirt keep their streaks, drawn out along their length
body = blur(alpha, 6); streak = blur(alpha, 1.5, 11); fray = np.clip((streak - 0.10) / 0.30, 0, 1)
strips = np.zeros((H, W), np.uint8); parts = np.array([[620, 540, 1810, 2010], [1780, 1000, 2960, 1980], [2880, 1240, 4096, 3150], [3360, 3080, 4096, 4096], [0, 3150, 1660, 4096]])
for x0, y0, x1, y1 in parts: strips[y0:y1, x0:x1] = 1
new_alpha = np.where((strips == 1) & (body > 0.5), 1.0, np.where(strips == 1, np.minimum(fray, body), fray))

# Colour: grey skin with a little green in it, yellowed cloth, dirt in the hollows
light = np.clip(clean / 255, 0, 1); hollow = np.clip((blur(light, 24) - light) * 3.2, 0, 1); shade = np.clip(light * 0.86 - hollow * 0.34, 0, 1) ** 1.25
clouds = sum(cv2.resize(rng.random((n, n)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC) * a for n, a in ((9, .45), (27, .3), (90, .25)))
cloth, skin, dirt = np.array([0.66, 0.76, 0.82]), np.array([0.74, 0.80, 0.79]), np.array([0.16, 0.21, 0.27])       # blue, green, red
face = np.zeros((H, W), np.float32); face[1000:1980, 1780:2960] = 1; face = blur(face, 12)[..., None]
rgb = shade[..., None] * (cloth * (1 - face) + skin * face); stain = np.clip((clouds - 0.52) * 3.4, 0, 1)[..., None] * (0.62 - 0.35 * face); rgb = rgb * (1 - stain) + rgb * dirt * 1.6 * stain

# Black tears out of both eyes, and a dark mouth
tears = np.zeros((H, W), np.float32)
for cx, cy, s in ((2163, 1378, -1), (2390, 1378, 1)):
    for k in range(7):
        x = cx + rng.uniform(-34, 34); y = cy + rng.uniform(-6, 12); length = rng.uniform(70, 300) * (1.25 if k < 2 else 0.8); w = rng.uniform(2.5, 6.5)
        for t in np.linspace(0, 1, 90):
            cv2.circle(tears, (int(x + s * 10 * t * t + 5 * np.sin(t * 6 + k)), int(y + length * t)), max(1, int(w * (1 - 0.65 * t))), float(1 - 0.55 * t), -1)
cv2.ellipse(tears, (2280, 1498), (44, 15), 0, 0, 360, 0.75, -1); tears = np.clip(blur(tears, 2.2) * 1.15 + blur(tears, 12) * 0.5, 0, 1)[..., None]
rgb = rgb * (1 - tears * 0.93)
# The eyes themselves stay clean: black sockets, white pupils
gy, gx = np.mgrid[0:H, 0:W]
for cx, cy in ((2167, 1329), (2383, 1325)):
    pupil = np.clip(1.3 - np.hypot((gx - cx) / 28.0, (gy - cy) / 20.0), 0, 1)[..., None]; socket = np.clip(1.5 - np.hypot((gx - cx) / 58.0, (gy - cy) / 56.0), 0, 1)[..., None] ** 0.7
    rgb = rgb * (1 - socket * 0.96); rgb = rgb * (1 - pupil) + np.array([0.95, 0.95, 0.92]) * pupil

small = lambda i: cv2.resize(i, (2048, 2048), interpolation=cv2.INTER_AREA)
os.makedirs(out, exist_ok=True); cv2.imwrite(f"{out}/demon_albedo.png", np.dstack([small(np.clip(rgb * 255, 0, 255).astype(np.uint8)), small((new_alpha * 255).astype(np.uint8))]))
relief = small(blur(light, 2.0) * 0.6 + blur(light, 7.0) * 0.9); dx = cv2.Sobel(relief, cv2.CV_32F, 1, 0, ksize=3); dy = cv2.Sobel(relief, cv2.CV_32F, 0, 1, ksize=3); n = np.dstack([-dx * 2.4, dy * 2.4, np.ones_like(dx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
cv2.imwrite(f"{out}/demon_normal.jpg", ((n[..., ::-1] * 0.5 + 0.5) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
