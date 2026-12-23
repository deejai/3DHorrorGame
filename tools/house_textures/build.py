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
