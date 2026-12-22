"""Paints a photographic picture in the look of the office picture: brushed patches, ink on strong edges,
and exactly its sepia tones (its own colour for every brightness).
Works at double size, so small faces keep their eyes, and writes a 1600 px wide picture.
usage: python sepia.py in.png out.png [ink 0..1, usually 0.5] [light, 0.6 for a night scene]"""
import sys
from pathlib import Path
import cv2, numpy as np
STYLE = str(Path(__file__).resolve().parents[2] / 'Images/placeholder/dad_listening_to_voicemail.png')

def brush(f, r):
    k = r + 1; best = np.zeros_like(f); calm = np.full(f.shape[:2], 1e9, np.float32)
    for ax in (0, r):
        for ay in (0, r):
            mean = cv2.boxFilter(f, -1, (k, k), anchor=(ax, ay), borderType=cv2.BORDER_REFLECT)
            sq = cv2.boxFilter(f * f, -1, (k, k), anchor=(ax, ay), borderType=cv2.BORDER_REFLECT)
            var = np.abs(sq - mean * mean).sum(axis=2); pick = var < calm
            calm[pick] = var[pick]; best[pick] = mean[pick]
    return best

def tones():
    s = cv2.imread(STYLE); g = cv2.cvtColor(s, cv2.COLOR_BGR2GRAY).ravel(); px = s.reshape(-1, 3).astype(np.float64)
    n = np.bincount(g, minlength=256); lut = np.stack([np.bincount(g, px[:, c], minlength=256) / np.maximum(n, 1) for c in range(3)], 1)
    ok = n > 50; x = np.arange(256); lut = np.stack([np.interp(x, x[ok], lut[ok, c]) for c in range(3)], 1)
    return cv2.GaussianBlur(lut.astype(np.float32), (1, 9), 0), np.cumsum(n) / n.sum()

def main(a, b, ink=0.5, light=1.0):
    img = cv2.imread(a); k = 2400 / max(img.shape[:2]); img = cv2.resize(img, None, fx=k, fy=k, interpolation=cv2.INTER_LANCZOS4)
    img = cv2.addWeighted(img, 1.5, cv2.GaussianBlur(img, (0, 0), 3), -0.5, 0)
    f = cv2.edgePreservingFilter(img, flags=1, sigma_s=9, sigma_r=0.16).astype(np.float32) / 255
    for r in (4, 2): f = brush(f, r)
    g = cv2.cvtColor(f, cv2.COLOR_BGR2GRAY)
    # Open up the shadows locally, so a face in front of a lamp stays readable
    lifted = cv2.createCLAHE(clipLimit=2.5, tileGridSize=(6, 4)).apply((g * 255).astype(np.uint8)).astype(np.float32) / 255; g = 0.45 * g + 0.55 * np.maximum(g, lifted)
    # Meet the style picture halfway in contrast, so dark scenes stay dark
    lut, cdf = tones(); q = (g * 255).astype(np.uint8); own = np.cumsum(np.bincount(q.ravel(), minlength=256)) / q.size
    match = np.interp(own, cdf, np.arange(256)); g2 = 0.5 * q + 0.5 * match[q]
    g2 = g2 * light
    steps = 18; g2 = 0.65 * g2 + 0.35 * np.round(g2 / 255 * steps) / steps * 255
    e = cv2.GaussianBlur(cv2.cvtColor(cv2.edgePreservingFilter(img, flags=1, sigma_s=12, sigma_r=0.25), cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, (0, 0), 1.6)
    m = np.hypot(cv2.Sobel(e, cv2.CV_32F, 1, 0), cv2.Sobel(e, cv2.CV_32F, 0, 1)); line = np.clip((m - 0.10) / 0.22, 0, 1) * float(ink)
    g2 = np.clip(g2 * (1 - line) + 14 * line, 0, 255)
    lo = np.floor(g2).astype(int); hi = np.minimum(lo + 1, 255); t = (g2 - lo)[..., None]
    out = (lut[lo] * (1 - t) + lut[hi] * t).clip(0, 255).astype(np.uint8); k = 1600 / max(out.shape[:2])
    cv2.imwrite(b, cv2.resize(out, None, fx=k, fy=k, interpolation=cv2.INTER_AREA))
main(*sys.argv[1:3], *(map(float, sys.argv[3:5])))
