extends SceneTree
# Builds the story props out of simple shapes and saves them as small text scenes
const OUT = "res://Objects/StoryProps/"
var prop: Node3D
var mats = {}

func _init():
    DirAccess.make_dir_recursive_absolute(OUT)
    crib(); bear(); frame(); mirror(false); mirror(true); necklace(); cord(); offering_box()
    quit()

# A texture is laid over the shape from three sides, so the parts need no UVs; tiles is repeats per metre
func mat(n, color, rough = 0.85, metal = 0.0, texture = "", tiles = 1.0):
    if not mats.has(n):
        var m = StandardMaterial3D.new()
        m.resource_name = n
        m.albedo_color = color
        m.roughness = rough
        m.metallic = metal
        if texture != "":
            m.albedo_texture = load("res://Textures/%s.png" % texture)
            m.uv1_triplanar = true
            m.uv1_scale = Vector3.ONE * tiles
        mats[n] = m
    return mats[n]
func start(n):
    prop = Node3D.new(); prop.name = n; mats = {}
func add(n, mesh, m, pos, rot = Vector3.ZERO, scl = Vector3.ONE):
    var i = MeshInstance3D.new()
    i.name = n; mesh.material = m; i.mesh = mesh; i.position = pos; i.rotation_degrees = rot; i.scale = scl
    prop.add_child(i, true); i.owner = prop
    return i
func box(n, size, m, pos, rot = Vector3.ZERO):
    var b = BoxMesh.new(); b.size = size
    return add(n, b, m, pos, rot)
func ball(n, r, m, pos, scl = Vector3.ONE, rot = Vector3.ZERO):
    var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 24; s.rings = 12
    return add(n, s, m, pos, rot, scl)
func save(file):
    var p = PackedScene.new(); p.pack(prop)
    print(file, " ", ResourceSaver.save(p, OUT + file), " ", prop.get_child_count(), " parts"); prop.free()

func crib():
    start("Crib")
    var wood = mat("paint", Color(0.8, 0.77, 0.72), 0.7, 0.0, "old_paint", 1.6)
    var sheet = mat("sheet", Color(0.62, 0.6, 0.56), 1.0)
    for x in [-0.325, 0.325]:
        for z in [-0.575, 0.575]:
            box("Post", Vector3(0.05, 0.95, 0.05), wood, Vector3(x, 0.475, z))
            ball("Knob", 0.032, wood, Vector3(x, 0.97, z))
        for y in [0.32, 0.86]:
            box("SideRail", Vector3(0.03, 0.05, 1.1), wood, Vector3(x, y, 0))
        for k in 10:
            box("Slat", Vector3(0.018, 0.5, 0.028), wood, Vector3(x, 0.59, -0.495 + k * 0.11))
    for z in [-0.575, 0.575]:
        for y in [0.32, 0.86]:
            box("EndRail", Vector3(0.6, 0.05, 0.03), wood, Vector3(0, y, z))
        for k in 5:
            box("Slat", Vector3(0.028, 0.5, 0.018), wood, Vector3(-0.22 + k * 0.11, 0.59, z))
    box("Mattress", Vector3(0.6, 0.12, 1.1), sheet, Vector3(0, 0.38, 0))
    box("Blanket", Vector3(0.61, 0.02, 0.5), mat("blanket", Color(0.42, 0.3, 0.32), 1.0), Vector3(0, 0.445, 0.29))
    ball("Pillow", 0.17, sheet, Vector3(0, 0.45, -0.4), Vector3(1.2, 0.28, 0.7))
    var body = StaticBody3D.new(); body.name = "StaticBody3D"; prop.add_child(body); body.owner = prop
    for s in [[Vector3(0.7, 0.44, 1.2), Vector3(0, 0.22, 0)], [Vector3(0.05, 0.9, 1.2), Vector3(-0.325, 0.45, 0)], [Vector3(0.05, 0.9, 1.2), Vector3(0.325, 0.45, 0)],
            [Vector3(0.7, 0.9, 0.05), Vector3(0, 0.45, -0.575)], [Vector3(0.7, 0.9, 0.05), Vector3(0, 0.45, 0.575)]]:
        var c = CollisionShape3D.new(); c.name = "CollisionShape3D"; c.shape = BoxShape3D.new(); c.shape.size = s[0]; c.position = s[1]
        body.add_child(c, true); c.owner = prop
    save("Crib.tscn")

func bear():
    start("TeddyBear")
    var fur = mat("fur", Color(0.5, 0.31, 0.17), 1.0, 0.0, "worn_fur", 5.0)
    var pale = mat("pale fur", Color(0.74, 0.55, 0.37), 1.0, 0.0, "worn_fur", 7.0)
    var black = mat("eyes", Color(0.02, 0.02, 0.02), 0.15)
    ball("Body", 0.085, fur, Vector3(0, 0.09, 0), Vector3(1, 1.1, 0.9))
    ball("Belly", 0.06, pale, Vector3(0, 0.085, 0.032), Vector3(1, 1.1, 0.85))
    ball("Head", 0.07, fur, Vector3(0, 0.225, 0.005))
    ball("Snout", 0.03, pale, Vector3(0, 0.208, 0.062), Vector3(1.1, 0.85, 0.9))
    ball("Nose", 0.009, black, Vector3(0, 0.217, 0.09), Vector3(1.3, 0.9, 0.8))
    for s in [-1.0, 1.0]:
        ball("Ear", 0.026, fur, Vector3(0.052 * s, 0.282, 0), Vector3(1, 1, 0.55))
        ball("InnerEar", 0.016, pale, Vector3(0.052 * s, 0.282, 0.01), Vector3(1, 1, 0.5))
        ball("Eye", 0.0075, black, Vector3(0.026 * s, 0.24, 0.063))
        ball("Arm", 0.03, fur, Vector3(0.092 * s, 0.115, 0.025), Vector3(0.85, 1.9, 0.85), Vector3(-25, 0, 38 * s))
        ball("Leg", 0.035, fur, Vector3(0.055 * s, 0.035, 0.09), Vector3(0.95, 0.95, 1.9), Vector3(0, 18 * s, 0))
        ball("Foot", 0.026, pale, Vector3(0.074 * s, 0.037, 0.148), Vector3(1, 1, 0.4), Vector3(0, 18 * s, 0))
    save("TeddyBear.tscn")

func border(w, h, t, d, m, base):
    box("FrameTop", Vector3(w, t, d), m, Vector3(0, base + h - t / 2, 0))
    box("FrameBottom", Vector3(w, t, d), m, Vector3(0, base + t / 2, 0))
    for s in [-1.0, 1.0]:
        box("FrameSide", Vector3(t, h - t * 2, d), m, Vector3((w - t) / 2 * s, base + h / 2, 0))

func frame():
    start("PictureFrame")
    var wood = mat("frame", Color(0.5, 0.3, 0.18), 0.45, 0.0, "attic_beam", 2.5)
    border(0.24, 0.31, 0.025, 0.02, wood, 0.0)
    box("Back", Vector3(0.22, 0.29, 0.008), wood, Vector3(0, 0.155, -0.006))
    var photo = mat("photo", Color.WHITE, 0.35)
    photo.albedo_texture = load("res://Images/flashbacks/christina_photo.png")
    photo.emission_enabled = true
    photo.emission_texture = photo.albedo_texture
    # Just enough to notice it in the dark room
    photo.emission_energy_multiplier = 0.2
    var q = QuadMesh.new(); q.size = Vector2(0.195, 0.26)
    add("Photo", q, photo, Vector3(0, 0.155, 0.001))
    # Lean the whole thing back on its stand
    for c in prop.get_children():
        c.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)), Vector3.ZERO) * c.transform
    box("Stand", Vector3(0.04, 0.2, 0.008), wood, Vector3(0, 0.095, -0.075), Vector3(18, 0, 0))
    save("PictureFrame.tscn")

func mirror(broken):
    start("BrokenMirror" if broken else "Mirror")
    var wood = mat("frame", Color(0.55, 0.35, 0.22), 0.5, 0.0, "attic_beam", 1.5)
    border(0.7, 0.9, 0.05, 0.05, wood, 0.0)
    box("Back", Vector3(0.62, 0.82, 0.01), mat("back", Color(0.05, 0.045, 0.04), 0.95) if broken else wood, Vector3(0, 0.45, -0.01))
    # Old, dark glass. No highlights: the yard light would show up in it as a white disc
    var glass = mat("glass", Color(0.4, 0.45, 0.47) if broken else Color(0.3, 0.35, 0.37), 0.4)
    if not broken:
        glass.emission_enabled = true
        glass.emission = Color(0.2, 0.26, 0.3)
        glass.emission_energy_multiplier = 0.12
    glass.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    if not broken:
        var q = QuadMesh.new(); q.size = Vector2(0.6, 0.8)
        add("Glass", q, glass, Vector3(0, 0.45, 0.012))
    else:
        # What's left of the glass, still stuck in the frame
        var shards = [[[-0.3, 0.05], [-0.05, 0.05], [-0.22, 0.24]], [[-0.3, 0.05], [-0.22, 0.24], [-0.3, 0.47]], [[-0.05, 0.05], [0.12, 0.05], [0.02, 0.17]],
            [[0.3, 0.05], [0.3, 0.36], [0.17, 0.05]], [[0.3, 0.36], [0.3, 0.62], [0.19, 0.44]], [[-0.3, 0.85], [-0.3, 0.6], [-0.13, 0.85]],
            [[-0.13, 0.85], [-0.02, 0.68], [0.08, 0.85]], [[0.3, 0.85], [0.08, 0.85], [0.21, 0.66]]]
        for s in shards:
            var a = ArrayMesh.new(); var arr = []; arr.resize(Mesh.ARRAY_MAX)
            var tilt = 0.004 + 0.003 * (shards.find(s) % 3)
            var v = PackedVector3Array(); for p in s: v.append(Vector3(p[0], p[1], 0.008 + tilt * (1 if s.find(p) == 1 else 0)))
            var n = (v[2] - v[0]).cross(v[1] - v[0]).normalized()
            if n.z < 0: v = PackedVector3Array([v[0], v[2], v[1]]); n = -n
            arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n])
            a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); a.surface_set_material(0, glass)
            var i = MeshInstance3D.new(); i.name = "Shard"; i.mesh = a; prop.add_child(i, true); i.owner = prop
    save(prop.name + ".tscn")

func necklace():
    start("Necklace")
    var silver = mat("silver", Color(0.8, 0.8, 0.82), 0.25, 0.9)
    silver.emission_enabled = true; silver.emission = Color(0.5, 0.5, 0.52); silver.emission_energy_multiplier = 0.15
    var t = TorusMesh.new(); t.inner_radius = 0.054; t.outer_radius = 0.058; t.rings = 40; t.ring_segments = 8
    add("Chain", t, silver, Vector3(0, 0.003, -0.01), Vector3.ZERO, Vector3(0.85, 1, 1.15))
    var d = SphereMesh.new(); d.radius = 0.013; d.height = 0.038; d.radial_segments = 4; d.rings = 1
    add("Diamond", d, silver, Vector3(0, 0.008, 0.075), Vector3(90, 0, 0), Vector3(1, 1, 0.6))
    save("Necklace.tscn")

func offering_box():
    start("OfferingBox")
    var wood = mat("dark wood", Color(0.95, 0.55, 0.32), 0.55, 0.0, "attic_beam", 2.0)
    var burnt = mat("burnt marks", Color(0.03, 0.02, 0.015), 0.95)
    var brass = mat("brass", Color(0.62, 0.45, 0.18), 0.35, 0.8)
    var felt = mat("red felt", Color(0.5, 0.05, 0.06), 1.0)
    # The lock has to catch the eye in a dark room
    brass.emission_enabled = true; brass.emission = Color(0.62, 0.42, 0.14); brass.emission_energy_multiplier = 0.5
    # A box open at the top: floor, four sides, felt inside
    box("Bottom", Vector3(0.34, 0.015, 0.22), wood, Vector3(0, 0.0075, 0))
    for s in [-1.0, 1.0]:
        box("Side", Vector3(0.015, 0.12, 0.22), wood, Vector3(0.1625 * s, 0.06, 0))
        box("Front", Vector3(0.34, 0.12, 0.015), wood, Vector3(0, 0.06, 0.1025 * s))
        box("Band", Vector3(0.022, 0.124, 0.226), brass, Vector3(0.12 * s, 0.061, 0))
    box("Felt", Vector3(0.31, 0.05, 0.19), felt, Vector3(0, 0.04, 0))
    # The lid turns on the back edge
    var lid = Node3D.new(); lid.name = "Lid"; lid.position = Vector3(0, 0.12, -0.11); prop.add_child(lid); lid.owner = prop
    var parts = [[Vector3(0.35, 0.02, 0.23), wood, Vector3(0, 0.01, 0.11)], [Vector3(0.24, 0.004, 0.006), burnt, Vector3(0, 0.021, 0.11)], [Vector3(0.006, 0.004, 0.17), burnt, Vector3(0, 0.021, 0.11)]]
    for s in parts:
        var b = BoxMesh.new(); b.size = s[0]; b.material = s[1]
        var i = MeshInstance3D.new(); i.name = "Part"; i.mesh = b; i.position = s[2]; lid.add_child(i, true); i.owner = prop
    var ring = TorusMesh.new(); ring.inner_radius = 0.066; ring.outer_radius = 0.072; ring.rings = 32; ring.ring_segments = 6; ring.material = burnt
    var r = MeshInstance3D.new(); r.name = "Ring"; r.mesh = ring; r.position = Vector3(0, 0.02, 0.11); r.scale = Vector3(1, 0.4, 1); lid.add_child(r); r.owner = prop
    # Heart-shaped lock plate on the front, with a dark heart for the keyhole
    heart("Lock", 0.044, brass, Vector3(0, 0.064, 0.1115))
    heart("Keyhole", 0.016, burnt, Vector3(0, 0.066, 0.1122))
    # Solid sides, open on top so the thing inside can be reached
    var body = StaticBody3D.new(); body.name = "StaticBody3D"; prop.add_child(body); body.owner = prop
    for s in [[Vector3(0.34, 0.03, 0.22), Vector3(0, 0.015, 0)], [Vector3(0.02, 0.12, 0.22), Vector3(-0.16, 0.06, 0)], [Vector3(0.02, 0.12, 0.22), Vector3(0.16, 0.06, 0)],
            [Vector3(0.34, 0.12, 0.02), Vector3(0, 0.06, -0.1)], [Vector3(0.34, 0.12, 0.02), Vector3(0, 0.06, 0.1)]]:
        var c = CollisionShape3D.new(); c.name = "CollisionShape3D"; c.shape = BoxShape3D.new(); c.shape.size = s[0]; c.position = s[1]
        body.add_child(c, true); c.owner = prop
    save("OfferingBox.tscn")

func heart(n, size, m, pos):
    var v = PackedVector3Array(); var nor = PackedVector3Array(); var pts = []
    for k in 48:
        var t = TAU * k / 48.0
        pts.append(Vector3(16 * pow(sin(t), 3), 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t), 0) / 17.0 * size)
    for k in 48:
        v.append_array([Vector3.ZERO, pts[k], pts[(k + 1) % 48]]); nor.append_array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
    var a = ArrayMesh.new(); var arr = []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nor
    a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); a.surface_set_material(0, m)
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    var i = MeshInstance3D.new(); i.name = n; i.mesh = a; i.position = pos; prop.add_child(i); i.owner = prop

func cord():
    start("AtticCord")
    var c = CylinderMesh.new(); c.top_radius = 0.006; c.bottom_radius = 0.006; c.height = 1.15; c.radial_segments = 8
    add("Cord", c, mat("cord", Color(0.72, 0.66, 0.52), 1.0), Vector3(0, 0.625, 0))
    ball("Handle", 0.026, mat("handle", Color(0.35, 0.2, 0.1), 0.5), Vector3(0, 0.035, 0), Vector3(1, 1.35, 1))
    save("AtticCord.tscn")
