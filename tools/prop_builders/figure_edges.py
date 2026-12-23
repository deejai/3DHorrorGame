"""Tidies the edge of a flat figure (Images/flashbacks/*_figure*.png, madeline_chair.png) after tools/flashback_art/cutout.py made it.
usage: python3 figure_edges.py picture.png ...        (needs numpy, scipy and pillow; running it twice does no harm)
1. The pale rim left by the old background takes the colour of the figure just inside it, and so does the clear part next to it.
2. The figure gets 32 clear pixels on every side. Without them its shoes come back above its head in the game, because textures repeat.
   Placeholder.make_cutout leaves this border out when it works out how tall the figure is, so keep BORDER the same in both."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
BORDER, RIM, SPREAD = 32, 5, 48

for path in sys.argv[1:]:
    a = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)
    clear = a[..., 3] < 3
    rows, columns = np.where(~clear.all(axis=1))[0], np.where(~clear.all(axis=0))[0]
    top, bottom, left, right = rows[0], a.shape[0] - 1 - rows[-1], columns[0], a.shape[1] - 1 - columns[-1]
    if min(top, bottom, left, right) < BORDER: a = np.pad(a, ((BORDER, BORDER), (BORDER, BORDER), (0, 0)))
    colour, alpha = a[..., :3], a[..., 3]
    solid = alpha > 230
    core = ndimage.binary_erosion(solid, iterations=RIM)
    far, at = ndimage.distance_transform_edt(~core, return_indices=True)
    inner = ndimage.uniform_filter(np.where(core[..., None], colour, 0), (5, 5, 1)) / np.maximum(ndimage.uniform_filter(core.astype(np.float32), 5), .04)[..., None]
    inner = inner[at[0], at[1]]
    # only what is paler than the figure behind it, and only near the edge: hair, laces and rope stay as they are
    paler = np.clip((colour.mean(axis=2) - inner.mean(axis=2) - 6) / 14, 0, 1) * (far <= RIM * 2.2) * ~core
    colour = colour + (inner - colour) * paler[..., None]
    # the clear part: the nearest colour of the figure, so that small versions of the picture don't fade to black or white at the edge
    seen = alpha > 200
    far, at = ndimage.distance_transform_edt(~seen, return_indices=True)
    fill = ~seen & (far < SPREAD); colour[fill] = colour[at[0][fill], at[1][fill]]; colour[~seen & ~fill] = 0
    Image.fromarray(np.dstack([colour, alpha]).clip(0, 255).round().astype(np.uint8), "RGBA").save(path, optimize=True)
    print(path, a.shape[1], "x", a.shape[0], "rim pixels changed:", int((paler > .3).sum()))
