extends RefCounted

class_name SynthSounds

## Placeholder sound effects synthesized in code, for sounds nobody has
## recorded yet (SFX-1..3 in docs/ROADMAP.md). Swap each one for a real
## recording by loading a file instead; call sites only need an AudioStream.

const RATE := 22050

static var _cache: Dictionary = {}

static func _make(samples: PackedFloat32Array) -> AudioStreamWAV:
    var data := PackedByteArray()
    data.resize(samples.size() * 2)
    for i in range(samples.size()):
        data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = RATE
    wav.stereo = false
    wav.data = data
    return wav

static func _cached(key: String, builder: Callable) -> AudioStreamWAV:
    if not _cache.has(key):
        _cache[key] = builder.call()
    return _cache[key]

# One step for each floor in FloorType: a thud on wood, a click on tile, muffled on carpet, gritty on dirt
static func footstep(floor_type: int = FloorType.WOOD):
    return _cached("footstep%d" % floor_type, func():
        var length: float = [0.16, 0.12, 0.18, 0.24][floor_type]
        var s: PackedFloat32Array = PackedFloat32Array()
        s.resize(int(RATE * length))
        var low: float = 0.0
        var lower: float = 0.0
        var mid: float = 0.0
        var grit: float = 0.0
        for i in range(s.size()):
            var t: float = float(i) / RATE
            var noise: float = randf_range(-1.0, 1.0)
            match floor_type:
                FloorType.WOOD:
                    low += (noise - low) * 0.08
                    s[i] = (sin(TAU * 70.0 * t) * 0.6 + low * 2.5) * exp(-t * 38.0) * 0.8
                FloorType.TILE:
                    mid += (noise - mid) * 0.35
                    s[i] = (noise - mid) * exp(-t * 160.0) * 0.55 + mid * exp(-t * 55.0) * 0.5
                    s[i] += sin(TAU * 95.0 * t) * exp(-t * 60.0) * 0.45
                FloorType.CARPET:
                    low += (noise - low) * 0.06
                    lower += (low - lower) * 0.06
                    s[i] = (lower * 5.0 + sin(TAU * 55.0 * t) * 0.35) * minf(t / 0.012, 1.0) * exp(-t * 28.0) * 0.6
                FloorType.DIRT:
                    if i % 60 == 0:
                        grit = randf() * randf()
                    mid += (noise - mid) * 0.45
                    low += (noise - low) * 0.1
                    s[i] = (mid - low) * (0.35 + grit) * exp(-t * 16.0) * 1.1 + low * exp(-t * 34.0) * 1.4
                    s[i] *= minf(t / 0.006, 1.0)
        return _make(s))

## Camera flash: a rising charge whine, then a pop.
static func camera_flash() -> AudioStreamWAV:
    return _cached("flash", func():
        var n := int(RATE * 0.35)
        var s := PackedFloat32Array()
        s.resize(n)
        var phase := 0.0
        for i in range(n):
            var t := float(i) / RATE
            if t < 0.22:
                phase += TAU * lerpf(1800.0, 5200.0, t / 0.22) / RATE
                s[i] = sin(phase) * 0.18 * (t / 0.22)
            else:
                s[i] = randf_range(-1, 1) * exp(-(t - 0.22) * 45.0) * 0.9
        return _make(s))

## Breaking glass: a noisy crack with a ringing tail.
static func glass_smash() -> AudioStreamWAV:
    return _cached("glass", func():
        var n := int(RATE * 1.1)
        var s := PackedFloat32Array()
        s.resize(n)
        var prev := 0.0
        for i in range(n):
            var t := float(i) / RATE
            var noise := randf_range(-1, 1)
            var high := noise - prev   # crude high-pass
            prev = noise
            var v := high * exp(-t * 9.0) * 0.8
            # ringing shards
            v += sin(TAU * (3200.0 + 900.0 * sin(t * 37.0)) * t) * exp(-t * 6.0) * 0.15
            s[i] = v
        return _make(s))

# An old floorboard giving under someone's weight: a run of clicks that slows down
static func floor_creak():
    return _cached("floor_creak", func():
        var count: int = int(RATE * 0.55)
        var samples: PackedFloat32Array = PackedFloat32Array()
        samples.resize(count)
        var click: float = 0.0
        var phase: float = 0.0
        for i in range(count):
            var t: float = float(i) / RATE
            phase += lerpf(95.0, 38.0, t / 0.55) / RATE
            if phase >= 1.0:
                phase -= 1.0
                click = 1.0
            click *= 0.985
            samples[i] = click * sin(TAU * 620.0 * t) * sin(PI * t / 0.55) * 0.5
        return _make(samples))

# Washer and dryer running: a motor hum with a slow tumble. Loops every 2 s,
# so every part fits a whole number of cycles.
static func washer_dryer():
    return _cached("washer_dryer", func():
        var count: int = RATE * 2
        var samples: PackedFloat32Array = PackedFloat32Array()
        samples.resize(count)
        var low: float = 0.0
        for i in range(count):
            var t: float = float(i) / RATE
            var tumble: float = 0.5 - 0.5 * cos(TAU * 1.5 * t)
            low += (randf_range(-1.0, 1.0) - low) * 0.06
            samples[i] = sin(TAU * 60.0 * t) * 0.22 + sin(TAU * 120.0 * t) * 0.1 + low * tumble * 1.2
        var wav: AudioStreamWAV = _make(samples)
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_end = count
        return wav)

# An old film running: a soft hiss, a hum and a few crackles. Loops every 4 s.
static func old_film():
    return _cached("old_film", func():
        var count: int = RATE * 4
        var samples: PackedFloat32Array = PackedFloat32Array()
        samples.resize(count)
        var hiss: float = 0.0
        var crackle: float = 0.0
        for i in range(count):
            hiss += (randf_range(-1.0, 1.0) - hiss) * 0.2
            crackle *= 0.86
            if randf() < 0.00025:
                crackle = randf_range(-1.0, 1.0)
            samples[i] = hiss * 0.25 + crackle * 0.3 + sin(TAU * 60.0 * i / RATE) * 0.05
        var wav: AudioStreamWAV = _make(samples)
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_end = count
        return wav)

# Two soft low beats and a rest. Loops. The overtones are for small speakers, which can't play anything below 150 Hz.
static func heartbeat():
    return _cached("heartbeat", func():
        var count: int = int(RATE * 0.95)
        var samples: PackedFloat32Array = PackedFloat32Array()
        samples.resize(count)
        for i in range(count):
            var t: float = float(i) / RATE
            var beat: float = sin(TAU * 52.0 * t) + (0.5 * sin(TAU * 104.0 * t) + 0.4 * sin(TAU * 208.0 * t)) * exp(-t * 6.0)
            samples[i] = beat * exp(-t * 22.0) * minf(t / 0.008, 1.0) * 0.9
            if t > 0.28:
                var t2: float = t - 0.28
                beat = sin(TAU * 46.0 * t2) + (0.5 * sin(TAU * 92.0 * t2) + 0.4 * sin(TAU * 184.0 * t2)) * exp(-t2 * 6.0)
                samples[i] += beat * exp(-t2 * 20.0) * minf(t2 / 0.008, 1.0) * 0.65
        var wav: AudioStreamWAV = _make(samples)
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_end = count
        return wav)

## A heavy door slamming.
static func slam() -> AudioStreamWAV:
    return _cached("slam", func():
        var n := int(RATE * 0.6)
        var s := PackedFloat32Array()
        s.resize(n)
        var low := 0.0
        for i in range(n):
            var t := float(i) / RATE
            low += (randf_range(-1, 1) - low) * 0.15
            s[i] = (sin(TAU * 55.0 * t) * 0.8 + low * 1.8) * exp(-t * 11.0)
        return _make(s))

# A fist on a hollow door, and the latch rattling after it
static func door_bang():
    return _cached("door_bang", func():
        var s: PackedFloat32Array = PackedFloat32Array()
        s.resize(int(RATE * 0.5))
        var low: float = 0.0
        for i in range(s.size()):
            var t: float = float(i) / RATE
            var noise: float = randf_range(-1.0, 1.0)
            low += (noise - low) * 0.2
            var body: float = sin(TAU * 98.0 * t) * 0.6 + sin(TAU * 171.0 * t) * 0.35 + low * 1.4
            var rattle: float = noise * maxf(sin(TAU * 26.0 * t), 0.0) * 0.16 * exp(-t * 9.0)
            s[i] = body * exp(-t * 17.0) + rattle
        return _make(s))

# Something small and hard hitting the floor and bouncing twice
static func clatter():
    return _cached("clatter", func():
        var s: PackedFloat32Array = PackedFloat32Array()
        s.resize(int(RATE * 0.45))
        for i in range(s.size()):
            var t: float = float(i) / RATE
            for bounce in [[0.0, 0.7], [0.16, 0.35], [0.26, 0.18]]:
                var since: float = t - bounce[0]
                if since < 0.0:
                    continue
                var ring: float = sin(TAU * 420.0 * since) * 0.5 + sin(TAU * 1130.0 * since) * 0.3
                s[i] += (ring + randf_range(-0.5, 0.5) * exp(-since * 90.0)) * exp(-since * 42.0) * bounce[1]
        return _make(s))

# Heavy furniture dragged over a floor: it sticks and slips
static func scrape():
    return _cached("scrape", func():
        var s: PackedFloat32Array = PackedFloat32Array()
        s.resize(int(RATE * 1.8))
        var low: float = 0.0
        var phase: float = 0.0
        for i in range(s.size()):
            var t: float = float(i) / RATE
            low += (randf_range(-1.0, 1.0) - low) * 0.25
            phase += (62.0 + 14.0 * sin(TAU * 2.3 * t)) / RATE
            var slip: float = 1.0 - fmod(phase, 1.0)
            s[i] = (low * 1.2 + (slip - 0.5) * 0.5) * slip * minf(t / 0.1, 1.0) * minf((1.8 - t) / 0.3, 1.0) * 0.8
        return _make(s))

# Thunder a few miles off: a slow roll of very low noise with a couple of swells
static func thunder():
    return _cached("thunder", func():
        var s: PackedFloat32Array = PackedFloat32Array()
        s.resize(int(RATE * 5.5))
        var low: float = 0.0
        var lower: float = 0.0
        for i in range(s.size()):
            var t: float = float(i) / RATE
            low += (randf_range(-1.0, 1.0) - low) * 0.035
            lower += (low - lower) * 0.05
            var roll: float = exp(-pow((t - 0.7) / 0.5, 2.0)) + 0.7 * exp(-pow((t - 2.1) / 0.8, 2.0)) + 0.35 * exp(-pow((t - 3.7) / 0.9, 2.0))
            s[i] = (lower * 6.0 + low * 0.7) * roll * minf(t / 0.2, 1.0) * minf((5.5 - t) / 0.8, 1.0)
        return _make(s))

## The demon's shriek: a detuned sawtooth wobbling in pitch, with breath noise.
static func screech() -> AudioStreamWAV:
    return _cached("screech", func():
        var n := int(RATE * 2.6)
        var s := PackedFloat32Array()
        s.resize(n)
        var p1 := 0.0
        var p2 := 0.0
        for i in range(n):
            var t := float(i) / RATE
            var f := 950.0 + 380.0 * sin(t * 9.0) + 160.0 * sin(t * 23.0) + t * 120.0
            p1 = fmod(p1 + f / RATE, 1.0)
            p2 = fmod(p2 + f * 1.013 / RATE, 1.0)
            var saw := (p1 * 2.0 - 1.0) + (p2 * 2.0 - 1.0)
            var env := minf(t / 0.08, 1.0) * clampf((2.6 - t) / 0.5, 0.0, 1.0)
            s[i] = (saw * 0.22 + randf_range(-1, 1) * 0.12) * env
        return _make(s))

## A low, breathy chuckle for the demon (three falling pulses).
static func demon_laugh() -> AudioStreamWAV:
    return _cached("laugh", func():
        var n := int(RATE * 1.4)
        var s := PackedFloat32Array()
        s.resize(n)
        var phase := 0.0
        for i in range(n):
            var t := float(i) / RATE
            var pulse := fmod(t, 0.42)
            var env := exp(-pulse * 9.0) * minf(pulse / 0.02, 1.0)
            phase += TAU * (95.0 - t * 18.0) / RATE
            var voice := sin(phase) + 0.5 * sin(phase * 2.01) + 0.3 * sin(phase * 3.02)
            s[i] = (voice * 0.25 + randf_range(-1, 1) * 0.1) * env
        return _make(s))
