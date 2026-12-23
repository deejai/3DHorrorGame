extends Node
# Builds the lamps of the house out of simple shapes and saves them as small text scenes in Objects/Lamps
# Run it as a scene (makelamps.tscn), because Lamp.gd needs the autoloads
# Nothing that swings may cast a shadow: it would make every lamp near it redraw its own shadows all the time.
# No light gets a light_size either: soft shadows of that kind double the cost.
const OUT = "res://Objects/Lamps/"
const SCAN = "res://Textures/House/"
var lamp: Lamp
var glowing: Array[MeshInstance3D] = []

func _ready():
    candles("Candles", [[Vector3(0, 0, 0), 0.15, 0.024], [Vector3(0.062, 0, 0.03), 0.09, 0.022], [Vector3(-0.05, 0, 0.055), 0.055, 0.026], [Vector3(-0.03, 0, -0.06), 0.11, 0.02]])
    candles("OneCandle", [[Vector3.ZERO, 0.11, 0.022]])
    table_lamp(); hanging_bulb(); tube(); porch_light(); television(); night_light()
    get_tree().quit()

func start(n, flicker):
    lamp = Lamp.new(); lamp.name = n; lamp.flicker = flicker; glowing = []
func own(node, parent = null):
    (parent if parent else lamp).add_child(node, true); node.owner = lamp; return node
func plain(color, rough = 0.6, metal = 0.0):
    var m = StandardMaterial3D.new(); m.albedo_color = color; m.roughness = rough; m.metallic = metal; return m
func scan(n, color, repeats, metal = 0.0):
    var m = plain(color, 1.0, metal); m.albedo_texture = load(SCAN + n + "_albedo.jpg"); m.normal_enabled = true; m.normal_texture = load(SCAN + n + "_normal.jpg")
    m.roughness_texture = load(SCAN + n + "_orm.jpg"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * repeats; return m
func glow(color, energy, albedo = Color(0.9, 0.85, 0.75)):
    var m = plain(albedo, 0.8); m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = energy; return m
func part(n, mesh, m, pos, rot = Vector3.ZERO, scl = Vector3.ONE):
    var i = MeshInstance3D.new(); i.name = n; mesh.material = m; i.mesh = mesh; i.position = pos; i.rotation_degrees = rot; i.scale = scl; own(i)
    if m is StandardMaterial3D and m.emission_enabled: glowing.append(i); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return i
func tin(bottom, top, height, sides = 20, open = false):
    var c = CylinderMesh.new(); c.bottom_radius = bottom; c.top_radius = top; c.height = height; c.radial_segments = sides; c.rings = 1; c.cap_top = not open; c.cap_bottom = not open; return c
func ball(r, high):
    var s = SphereMesh.new(); s.radius = r; s.height = high; s.radial_segments = 16; s.rings = 8; return s
func shine(pos, color, energy, reach, fog = 1.0):
    var l = OmniLight3D.new(); l.name = "Light"; l.position = pos; l.light_color = color; l.light_energy = energy; l.omni_range = reach; l.omni_attenuation = 1.3; l.light_volumetric_fog_energy = fog
    l.shadow_enabled = true; l.shadow_bias = 0.04; l.shadow_blur = 1.6; l.distance_fade_enabled = true; l.distance_fade_begin = 14.0; l.distance_fade_shadow = 9.0; l.distance_fade_length = 3.0
    own(l); lamp.light = l
# What gets out of the lampshade: bright cones above and below, and a dim orange glow through the cloth
func through_shade():
    var g = Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.27, 0.33, 0.64, 0.70, 1.0]); var out_of = Color(1, 1, 1); var cloth = Color(0.34, 0.24, 0.16)
    g.colors = PackedColorArray([out_of, out_of, cloth, cloth, out_of, out_of]); var t = GradientTexture2D.new(); t.gradient = g; t.width = 64; t.height = 256; t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1); return t
func save(n):
    lamp.glowing_parts = glowing; var p = PackedScene.new(); p.pack(lamp); print(n, " ", ResourceSaver.save(p, OUT + n + ".tscn")); lamp.free()

func candles(n, list):
    start(n, Lamp.Flicker.CANDLE); var wax = plain(Color(0.72, 0.64, 0.5), 0.45); wax.emission_enabled = false; var tallest = Vector3.ZERO
    part("Saucer", tin(0.05 if len(list) == 1 else 0.085, 0.06 if len(list) == 1 else 0.11, 0.012), scan("metal", Color(0.33, 0.25, 0.14), 6.0, 0.8), Vector3(0, 0.006, 0))
    for c in list:
        part("Wax", tin(c[2] * 1.12, c[2], c[1], 14), wax, c[0] + Vector3(0, c[1] / 2 + 0.01, 0))
        part("Drip", ball(c[2] * 1.5, 0.018), wax, c[0] + Vector3(0, 0.014, 0))
        part("WarmTip", tin(c[2] * 0.98, c[2] * 0.9, 0.022, 14), glow(Color(1.0, 0.42, 0.12), 1.1, Color(0.8, 0.6, 0.4)), c[0] + Vector3(0, c[1] + 0.011, 0))
        part("Wick", tin(0.0016, 0.0012, 0.014, 6), plain(Color(0.02, 0.02, 0.02)), c[0] + Vector3(0, c[1] + 0.028, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        part("Flame", ball(0.0075, 0.04), glow(Color(1.0, 0.62, 0.22), 9.0, Color(1, 0.8, 0.5)), c[0] + Vector3(0, c[1] + 0.05, 0))
        if c[0].y + c[1] > tallest.y: tallest = c[0] + Vector3(0, c[1], 0)
    shine(tallest + Vector3(0, 0.12, 0), Color(1.0, 0.6, 0.29), 1.3 if len(list) > 1 else 0.7, 4.6 if len(list) > 1 else 3.4); save(n)

func table_lamp():
    start("TableLamp", Lamp.Flicker.STEADY); var glaze = scan("painted", Color(0.2, 0.27, 0.24), 4.0); glaze.roughness_texture = null; glaze.roughness = 0.25; var brass = scan("metal", Color(0.42, 0.32, 0.17), 5.0, 0.9)
    part("Foot", tin(0.075, 0.066, 0.02), brass, Vector3(0, 0.01, 0)); part("Body", ball(0.075, 0.2), glaze, Vector3(0, 0.115, 0)); part("Neck", tin(0.02, 0.014, 0.12), brass, Vector3(0, 0.255, 0))
    var cloth = scan("cloth", Color(0.62, 0.5, 0.34), 5.0); cloth.cull_mode = BaseMaterial3D.CULL_DISABLED; cloth.emission_enabled = true; cloth.emission = Color(1.0, 0.55, 0.24); cloth.emission_energy_multiplier = 0.75
    part("Shade", tin(0.155, 0.095, 0.2, 28, true), cloth, Vector3(0, 0.4, 0))
    part("Bulb", ball(0.026, 0.066), glow(Color(1.0, 0.72, 0.4), 7.0), Vector3(0, 0.36, 0))
    shine(Vector3(0, 0.4, 0), Color(1.0, 0.72, 0.44), 3.4, 7.0, 0.5); lamp.light.light_projector = through_shade(); save("TableLamp")

func hanging_bulb():
    start("HangingBulb", Lamp.Flicker.FAILING); lamp.swing_angle = 5.0      # hangs from its own origin, so it swings from the ceiling
    var black = plain(Color(0.03, 0.03, 0.03), 0.5); part("Rose", tin(0.03, 0.045, 0.03), black, Vector3(0, -0.015, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; part("Cord", tin(0.004, 0.004, 0.5, 6), black, Vector3(0, -0.27, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part("Socket", tin(0.017, 0.02, 0.06), black, Vector3(0, -0.545, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; part("Bulb", ball(0.03, 0.078), glow(Color(1.0, 0.7, 0.36), 8.0), Vector3(0, -0.61, 0))
    shine(Vector3(0, -0.62, 0), Color(1.0, 0.75, 0.48), 1.7, 6.5, 0.6); save("HangingBulb")

func tube():
    start("Tube", Lamp.Flicker.FAILING); var body = scan("painted", Color(0.5, 0.5, 0.46), 3.0); var b = BoxMesh.new(); b.size = Vector3(1.24, 0.045, 0.1); part("Housing", b, body, Vector3(0, -0.022, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part("Glass", tin(0.015, 0.015, 1.14, 12), glow(Color(0.72, 1.0, 0.86), 3.2), Vector3(0, -0.062, 0), Vector3(0, 0, 90)); for s in [-1, 1]: part("End", tin(0.017, 0.017, 0.03, 12), plain(Color(0.3, 0.3, 0.3), 0.4, 0.7), Vector3(0.585 * s, -0.062, 0), Vector3(0, 0, 90))
    shine(Vector3(0, -0.11, 0), Color(0.7, 1.0, 0.86), 1.25, 5.2, 0.7); save("Tube")

func porch_light():
    start("PorchLight", Lamp.Flicker.FAILING); lamp.seen_from_afar = true; var iron = scan("metal", Color(0.07, 0.065, 0.06), 6.0, 0.5); var b = BoxMesh.new(); b.size = Vector3(0.1, 0.16, 0.02); part("Plate", b, iron, Vector3(0, 0, 0.01)); part("Arm", tin(0.009, 0.009, 0.13, 8), iron, Vector3(0, 0.05, 0.08), Vector3(90, 0, 0))
    part("Hood", tin(0.085, 0.025, 0.05, 6), iron, Vector3(0, 0.045, 0.14)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; part("Glass", tin(0.045, 0.06, 0.12, 6), glow(Color(1.0, 0.6, 0.26), 2.4), Vector3(0, -0.045, 0.14)); part("Bottom", tin(0.03, 0.05, 0.015, 6), iron, Vector3(0, -0.112, 0.14)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    shine(Vector3(0, -0.05, 0.24), Color(1.0, 0.62, 0.3), 1.6, 6.5, 2.0); save("PorchLight")

func night_light():      # plugged into the wall of the kids' room, low beside the crib
    start("NightLight", Lamp.Flicker.STEADY); var white = scan("painted", Color(0.6, 0.56, 0.5), 8.0); var b = BoxMesh.new(); b.size = Vector3(0.055, 0.075, 0.022); part("Plug", b, white, Vector3(0, 0, 0.011)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part("Moon", ball(0.038, 0.076), glow(Color(1.0, 0.58, 0.4), 2.6, Color(0.9, 0.7, 0.6)), Vector3(0, 0.05, 0.03), Vector3.ZERO, Vector3(1, 1, 0.45))
    shine(Vector3(0, 0.05, 0.1), Color(1.0, 0.58, 0.4), 0.85, 4.6, 0.6); save("NightLight")

func television():      # sits on the glass of the old TV in the kids' room
    start("Television", Lamp.Flicker.TELEVISION); var s = ShaderMaterial.new(); s.shader = load("res://Shaders/Static.gdshader"); var q = QuadMesh.new(); q.size = Vector2(0.3, 0.235); part("Screen", q, s, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var l = OmniLight3D.new(); l.name = "Light"; l.position = Vector3(0, 0, 0.15); l.light_color = Color(0.62, 0.78, 1.0); l.light_energy = 2.2; l.omni_range = 7.0; l.omni_attenuation = 1.1; l.light_volumetric_fog_energy = 1.5
    l.shadow_enabled = true; l.shadow_bias = 0.04; l.shadow_blur = 2.0; l.distance_fade_enabled = true; l.distance_fade_begin = 14.0; l.distance_fade_shadow = 9.0; l.distance_fade_length = 3.0; own(l); lamp.light = l; save("Television")
