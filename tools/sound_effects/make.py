# Makes the two stand-in effects of the flashbacks that nobody has recorded yet.
# Run from the project folder: python tools/sound_effects/make.py (needs numpy and scipy)
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 44100
OUT = "Audio/Placeholders/"
rng = np.random.default_rng(7)

def band(samples, low, high):
    return sosfilt(butter(4, [low, high], "bandpass", fs=RATE, output="sos"), samples)

def save(name, samples, level):
    samples = samples / np.sqrt(np.mean(samples ** 2)) * 10 ** (level / 20)
    fade = int(0.02 * RATE)
    samples[:fade] *= np.linspace(0, 1, fade)
    samples[-fade:] *= np.linspace(1, 0, fade)
    wavfile.write(OUT + name, RATE, (np.clip(samples, -0.95, 0.95) * 32767).astype(np.int16))

# Fibres snapping one after the other: hundreds of tiny clicks that come faster in the middle of each pull
def paper():
    count = int(1.9 * RATE)
    t = np.arange(count) / RATE
    pull = np.zeros(count)
    for start, length in [(0.05, 0.55), (0.75, 0.35), (1.2, 0.6)]:
        inside = (t > start) & (t < start + length)
        pull[inside] = np.sin(np.pi * (t[inside] - start) / length) ** 0.6
    clicks = rng.normal(size=count) * (rng.random(count) < 0.03 * pull)
    snaps = np.convolve(clicks, np.exp(-np.arange(200) / 25.0))[:count] * rng.choice([-1, 1], count)
    rustle = rng.normal(size=count) * pull * 0.12
    return band(snaps, 900, 9000) + band(rustle, 2000, 8000)

# A voice too far away to follow: a buzz through three wandering formants, cut into syllables,
# between two clicks of the transmit button and over static
def radio():
    count = int(3.4 * RATE)
    t = np.arange(count) / RATE
    voice = np.zeros(count)
    level = np.zeros(count)
    at = 0.35
    while at < 2.8:
        length = rng.uniform(0.09, 0.2)
        inside = (t >= at) & (t < at + length)
        since = t[inside] - at
        pitch = rng.uniform(95, 135)
        for harmonic in range(1, 28):
            tone = pitch * harmonic
            strength = sum(np.exp(-((tone - f) / 140.0) ** 2) for f in rng.normal([520, 1400, 2400], [130, 300, 200]))
            voice[inside] += strength * np.sin(2 * np.pi * tone * since)
        level[inside] = np.sin(np.pi * since / length) ** 0.5
        at += length + (rng.uniform(0.2, 0.35) if rng.random() < 0.2 else rng.uniform(0.01, 0.05))
    talking = ((t > 0.2) & (t < 3.0)).astype(float)
    static = rng.normal(size=count) * (0.1 + 0.25 * talking)
    for press in [0.2, 3.0]:
        inside = (t > press) & (t < press + 0.09)
        static[inside] += rng.normal(size=inside.sum()) * 1.6
    return band(np.tanh(1.5 * voice * level + static), 450, 2900)

save("paper_ripping.wav", paper(), -26.0)
save("police_radio.wav", radio(), -32.0)
