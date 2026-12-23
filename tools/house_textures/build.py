"""Builds Textures/House/ from public-domain (CC0) scans. See README.md.
usage: python3 build.py <folder for the downloads>        (needs opencv and numpy)"""
import io, json, os, sys, urllib.request, zipfile
import cv2, numpy as np
work, out = sys.argv[1], os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Textures/House")
os.makedirs(work, exist_ok=True); os.makedirs(out, exist_ok=True)

def get(url): return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "texture-fetch/1.0"}), timeout=60).read()
def image(b): return cv2.imdecode(np.frombuffer(b, np.uint8), cv2.IMREAD_COLOR)

def polyhaven(name):
    for tag, key in (("diff", "Diffuse"), ("nor", "nor_gl"), ("arm", "arm")):
        f = f"{work}/{name}_{tag}.jpg"
        if not os.path.exists(f): open(f, "wb").write(get(json.loads(get(f"https://api.polyhaven.com/files/{name}"))[key]["1k"]["jpg"]["url"]))
        yield cv2.imread(f)

def ambientcg(name):
    f = f"{work}/{name}.zip"
    if not os.path.exists(f): open(f, "wb").write(get(f"https://ambientcg.com/get?file={name}_1K-JPG.zip"))
    z = zipfile.ZipFile(f); has = z.namelist(); part = lambda p: image(z.read(f"{name}_1K-JPG_{p}.jpg")) if f"{name}_1K-JPG_{p}.jpg" in has else None
    rough, ao, metal = part("Roughness"), part("AmbientOcclusion"), part("Metalness")
    arm = np.dstack([metal[..., 0] if metal is not None else np.zeros(rough.shape[:2], np.uint8), rough[..., 0], ao[..., 0] if ao is not None else np.full(rough.shape[:2], 255, np.uint8)])
    return part("Color"), part("NormalGL"), arm

def grey(i, mean):      # no colour of its own, so the material's colour decides; mean is the average brightness, 0..1
    g = i.astype(np.float32).mean(axis=2); g = np.clip(g * (mean * 255 / g.mean()), 0, 255)
    return np.repeat(g[..., None], 3, axis=2).astype(np.uint8)

def unpaint(i):         # turns the red paint of the peeling wall pale grey and leaves the bare plaster alone
    f = i.astype(np.float32); red = np.clip((f[..., 2] - f[..., 0] - 18) / 25, 0, 1)[..., None]; g = f.mean(axis=2, keepdims=True)
    return np.clip(f * (1 - red) + np.minimum(g * 1.5, 235) * red, 0, 255).astype(np.uint8)

def save(name, i, q=90): cv2.imwrite(f"{out}/{name}.jpg", i, [cv2.IMWRITE_JPEG_QUALITY, q]); print(name, i.shape[1], "x", i.shape[0], os.path.getsize(f"{out}/{name}.jpg") // 1024, "KB")
def save_set(name, s, size=1024):
    for tag, i in zip(("albedo", "normal", "orm"), s): save(f"{name}_{tag}", cv2.resize(i, (size, size), interpolation=cv2.INTER_AREA))

# The walls: one picture with every wall covering below the other. The order is the layer number in Room.gdshader
wallpaper, paint, plaster, mould, tile, panel = [list(polyhaven(n)) if n[0].islower() else list(ambientcg(n)) for n in ("decrepit_wallpaper", "peeling_painted_wall", "painted_plaster_wall", "worn_mossy_plasterwall", "Tiles133A", "dark_paneled_wood")]
paint[0] = unpaint(paint[0])
for k, tag in enumerate(("albedo", "normal", "orm")): save(f"walls_{tag}", np.vstack([cv2.resize(s[k], (1024, 1024), interpolation=cv2.INTER_AREA) for s in (wallpaper, paint, plaster, mould, tile, panel)]))

save_set("ceiling", polyhaven("ceiling_interior"))
save_set("floorboards", polyhaven("old_wooden_floor_02"))
save_set("checkered", ambientcg("Tiles074"))
save_set("dirty_tiles", polyhaven("worn_tile_floor"))
save_set("mosaic", polyhaven("rounded_square_tiled_wall"))
save("stains", grey(ambientcg("Wallpaper002C")[0], .62), 85)

# For furniture: neutral, half the size, so one set does for any colour
save_set("wood", polyhaven("wood_table_worn"), 512)
for name, source, mean in (("cloth", "rough_linen", .8), ("leather", "brown_leather", .75), ("velvet", "velour_velvet", .8), ("carpet", "dirty_carpet", .62), ("painted", "painted_plaster_wall", .84)):
    a, n, r = polyhaven(source); save_set(name, (grey(a, mean), n, r), 512)
a, n, r = ambientcg("Metal009"); save_set("metal", (grey(a, .85), n, r), 512)
a, n, r = polyhaven("wood_peeling_paint_weathered"); save_set("peeling_wood", (a, n, r))

# The printed motifs, painted by tools/flashback_art (jobs/wallpaper.json): red is the damask, green the nursery paper.
# Each one sits in the middle and again at the corners, so the picture repeats without a seam.
here = os.path.dirname(os.path.abspath(__file__)); K = 1024
def motif(file, wide, high):
    i = cv2.imread(f"{here}/{file}", cv2.IMREAD_GRAYSCALE); y, x = np.where(i > 128); i = i[y.min():y.max() + 1, x.min():x.max() + 1]
    m = cv2.resize(i, (int(K * wide), int(K * high)), interpolation=cv2.INTER_AREA); t = np.zeros((K, K), np.uint8)
    a, b = (K - m.shape[0]) // 2, (K - m.shape[1]) // 2; t[a:a + m.shape[0], b:b + m.shape[1]] = m
    return np.maximum(t, np.roll(t, (K // 2, K // 2), axis=(0, 1)))
cv2.imwrite(f"{out}/patterns.png", np.dstack([np.zeros((K, K), np.uint8), motif("nursery.png", .34, .34), motif("damask.png", .40, .62)]))

# ---- Outside: siding, roof, ground, street and plants (used by tools/prop_builders/makeyard.gd) ----
rnd = np.random.default_rng(1723)

def grade(i, colour, saturation, gain):     # pulls a scan towards one colour, so scans from different places belong together
    f = i.astype(np.float32); g = f.mean(axis=2, keepdims=True); f = (g + (f - g) * saturation) * gain
    return np.clip(f * np.array(colour[::-1], np.float32), 0, 255).astype(np.uint8)

for name, source, look in (("roof", "grey_roof_01", ((.92, .95, 1), .5, .8)), ("concrete", "cracked_concrete_02", ((.96, 1, 1), .35, 1.25)), ("asphalt", "asphalt_02", ((.95, 1, 1.05), .5, .62)),
        ("bark", "jolcham_oak_bark_01", ((1, 1, .97), .55, .8))):
    a, n, r = polyhaven(source); save_set(name, (grade(a, *look), n, r))
for name, source, look in (("leaves", "forest_leaves_03", ((1, .97, .92), .65, 1.0)), ("lawn", "leafy_grass", ((1, .95, .78), .45, .6)), ("mud", "mud_forest", ((1, .97, .94), .6, .95))):
    a, n, r = polyhaven(source); save(f"{name}_albedo", grade(a, *look)); save(f"{name}_normal", n)

# The siding: boards cut out of one scan and nailed up again in a new order, so no knot comes back every metre
def siding(size=2048, rows=24):
    a, n, r = [cv2.resize(i, (1024, 1024), interpolation=cv2.INTER_AREA) for i in polyhaven("blue_painted_planks")]
    line = a.astype(np.float32).mean(axis=(1, 2)); step = 1024 / 6
    first = int(np.argmin([sum(line[int(o + k * step) % 1024] for k in range(6)) for o in range(int(step))]))        # where the dark gaps between boards are
    bare = [np.clip((a[..., 2].astype(np.float32) - a[..., 0] + 6) / 12, 0, 1)[np.arange(int(first + k * step), int(first + (k + 1) * step)) % 1024].mean() for k in range(6)]
    odds = np.exp(-4.5 * np.array(bare)); odds /= odds.sum()        # mostly painted boards; a bald one now and then
    high = size // rows; out_a, out_n, out_r = [np.zeros((size + rows, size, 3), np.float32) for _ in range(3)]; scale = high / step
    for row in range(rows):
        cuts = [0] + sorted(rnd.uniform(.35, .65, 1) * size if row % 3 else rnd.uniform([.25, .62], [.38, .75]) * size) + [size]; shift = int(rnd.integers(0, size))
        band = [np.zeros((high, size, 3), np.float32) for _ in range(3)]
        for x0, x1 in zip(cuts[:-1], cuts[1:]):
            x0, x1 = int(x0), int(x1); k = int(rnd.choice(6, p=odds)); y = int(first + k * step); flip = rnd.random() < .5; off = int(rnd.integers(0, 1024)); fade = rnd.uniform(0, 1); tone = rnd.uniform(.86, 1.1)
            for t, src in enumerate((a, n, r)):
                b = np.take(src, range(y, y + int(step)), axis=0, mode="wrap"); b = np.roll(b, off, axis=1); b = b[:, ::-1] if flip else b
                b = cv2.resize(b, (int(1024 * scale * 1.35), high), interpolation=cv2.INTER_AREA).astype(np.float32)
                if t == 1 and flip: b[..., 2] = 255 - b[..., 2]
                b = np.tile(b, (1, size // b.shape[1] + 2, 1))[:, :x1 - x0]
                if t == 0:      # old blue paint, bleached nearly white on some boards; the bare wood keeps its own colour
                    g = b.mean(axis=2, keepdims=True); blue = np.clip((b[..., :1] - b[..., 2:] - 4) / 22, 0, 1)
                    paint = g * np.array([1.30, 1.17, 1.05]) * (1 - fade) + g * np.array([1.24, 1.24, 1.18]) * fade
                    b = (g * np.array([.86, .95, 1.04]) * (1 - blue) + paint * 1.22 * blue) * tone
                band[t][:, x0:x1] = b
            for x in range(x1 - 3, x1 + 1): band[0][:, x % size] *= .45 if x % 2 else .3       # the joint where two boards meet
            for side in (x0 + 9, x1 - 12):
                for yy in (.3, .72): cv2.circle(band[0], (int(side), int(high * yy)), 2, (38, 48, 70), -1, cv2.LINE_AA)
        for o, b in zip((out_a, out_n, out_r), band): o[row * high:(row + 1) * high] = np.roll(b, shift, axis=1)
    return [np.clip(cv2.resize(o[:rows * high], (size, size), interpolation=cv2.INTER_LINEAR), 0, 255).astype(np.uint8) for o in (out_a, out_n, out_r)]
save_set("siding", siding(), 2048)

def cutout(name, colour, size):     # a plant scan with its alpha, as float colour and 0..1 alpha
    r = []
    for key in (colour, "Alpha"):
        f = f"{work}/{name}_{key}_{size}.jpg"
        if not os.path.exists(f): open(f, "wb").write(get(json.loads(get(f"https://api.polyhaven.com/files/{name}"))[key][size]["jpg"]["url"]))
        r.append(cv2.imread(f).astype(np.float32))
    return r[0], r[1][..., 0] / 255
def crop(plant, x0, y0, x1, y1):    # 0..1 corners; keeps the plant and drops the scraps of its neighbours
    c, a = plant; h, w = a.shape; s = np.s_[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w)]; c, a = c[s], a[s]
    n, marks, stats, _ = cv2.connectedComponentsWithStats((cv2.GaussianBlur(a, (0, 0), 1.2) > .45).astype(np.uint8)); keep = (marks == 1 + np.argmax(stats[1:, 4])).astype(np.uint8)
    return c, a * cv2.GaussianBlur(cv2.dilate(keep, np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 1)
def fit(p, w, h):
    k = min(w / p[1].shape[1], h / p[1].shape[0]); s = (max(1, int(p[1].shape[1] * k)), max(1, int(p[1].shape[0] * k)))
    m = cv2.resize(np.dstack([p[0] * p[1][..., None], p[1]]), s, interpolation=cv2.INTER_AREA); return m        # multiplied by alpha while it moves about
def lay(sheet, m, x, y):            # m over the sheet, clipped at the edges
    h, w = m.shape[:2]; x, y = int(x), int(y); x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, sheet.shape[1]), min(y + h, sheet.shape[0])
    if x1 <= x0 or y1 <= y0: return
    part = m[y0 - y:y1 - y, x0 - x:x1 - x]; sheet[y0:y1, x0:x1] = part + sheet[y0:y1, x0:x1] * (1 - part[..., 3:])
def save_cut(name, m):              # fills the empty parts with the average colour, so the edges never turn black or white
    a = m[..., 3:]; c = m[..., :3] / np.maximum(a, .02); near = cv2.GaussianBlur(m, (0, 0), 6); near = near[..., :3] / np.maximum(near[..., 3:], .004); mean = m[..., :3].sum(axis=(0, 1)) / a.sum()
    c = np.where(a > .3, c, np.where(cv2.GaussianBlur(a, (0, 0), 6)[..., None] > .004, near, mean))
    cv2.imwrite(f"{out}/{name}.png", np.clip(np.dstack([c, a * 255]), 0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); print(name, os.path.getsize(f"{out}/{name}.png") // 1024, "KB")

grass, nettle, oak, dock = cutout("grass_medium_01", "dry_diff", "4k"), cutout("nettle_plant", "dry_diff", "2k"), cutout("shrub_04", "Diffuse", "2k"), cutout("weed_plant_02", "Diffuse", "2k")

# plants.png, 8 x 8 cells of 128: row 0-1 five clumps of dead grass, row 2-3 tall seed heads, row 4-5 withered leaves
sheet = np.zeros((1024, 1024, 4), np.float32)
clumps = [(.205, .745, .482, .885), (.592, .745, .81, .85), (.026, .862, .19, .978), (.25, .875, .505, .985), (.575, .862, .78, .985)]
for k, c in enumerate(clumps):
    m = fit(crop(grass, *c), 512 if k == 0 else 256, 250); x, y = ((0, 0), (512, 0), (768, 0), (0, 256), (512, 256))[k]; w = 512 if k in (0, 3) else 256
    m = fit(crop(grass, *c), w, 250); lay(sheet, m, x + (w - m.shape[1]) / 2, y + 256 - m.shape[0])
for k, c in enumerate([(.482, .29, .578, .615), (.838, .01, .925, .175), (.925, .008, .966, .245), (.938, .228, .992, .56)]):
    m = fit(crop(grass, *c), 124, 380); lay(sheet, m, 768 + (k % 2) * 128 + (128 - m.shape[1]) / 2, (256 if k < 2 else 640) + 384 - m.shape[0])
for k, (p, c, turn) in enumerate([(nettle, (.365, .62, .585, .905), 0), (nettle, (.015, .05, .195, .25), 90), (nettle, (.5, .355, .65, .575), 180), (dock, (.0, .1, .245, .585), 180), (dock, (.14, .47, .665, .785), 90), (dock, (.26, .3, .66, .455), 90)]):
    q = crop(p, *c); q = [np.rot90(i, {0: 0, 90: 1, 180: 2}[turn]).copy() for i in q]; q[0] = q[0] * (.95 if p is nettle else .62)
    if p is dock: q[0] = q[0].mean(axis=2, keepdims=True) * np.array([.5, .78, 1.0]) * 1.1        # the live dock leaves, dried out
    m = fit(q, 240, 250); lay(sheet, m, (k % 3) * 256 + (256 - m.shape[1]) / 2, 512 + (k // 3) * 256 + (256 - m.shape[0]) / 2)
save_cut("plants", sheet)

# oak.png: upper half, two sprigs of a live oak and a bare one; lower half, four beards of Spanish moss
sheet = np.zeros((1024, 1024, 4), np.float32); leaves = []
for c in [(.13, .1, .225, .325), (.53, .075, .615, .345), (.425, .4, .54, .63), (.605, .385, .695, .585), (.05, .72, .15, .945), (.23, .64, .335, .925), (.37, .7, .485, .93), (.55, .68, .64, .885)]: leaves.append(crop(oak, *c))
def turned(m, angle):               # around its lower middle, where the stalk is
    h, w = m.shape[:2]; d = int(np.hypot(h, w)) + 2; big = np.zeros((2 * d, 2 * d, 4), np.float32); big[d - h:d, d - w // 2:d - w // 2 + w] = m
    return cv2.warpAffine(big, cv2.getRotationMatrix2D((d, d), angle, 1), (2 * d, 2 * d), flags=cv2.INTER_LINEAR), d
def wood(sheet, p, q, thick, tone):
    x0, y0 = [max(0, int(min(p[k], q[k]) - thick - 2)) for k in (0, 1)]; x1, y1 = [int(max(p[k], q[k]) + thick + 3) for k in (0, 1)]; part = sheet[y0:y1, x0:x1]
    if part.size == 0: return
    layer = np.zeros(part.shape[:2], np.uint8); cv2.line(layer, (int((p[0] - x0) * 8), int((p[1] - y0) * 8)), (int((q[0] - x0) * 8), int((q[1] - y0) * 8)), 255, max(1, int(thick)), cv2.LINE_AA, 3)
    a = layer.astype(np.float32)[..., None] / 255; part[:] = np.dstack([a * c for c in (52 * tone, 62 * tone, 70 * tone, 1)]) + part * (1 - a)
def sprig(size, seed, leafy, depth=4):
    r = np.random.default_rng(seed); s = np.zeros((size * 2, size * 2, 4), np.float32); tips = []
    def grow(p, angle, length, thick, left):
        for i in range(5):
            angle += r.normal(0, .13); q = (p[0] + np.sin(angle) * length / 5, p[1] - np.cos(angle) * length / 5); wood(s, p, q, thick * (1 - i * .1), r.uniform(.7, 1.15)); p = q
            for side in (-1, 1):
                if left and (i > 0 or left < depth - 1) and r.random() < .72: grow(p, angle + side * r.uniform(.4, 1.0), length * r.uniform(.34, .56), thick * .55, left - 1)
            if thick < 7: tips.append((p, angle))
    grow((size, size * 2 - 4), r.normal(0, .06), size * 1.12, 8, depth - 1)
    if leafy:
        for p, angle in tips:
            if r.random() < leafy:
                m = fit(leaves[int(r.integers(0, 8))], 34, int(r.integers(36, 60))); m[..., :3] *= r.uniform(.35, .8); m, d = turned(m, -np.degrees(angle + r.normal(0, .8))); lay(s, m, p[0] - d, p[1] - d)
    return cv2.resize(s, (size, size), interpolation=cv2.INTER_AREA)
lay(sheet, sprig(384, 5, .16), 0, 128); lay(sheet, sprig(384, 12, .07), 384, 128); lay(sheet, sprig(256, 23, 0), 768, 256); lay(sheet, sprig(250, 31, 0), 771, 3)

def beard(w, h, seed, threads):     # thousands of curled grey threads, matted at the top and thinning out at the end
    r = np.random.default_rng(seed); K = 3; c = np.zeros((h * K, w * K, 3), np.uint8); a = np.zeros((h * K, w * K), np.uint8)
    locks = [(.5 + side * (.09 + .3 * r.random()) * (k > 0), (1.0 if k == 0 else r.uniform(.25, .85)), r.uniform(.045, .08)) for k, side in enumerate((0, -1, 1, -1, 1, -1, 1))]
    for t in range(threads):
        x0, long, wide = locks[int(r.integers(0, 7))]; start = r.random() ** 1.25 * long * .9 * h * K; end = min(h * K * .985, start + r.uniform(.06, .3) * h * K); down = start / (long * h * K)
        x, y = (x0 + r.normal(0, wide * max(0, 1 - down) ** .8 + .004)) * w * K, start; heading = r.normal(0, .5); bend = 0; pts = []; stop = long * h * K * r.uniform(.72, 1.04)
        while y < min(end, stop) and len(pts) < 150:
            bend = bend * .8 + r.normal(0, .13) - heading * .05; heading = np.clip(heading * .96 + bend, -1.3, 1.3); x += np.sin(heading) * 1.7 * K; y += np.cos(heading) * 1.9 * K; pts.append((x * 8, y * 8))
        if len(pts) < 3: continue
        tone = (.3 + .7 * r.random() ** 1.2) * (.5 + .5 * t / threads); tint = r.uniform(-8, 8); line = [np.array(pts, np.float32).reshape(-1, 1, 2).astype(np.int32)]
        cv2.polylines(c, line, False, [int(v * tone) for v in (122 - tint, 142, 140 + tint)], 2, cv2.LINE_AA, 3); cv2.polylines(a, line, False, 255, 2, cv2.LINE_AA, 3)
    al = a.astype(np.float32) / 255; m = np.dstack([c.astype(np.float32), al]); m[..., :3] = np.minimum(m[..., :3], 255 * al[..., None]); return cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA)
for k, (seed, threads) in enumerate(((1, 1500), (2, 1300), (6, 1500), (4, 1000))): lay(sheet, beard(252, 508, seed, threads), k * 256 + 2, 514)
save_cut("oak", sheet)
