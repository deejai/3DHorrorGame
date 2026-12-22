"""Makes everyone's eyes glow in a painted picture. Finds the eyes in the unpainted one.
usage: python3 glow_eyes.py photo.png painted.png out.png     (needs yunet.onnx, see faces.py)"""
import os, sys
import cv2, numpy as np
D = os.environ.get("FACE_DIR", os.path.expanduser("~/.cache/fmvgame/qa"))
photo, paint = cv2.imread(sys.argv[1]), cv2.imread(sys.argv[2]).astype(np.float32); H, W = paint.shape[:2]
i = cv2.resize(photo, (W, H), interpolation=cv2.INTER_CUBIC); det = cv2.FaceDetectorYN.create(D + "/yunet.onnx", "", (W, H), 0.6); _, f = det.detect(i)
core, halo = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
for x in [x for x in (f if f is not None else []) if x[-1] > 0.8]:
    eyes = x[4:8].reshape(2, 2); d = np.linalg.norm(eyes[0] - eyes[1]); a = np.degrees(np.arctan2(*(eyes[1] - eyes[0])[::-1]))
    for e in eyes:
        c = tuple(int(v) for v in e); cv2.ellipse(core, c, (max(2, int(d * 0.2)), max(2, int(d * 0.1))), a, 0, 360, 1.0, -1, cv2.LINE_AA); cv2.circle(halo, c, max(3, int(d * 0.32)), 1.0, -1, cv2.LINE_AA)
    print("face at", (int(x[0]), int(x[1])), "eyes", eyes.round().tolist())
core = cv2.GaussianBlur(core, (0, 0), 1.0); s = W / 1600
glow = 0.75 * cv2.GaussianBlur(halo, (0, 0), 7 * s) + 0.55 * cv2.GaussianBlur(halo, (0, 0), 20 * s)
room = paint * np.array([0.52, 0.64, 0.74], np.float32)                                                    # the room gets darker, so the eyes carry the picture
out = room + glow[..., None] * np.array([120, 205, 245], np.float32); out = out * (1 - core[..., None]) + core[..., None] * np.array([225, 252, 255], np.float32)
cv2.imwrite(sys.argv[3], out.clip(0, 255).astype(np.uint8))
