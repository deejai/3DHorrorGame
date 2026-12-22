"""Are the people from one picture still themselves, in the same place, in another?
usage: python3 faces.py before.png after.png     exits 0 if everyone is unchanged, 1 if somebody changed or is gone
Needs face_detection_yunet and face_recognition_sface from OpenCV's model zoo (set FACE_DIR to their folder, as yunet.onnx and sface.onnx)."""
import os, sys
import cv2, numpy as np
D = os.environ.get("FACE_DIR", os.path.expanduser("~/.cache/fmvgame/qa"))
rec = cv2.FaceRecognizerSF.create(D + "/sface.onnx", "")
def faces(path):
    i = cv2.imread(path); i = cv2.resize(i, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
    det = cv2.FaceDetectorYN.create(D + "/yunet.onnx", "", (i.shape[1], i.shape[0]), 0.6); _, f = det.detect(i)
    return [(x[:2] + x[2:4] / 2, x[2], rec.feature(rec.alignCrop(i, x)).copy()) for x in (f if f is not None else []) if x[-1] > 0.8]
a, b = faces(sys.argv[1]), faces(sys.argv[2]); ok = True
for c, size, v in a:
    near = [(rec.match(v, w, cv2.FaceRecognizerSF_FR_COSINE), np.linalg.norm(c - d)) for d, _, w in b if np.linalg.norm(c - d) < size * 1.2]
    s = max(near)[0] if near else 0.0; ok &= s > 0.45
    print("face at (%d, %d): %s" % (*(c / 2), "gone" if not near else "likeness %.2f" % s))
print("before: %d faces, after: %d" % (len(a), len(b))); sys.exit(0 if ok else 1)
