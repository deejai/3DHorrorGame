"""Builds the few extra pictures in Materials/Worn/ out of the scans in Textures/House/. Only needed to change them.
usage: python3 wear_textures.py        (needs numpy and pillow)
grime, drips, weather, rust, spills and film are transparent where the thing under them is clean: use them as a material's detail layer, blend mode Mul"""
import os
import numpy as np
from PIL import Image

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
scans, out = f"{root}/Textures/House", f"{root}/Materials/Worn"

def scan(name, size=512): return np.asarray(Image.open(f"{scans}/{name}.jpg").convert("RGB").resize((size, size), Image.LANCZOS)).astype(np.float32) / 255
def save(name, a):
    i = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); i.save(f"{out}/{name}", quality=90)
    print(name, i.size, os.path.getsize(f"{out}/{name}") // 1024, "KB")
def ramp(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def rank(x): return x.ravel().argsort().argsort().reshape(x.shape) / x.size      # 0.9 is dirtier than nine tenths of the picture
def dirt(name, colours, cover):     # colours: from thin dirt to thick dirt
    thin, thick = (np.array(c, np.float32) for c in colours); c = np.clip(cover, 0, 1)[..., None]
    save(name, np.concatenate([thin * (1 - c) + thick * c, c], axis=2))

def smear(x, length):               # smears a picture downwards and keeps it repeating without a seam
    f = np.fft.fft(x, axis=0); n = x.shape[0]; k = np.exp(-np.arange(n) / length); k /= k.sum()
    return np.real(np.fft.ifft(f * np.fft.fft(k)[:, None], axis=0))

blot = rank(1 - scan("stains").mean(axis=2)); fine = np.roll(np.tile(blot[::2, ::2], (2, 2)), (90, 170), (0, 1)); grit = np.random.default_rng(3).random((512, 512))

def cloudy(seed, size):             # soft clouds that repeat without a seam
    f = np.fft.fftfreq(512) * 512; hold = np.exp(-(f[:, None] ** 2 + f[None, :] ** 2) / (2 * size ** 2))
    return rank(np.real(np.fft.ifft2(np.fft.fft2(np.random.default_rng(seed).random((512, 512)) - .5) * hold)))

# Everyday dirt: a thin film everywhere, blotches where it was never wiped
patch = rank(blot * .6 + fine * .45 + cloudy(5, 4) * .5); film = cloudy(8, 6) * .6 + blot * .4
dirt("grime.png", ((.60, .51, .39), (.27, .21, .14)), .06 + .34 * ramp(film, .2, .85) + .36 * ramp(patch, .82, .995) + .06 * grit)

# What is left on a toilet, a tub or a sink: yellowed, with a few brown marks
mark = rank(fine * .6 + cloudy(52, 5) * .7)
dirt("film.png", ((.80, .68, .46), (.42, .27, .13)), .05 + .24 * ramp(rank(cloudy(61, 2.5) * .7 + cloudy(8, 7) * .3), .2, 1) + .45 * ramp(mark, .93, .998))

# Things spilled on cloth: soft, yellow brown, darker at the edge where they dried
spill = cloudy(21, 5) + .05 * blot; edge = np.exp(-((spill - .87) / .02) ** 2)
again = cloudy(33, 9) + .04 * fine; ring = np.exp(-((again - .92) / .018) ** 2)
dirt("spills.png", ((.72, .58, .38), (.40, .27, .14)), .07 + .12 * film + .24 * ramp(spill, .84, .93) + .12 * edge + .20 * ramp(again, .90, .96) + .08 * ring + .04 * grit)

# Water that ran down and dried
source = ramp(rank(np.roll(blot, 200, 1) * .5 + fine * .6), .80, .98) * (grit > .5)
runs = rank(smear(source, 90)); narrow = rank(smear(ramp(grit, .990, 1.0), 120)); lying = rank(blot)
dirt("drips.png", ((.60, .50, .36), (.34, .25, .15)), .05 + .13 * ramp(lying, .3, .9) + .40 * ramp(runs, .80, .995) + .22 * ramp(narrow, .92, .995))

# The same out of doors, for years: thicker, a little green
dirt("weather.png", ((.58, .56, .43), (.20, .21, .14)), .12 + .26 * ramp(film, .2, .9) + .42 * ramp(runs, .70, .99) + .26 * ramp(patch, .84, .995) + .05 * grit)

# How rough something that used to shine has become: wiped here, greasy there, dull where the dirt sits
wipe = rank(np.roll(np.real(np.fft.ifft(np.fft.fft(cloudy(41, 14), axis=1) * np.exp(-(np.fft.fftfreq(512) * 90) ** 2), axis=1)), 7, 0)); film2 = rank(cloudy(8, 6) + cloudy(44, 22) * .5)
save("smudges.jpg", np.repeat((.62 + .20 * ramp(film2, .05, .95) + .10 * wipe + .06 * grit * blot)[..., None], 3, axis=2))

# Rust: small, sharp-edged, few, with a brown halo
spots = rank(blot * .5 + fine * .55 + grit * .05)
dirt("rust.png", ((.72, .52, .36), (.34, .15, .06)), .06 + .32 * ramp(spots, .60, .93) + .55 * ramp(spots, .915, .965))

# The wood without its own colour, so it can be any colour, and the same turned a quarter for things that stand up
wood = scan("wood_albedo"); grey = wood @ np.array([.4, .45, .15], np.float32); grey = np.clip((grey / grey.mean()) ** .8 * .62, 0, 1); pale = np.repeat(grey[..., None], 3, axis=2)
save("wood_pale.jpg", pale); save("wood_upright.jpg", np.rot90(pale)); save("wood_upright_orm.jpg", np.rot90(scan("wood_orm")))
n = np.rot90(scan("wood_normal")); save("wood_upright_normal.jpg", np.dstack([1 - n[..., 1], n[..., 0], n[..., 2]]))

# White paint coming off old wood: the scan has the same thing in dark blue
p = scan("peeling_wood_albedo", 1024); orange = p[..., 0] - p[..., 2]; hold = np.asarray(Image.fromarray((cloudy(71, 5) * 255).astype(np.uint8)).resize((1024, 1024), Image.BICUBIC)).astype(np.float32) / 255
bare = ramp(orange, .08 + .20 * hold, .20 + .24 * hold)[..., None]; g = p.mean(axis=2, keepdims=True); crack = ramp(orange, .02, .14)[..., None]      # hold: where the paint still sticks
paint = np.clip(.80 + (g - g[crack < .2].mean()) * 1.2, .45, .92) * (1 - .22 * crack) * np.array([1.0, .97, .90], np.float32)
save("peeling_white.jpg", paint * (1 - bare) + np.clip(p * .8 + .16, 0, 1) * bare)

# Dust on a dark screen or table top: pale and dry, with streaks where a sleeve went over it and a few finger marks. This one is laid on top (blend mode Mix), because it is lighter than what is under it
arm = np.real(np.fft.ifft2(np.fft.fft2(np.random.default_rng(81).random((512, 512))) * np.exp(-(np.fft.fftfreq(512)[None] * 700) ** 2 - (np.fft.fftfreq(512)[:, None] * 17) ** 2))); arm = ramp(rank(arm), .45, .95) * ramp(cloudy(83, 3), .45, .75)
fluff = ramp(np.random.default_rng(85).random((512, 512)), .975, 1.0)
finger = np.zeros((512, 512), np.float32); yy, xx = np.mgrid[0:512, 0:512]; pick = np.random.default_rng(84)
for _ in range(9):
    cx, cy, lean = pick.uniform(60, 450), pick.uniform(60, 450), pick.uniform(-.6, .6); u, v = (xx - cx) * np.cos(lean) + (yy - cy) * np.sin(lean), (yy - cy) * np.cos(lean) - (xx - cx) * np.sin(lean); tail = pick.uniform(8, 70)
    finger = np.maximum(finger, np.clip(1.4 - np.hypot(u / 6.5, np.where(v > 0, v / tail, v / 8)) * 1.4, 0, 1))
dirt("dust.png", ((.50, .48, .43), (.62, .59, .53)), (.10 + .20 * cloudy(86, 3) + .10 * cloudy(87, 9) + .07 * grit + .22 * fluff) * (1 - .45 * arm) * (1 - .7 * finger))

# Glass in a shower: almost clear, with chalky runs and spots. Its alpha is used as the glass's own, so the material's colour only sets how strong it is
drop = rank(np.roll(fine, 60, 0) * .4 + cloudy(91, 1.6) * .6 + grit * .1)
scale = .10 + .13 * ramp(lying, .3, .95) + .50 * ramp(np.roll(runs, 140, 1), .78, .995) + .30 * ramp(np.roll(narrow, 60, 1), .90, .995) + .55 * ramp(drop, .955, .99)
dirt("limescale.png", ((.80, .84, .80), (.95, .95, .90)), scale)
