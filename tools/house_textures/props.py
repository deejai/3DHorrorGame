"""Builds the pictures in Textures/ that belong to one thing: the attic's bumps, chalk circle and round window, and the quilt in the crib.
usage: python3 props.py        (needs numpy, scipy and pillow)
attic_beam_normal, attic_planks_normal   from the light and dark of attic_beam.png and attic_planks.png
attic_chalk     drawn by hand on the floor: broken over the gaps between the boards, rubbed and trodden on. 2.8 m wide
attic_window    clouds with the moon behind them, seen through a dirty pane
crib_quilt      a patchwork baby quilt, washed out, with the bumps of its stitching"""
import os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Textures")
def load(n, size): return np.asarray(Image.open(f"{out}/{n}").convert("L").resize((size, size), Image.LANCZOS)).astype(np.float32) / 255
def save(n, a, **k):
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(f"{out}/{n}", **k); print(n, a.shape, os.path.getsize(f"{out}/{n}") // 1024, "KB")
def ramp(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def cloud(rng, n, size, wrap="wrap"): f = ndimage.gaussian_filter(rng.random((n, n)), size, mode=wrap); return (f - f.min()) / (f.max() - f.min())
def clouds(rng, n, size, steps=5): return sum(cloud(rng, n, size / 2 ** k) / 2 ** k for k in range(steps)) / sum(1 / 2 ** k for k in range(steps))

# ---- Bumps: dark is deep. Wide shadows in the picture are dirt, not depth, so they are taken out first ----
for n, deep in (("attic_beam", 5.0), ("attic_planks", 6.0)):
    g = load(n + ".png", 1024); h = g - ndimage.gaussian_filter(g, 24, mode="wrap"); h = np.minimum(h, 0.06)
    h = ndimage.gaussian_filter(h, 0.8, mode="wrap") * .6 + ndimage.gaussian_filter(h, 2.2, mode="wrap")
    x = -ndimage.sobel(h, axis=1, mode="wrap") * deep; y = ndimage.sobel(h, axis=0, mode="wrap") * deep; z = np.ones_like(x); l = np.sqrt(x * x + y * y + 1)
    save(n + "_normal.jpg", np.dstack([x / l, y / l, z / l]) * .5 + .5, quality=90)

# ---- The chalk circle. One pixel is 1.37 mm; +x is right and +z is down, as on the floor seen from above ----
N, WIDE, R = 2048, 2.8, 1.25
rng = np.random.default_rng(66); chalk = np.zeros((N, N), np.float32)
grain = cloud(rng, N, 1.1) * .55 + cloud(rng, N, 3) * .3 + cloud(rng, N, 14) * .15; grain = grain.ravel().argsort().argsort().reshape(N, N) / N / N
def stroke(points, width, press):       # drags a crumbling piece of chalk along the points; press 0..1
    p = np.asarray(points, np.float64); step = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; count = max(int(step[-1] / .0015), 2); at = np.linspace(0, step[-1], count)
    x, y = np.interp(at, step, p[:, 0]), np.interp(at, step, p[:, 1]); smooth = lambda s, amount: ndimage.gaussian_filter1d(rng.standard_normal(count), s, mode="nearest") * np.sqrt(s) * amount
    x += smooth(90, .004); y += smooth(90, .004); w = width * np.clip(1 + smooth(40, .45), .45, 1.6); f = press * np.clip(1 + smooth(60, .5), .25, 1.35)
    f *= ramp(at, 0, .03) * .5 + .5; f *= 1 - ramp(at, step[-1] - min(.12, step[-1] * .3), step[-1]) * .45
    for q in range(count):
        cx, cy, r = (x[q] / WIDE + .5) * N, (y[q] / WIDE + .5) * N, w[q] / WIDE * N / 2; a, b = int(cy - r - 2), int(cx - r - 2); s = int(2 * r + 5)
        if a < 0 or b < 0 or a + s > N or b + s > N: continue
        yy, xx = np.mgrid[a:a + s, b:b + s]; d = np.hypot(xx - cx, yy - cy); tip = np.clip(r - d + .5, 0, 1) * f[q] * (.8 + .2 * d / r); chalk[a:a + s, b:b + s] = np.maximum(chalk[a:a + s, b:b + s], tip)
def ring(r, width, press, starts):      # nobody draws a circle in one go: arcs that overlap and don't quite meet
    for a, b in starts:
        t = np.linspace(a, b, 60); off = rng.normal(0, .003); wob = r + off + np.interp(t, [a, b], rng.normal(0, .005, 2)) + .004 * np.sin(t * 3 + rng.random() * 6); stroke(np.c_[np.sin(t) * wob, np.cos(t) * wob], width, press)
ring(R, .021, .95, [(-.1, 1.75), (1.68, 3.3), (3.22, 4.85), (4.78, 6.3)]); ring(R, .012, .5, [(.4, 1.3), (3.6, 4.6)])
ring(R * .9, .015, .85, [(.2, 2.5), (2.42, 4.3), (4.25, 6.55)])
tips = [np.array([np.sin(np.pi * k / 4), np.cos(np.pi * k / 4)]) * R * .9 for k in range(8)]
for k in range(8):
    a, b = tips[k], tips[(k + 3) % 8]; long = (b - a) / np.linalg.norm(b - a); a, b = a - long * rng.uniform(-.01, .035), b + long * rng.uniform(-.02, .04)
    mid = (a + b) / 2 + np.array([-long[1], long[0]]) * rng.normal(0, .008); stroke([a, mid, b], .016, rng.uniform(.68, .95))
    if k in (1, 4, 6): stroke([a + long * .25, a + long * .95], .011, .5)       # gone over a second time
# Small signs between the two rings, one over each gap of the star
def sign(k, parts):
    t = np.pi * k / 4 + np.pi / 8; o = np.array([np.sin(t), np.cos(t)]); s = np.array([np.cos(t), -np.sin(t)])
    for p in parts: stroke([o * (R * .95 + v * .044) + s * u * .044 for u, v in p], .0125, 1.35)
arc = lambda a, b, r=.8, u=0, v=0: [(u + r * np.cos(t), v + r * np.sin(t)) for t in np.linspace(a, b, 14)]
sign(0, [arc(0, 6.4, .7), [(0, -.9), (0, .9)]]); sign(1, [[(-.8, -.7), (0, .8), (.8, -.7), (-.8, -.7)], [(-1.1, .1), (1.1, .1)]]); sign(2, [arc(.9, 5.4), arc(1.2, 5.1, .5, .3)]); sign(3, [[(0, -.9), (0, .9)], [(-.8, .35), (.8, .35)], arc(3.2, 6.2, .5, 0, -.5)])
sign(4, [[(-.9, -.8), (.9, .8)], [(.9, -.8), (-.9, .8)], arc(0, 6.4, .3)]); sign(5, [arc(0, 3.2, .8, 0, -.2), [(-.8, -.2), (-.8, -.8)], [(.8, -.2), (.8, -.8)], [(0, .6), (0, -.8)]]); sign(6, [[(-1, 0), (1, 0)], arc(0, 6.4, .35, -.6, .0), [(.4, .7), (.4, -.7)], [(.9, .7), (.9, -.7)]]); sign(7, [[(-.7, .8), (.7, .8), (-.7, -.8), (.7, -.8)]])
# The floor under it: attic_planks.png is laid 2 m wide, its middle at z -0.5 of the attic while the circle's is at -2.35
floor = load("attic_planks.png", 1024); c = (np.arange(N) + .5) / N * WIDE - WIDE / 2
u, v = c * .5, (c - 2.35 + .5) * .5; wood = floor[np.ix_((v % 1 * 1024).astype(int), (u % 1 * 1024).astype(int))]; level = wood - ndimage.gaussian_filter(wood, 26); ridge = ramp(level, -.10, .0)
line = ndimage.gaussian_filter(chalk, .8); mark = ramp(line * 1.25 - grain * .72, .0, .34) * ridge
# Rubbed out by feet and knees, and dust dragged about
rub = clouds(rng, N, 150, 3); rub = ramp(rub, np.quantile(rub, .55), np.quantile(rub, .9)); mark *= 1 - .75 * rub
dust = np.zeros_like(mark)
for angle, far, share in ((.5, 34, .5), (2.1, 22, .4), (1.2, 60, .35)):
    s = sum(ndimage.shift(ndimage.gaussian_filter(line, 5), (np.sin(angle) * q, np.cos(angle) * q), order=1) for q in np.linspace(0, far, 7)) / 7; w = clouds(rng, N, 120, 2); dust += s * share * ramp(w, np.quantile(w, .5), np.quantile(w, .95))
alpha = np.clip(mark * .92 + dust * .55 * (.5 + grain * .7) * (.35 + .65 * ridge), 0, 1); edge = np.hypot(*np.meshgrid(c, c)); alpha *= 1 - ramp(edge, WIDE / 2 - .06, WIDE / 2 - .01)
alpha = np.round(alpha * 28) / 28; alpha[alpha < .05] = 0      # few steps, for a small file
save("attic_chalk.png", np.dstack([np.full_like(alpha, .95), np.full_like(alpha, .94), np.full_like(alpha, .90), alpha]), optimize=True)

# ---- The round window ----
M = 512; rng = np.random.default_rng(12); y, x = np.mgrid[0:M, 0:M] / (M - 1) * 2 - 1; r = np.hypot(x, y)
sky = ramp(clouds(rng, M, 70), .3, .72); far = np.hypot((x - .24) * 1.0, y + .30)
light = .16 + .22 * np.exp(-far * 1.2) + sky * (.16 + .55 * np.exp(-(far / .6) ** 2)); disc = ramp(far, .175, .125) * (.55 + .45 * ramp(sky, .75, .2)); light = light * (1 - disc) + disc * 1.25
light = ndimage.gaussian_filter(light, 1.6)      # old glass
grime = clouds(rng, M, 26, 5); grime = ramp(grime, .38, .75); drip = ndimage.gaussian_filter(rng.random((M, M)), (46, 1.3), mode="wrap"); drip = ramp((drip - drip.min()) / np.ptp(drip), .58, .85)
corner = ramp(np.minimum(np.abs(x), np.abs(y)) + (grime - .5) * .10, .13, .0) * .45 + ramp(r + (grime - .5) * .12, .80, 1.04) * .8       # dirt collects along the bars and the frame
light *= 1 - np.clip(corner + grime * .32 + drip * .28, 0, .93)
fleck = ndimage.gaussian_filter((rng.random((M, M)) > .9985) * rng.random((M, M)) ** 2, 1.0); light *= 1 - np.clip(fleck * 5, 0, .6)
crack = Image.new("L", (M, M))
p = [(300, 512), (318, 455), (352, 420), (366, 366), (410, 330), (428, 286), (512, 262)]; d = ImageDraw.Draw(crack); d.line(p, fill=255, width=2); d.line([(366, 366), (330, 330), (322, 296)], fill=200, width=1); d.line([(410, 330), (440, 372), (490, 380)], fill=200, width=1)
crack = ndimage.gaussian_filter(np.asarray(crack).astype(np.float32) / 255, .6); light = light * (1 - crack * .5) + crack * .22
save("attic_window.jpg", np.dstack([light * .80, light * .92, light * 1.05]), quality=92)

# ---- The quilt: 7 patches by 6, each cut from another old dress ----
Q = 768; rng = np.random.default_rng(41); u, v = np.meshgrid((np.arange(Q) + .5) / Q * 7, (np.arange(Q) + .5) / Q * 6); wave = lambda s: (clouds(rng, Q, s, 2) - .5)
u = np.clip(u + wave(60) * .14, .001, 6.999); v = np.clip(v + wave(60) * .14, .001, 5.999); fu, fv = u % 1, v % 1
dyes = np.array([[.64, .42, .42], [.74, .66, .54], [.50, .53, .43], [.47, .38, .46], [.72, .58, .47], [.42, .46, .52], [.76, .71, .63], [.56, .34, .34]]); cotton = np.array([.80, .75, .66])
quilt = np.zeros((Q, Q, 3)); last = {}
for a in range(7):
    for b in range(6):
        here = (u.astype(int) == a) & (v.astype(int) == b); near = (last.get((a - 1, b)), last.get((a, b - 1))); dye = rng.choice([k for k in range(8) if k not in near]); last[a, b] = dye; x, y = fu[here], fv[here]; kind = rng.integers(0, 6)
        if kind == 0: print_ = (np.hypot((x * 6) % 1 - .5, (y * 6 + .5 * ((x * 6).astype(int) % 2)) % 1 - .5) < .22) * .8                                   # dots
        elif kind == 1: print_ = ((x * 7) % 1 < .5) * .35 + ((y * 7) % 1 < .5) * .35                                                                   # gingham
        elif kind == 2: print_ = ((x * 8 + .06 * np.sin(y * 20)) % 1 < .32) * .6                                                                      # stripes
        elif kind == 3: p, q = (x * 4) % 1 - .5, (y * 4 + .5 * ((x * 4).astype(int) % 2)) % 1 - .5; print_ = (np.hypot(p, q) < .16 + .13 * np.cos(5 * np.arctan2(q, p))) * .85      # flowers
        elif kind == 4: print_ = (np.abs((x * 5) % 1 - .5) + np.abs((y * 5) % 1 - .5) < .17) * .7                                                     # diamonds
        else: print_ = np.zeros_like(x)
        quilt[here] = dyes[dye] * rng.uniform(.88, 1.06) * (1 - print_[:, None]) + cotton * print_[:, None]
seam = np.minimum(np.minimum(fu, 1 - fu) * Q / 7, np.minimum(fv, 1 - fv) * Q / 6); weave = ndimage.gaussian_filter(rng.random((Q, Q)), (0, 1.6), mode="wrap") + ndimage.gaussian_filter(rng.random((Q, Q)), (1.6, 0), mode="wrap")
faded = clouds(rng, Q, 90, 3)[..., None]; quilt = quilt * (.78 + .22 * faded) + .10 * faded; quilt *= (.90 + .20 * (weave - weave.min()) / np.ptp(weave))[..., None]; quilt *= (1 - .38 * np.exp(-(seam / 2.0) ** 2))[..., None]
stitch = np.exp(-((seam - 7) / 1.3) ** 2) * (((u * 14) % 1 < .55) | ((v * 14) % 1 < .55)); quilt = quilt * (1 - .25 * stitch[..., None]) + cotton * .25 * stitch[..., None]
quilt = np.array(Image.fromarray((np.clip(quilt, 0, 1) * 255).astype(np.uint8))) / 255.; save("crib_quilt.jpg", quilt * np.array([1.0, .97, .90]), quality=90)
puff = 1 - np.exp(-seam / 9.0); high = puff * 5.5 + clouds(rng, Q, 9, 3) * 3.2 * np.clip(1.4 - puff, .4, 1) - stitch * .7 + weave * .5; high = ndimage.gaussian_filter(high, .7)
x, y = -np.gradient(high, axis=1) * 1.6, np.gradient(high, axis=0) * 1.6; l = np.sqrt(x * x + y * y + 1); save("crib_quilt_normal.jpg", np.dstack([x / l, y / l, 1 / l]) * .5 + .5, quality=90)
