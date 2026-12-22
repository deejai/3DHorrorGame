"""Keeps the last good picture and takes only one area from a new one, for when adding a person changed somebody else.
usage: python3 merge.py good.png new.png empty_room.png out.png x0 y0 x1 y1     (area in 0..1)
People who were already in the good picture stay in front: they are found by comparing it with the empty room."""
import sys
import cv2, numpy as np
good, new, room = (cv2.imread(p).astype(np.float32) for p in sys.argv[1:4]); h, w = good.shape[:2]
new, room = (cv2.resize(p, (w, h)) for p in (new, room)); x0, y0, x1, y1 = (float(v) for v in sys.argv[5:9])
diff = cv2.GaussianBlur(np.abs(good - room).max(axis=2), (0, 0), 2)
people = (diff > 26).astype(np.uint8); k = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))
people = cv2.morphologyEx(cv2.morphologyEx(people, cv2.MORPH_OPEN, k(5)), cv2.MORPH_CLOSE, k(25))
n, lab, stats, _ = cv2.connectedComponentsWithStats(people)                      # only big blobs are people
people = np.isin(lab, [i for i in range(1, n) if stats[i, cv2.CC_STAT_AREA] > 0.004 * w * h]).astype(np.float32)
area = np.zeros((h, w), np.float32); area[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w)] = 1
mask = cv2.GaussianBlur(area, (0, 0), 3) * (1 - cv2.GaussianBlur(cv2.dilate(people, k(3)), (0, 0), 1.2)); mask = mask[..., None]
cv2.imwrite(sys.argv[4], (good * (1 - mask) + new * mask).clip(0, 255).astype(np.uint8)); cv2.imwrite(sys.argv[4].replace('.png', '_mask.png'), (mask[..., 0] * 255).astype(np.uint8))
