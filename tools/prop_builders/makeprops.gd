extends SceneTree
# Builds the story props out of simple shapes and saves them as small text scenes. The cloth in the crib is saved beside it as .res files
const OUT = "res://Objects/StoryProps/"
var prop: Node3D
var mats = {}

func _init():
    DirAccess.make_dir_recursive_absolute(OUT)
    crib(); bear(); frame(); mirror(false); mirror(true); necklace(); cord(); offering_box(); attic_ladder()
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
    var sheet = cloth("sheet", Color(0.72, 0.68, 0.6)); var case = cloth("pillow case", Color(0.76, 0.71, 0.62)); case.uv2_offset = Vector3(0.35, 0.2, 0.6)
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
    var quilt = StandardMaterial3D.new(); quilt.resource_name = "quilt"; quilt.albedo_texture = load("res://Textures/crib_quilt.jpg"); quilt.albedo_color = Color(0.86, 0.82, 0.76); quilt.roughness = 1.0; quilt.metallic_specular = 0.2; quilt.cull_mode = BaseMaterial3D.CULL_DISABLED
    quilt.normal_enabled = true; quilt.normal_scale = 0.8; quilt.normal_texture = load("res://Textures/crib_quilt_normal.jpg"); dirt(quilt, "spills", 0.9)
    bedding(sheet, case, quilt)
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
        shards()
    save(prop.name + ".tscn")

# What's left of the glass: cracks run out from where it was hit, and most of the pieces in the middle have fallen out.
# Every piece sits a little crooked, so each one mirrors another bit of the room.
func shards():
    var glass = mat("shards", Color(0.6, 0.66, 0.68), 0.06, 0.8); glass.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    var edge = mat("edges", Color(0.62, 0.74, 0.72), 0.3); edge.cull_mode = BaseMaterial3D.CULL_DISABLED
    var rng = RandomNumberGenerator.new(); rng.seed = 11
    var hit = Vector2(0.04, 0.5); var pane = PackedVector2Array([Vector2(-0.3, 0.05), Vector2(0.3, 0.05), Vector2(0.3, 0.85), Vector2(-0.3, 0.85)]); var rays = []
    for k in 14:
        var hole = rng.randf_range(0.07, 0.2); rays.append([TAU * (k + rng.randf_range(-0.32, 0.32)) / 14.0, hole, hole + rng.randf_range(0.07, 0.17)])
    var faces = SurfaceTool.new(); faces.begin(Mesh.PRIMITIVE_TRIANGLES); var lines = SurfaceTool.new(); lines.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in 14:
        var one = rays[k]; var two = rays[(k + 1) % 14]
        for ring in 2:
            if ring == 0 and rng.randf() < 0.6: continue
            var near = 1 + ring; var piece = PackedVector2Array([hit + Vector2.from_angle(one[0]) * one[near], hit + Vector2.from_angle(two[0]) * two[near]])
            piece.append(hit + Vector2.from_angle(two[0]) * (two[2] if ring == 0 else 2.0)); piece.append(hit + Vector2.from_angle(one[0]) * (one[2] if ring == 0 else 2.0))
            for cut in Geometry2D.intersect_polygons(piece, pane):
                for part in Geometry2D.offset_polygon(cut, -0.0012):
                    var lean = Vector2(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.09, 0.09)); var n = Vector3(lean.x, lean.y, 1.0).normalized(); var middle = Vector2.ZERO; var v = []
                    for q in part: middle += q / part.size()
                    for q in part: v.append(Vector3(q.x, q.y, 0.014 - (q - middle).dot(lean) * 0.35))
                    for t in range(1, v.size() - 1):
                        for corner in [v[0], v[t], v[t + 1]]: faces.set_normal(n); faces.add_vertex(corner)
                    for t in v.size():
                        var from = v[t]; var to = v[(t + 1) % v.size()]; var side = (to - from).cross(Vector3.BACK).normalized() * 0.0016
                        for corner in [from, to, to + side, from, to + side, from + side]: lines.set_normal(n); lines.add_vertex(corner + Vector3(0, 0, 0.0008))
    var mesh = faces.commit(); lines.commit(mesh); mesh.surface_set_material(0, glass); mesh.surface_set_material(1, edge)
    var i = MeshInstance3D.new(); i.name = "Shards"; i.mesh = mesh; prop.add_child(i, true); i.owner = prop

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


# ---- The attic ladder. AtticLadder.gd swings $Hatch and slides $Hatch/Section1 to 3 out of it, so keep those names, and $Hole and $Candlelight ----
const LADDER_ANGLE = 1.13        # open_angle in AtticLadder.gd: the steps are level when the hatch hangs at this angle
const LADDER_SLIDE = 0.7         # slide_length: three steps, so the steps stay evenly spaced from one section to the next
const HATCH = Vector2(0.55, 1.1)

func attic_ladder():
    start("AtticLadder")
    prop.set_script(load("res://Objects/StoryProps/AtticLadder.gd"))
    # Three versions of the wood, so that the steps don't all have the same knot
    var wood = []
    for k in 3:
        var m = grained("old wood " + "abc"[k], [Color(0.74, 0.6, 0.45), Color(0.66, 0.55, 0.42), Color(0.78, 0.65, 0.5)][k], 1.7); m.uv1_offset = Vector3(0.31, 0.47, 0.13) * k; wood.append(m)
    var boards = grained("raw boards", Color(0.5, 0.41, 0.33), 1.1)
    var paint = mat("ceiling paint", Color(0.62, 0.58, 0.51), 0.85, 0.0, "old_paint", 1.3); dirt(paint, "grime", 1.4)
    var iron = load("res://Materials/Worn/BlackIron.tres")

    # What can be seen through the opening is worked out by the material: the ceiling above it has no hole
    var hole = ShaderMaterial.new(); hole.resource_name = "up into the attic"; hole.shader = load("res://Objects/StoryProps/AtticHole.gdshader")
    hole.set_shader_parameter("planks", load("res://Textures/attic_planks.png")); hole.set_shader_parameter("beams", load("res://Textures/attic_beam.png")); hole.set_shader_parameter("opening", HATCH)
    var face = PlaneMesh.new(); face.size = HATCH; face.orientation = PlaneMesh.FACE_Y; face.flip_faces = true
    add("Hole", face, hole, Vector3(0, -0.003, HATCH.y / 2)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    # A painted frame round it, with a thinner bead inside
    for s in [-1.0, 1.0]:
        plank("Trim" + ("Left" if s < 0 else "Right"), 1.23, Vector2(0.065, 0.024), paint, Vector3(0.3075 * s, -0.012, 0.55), "z"); plank("BeadSide", 1.1, Vector2(0.014, 0.036), paint, Vector3(0.272 * s, -0.018, 0.55), "z")
    plank("TrimHinge", 0.55, Vector2(0.024, 0.065), paint, Vector3(0, -0.012, -0.0325), "x"); plank("TrimEnd", 0.55, Vector2(0.024, 0.065), paint, Vector3(0, -0.012, 1.1325), "x")

    var hatch = group("Hatch", prop, Vector3(0, -0.02, 0))
    # Painted like the ceiling below, bare boards above, which is the side that shows when it hangs open
    plank("Panel", 1.096, Vector2(0.546, 0.014), paint, Vector3(0, -0.003, 0.55), "z", hatch)
    for k in 3: plank("Board", 1.09, Vector2(0.182, 0.012), boards, Vector3(-0.181 + 0.181 * k, 0.01 + 0.0015 * (k % 2), 0.55), "z", hatch).rotation_degrees.z = [0.0, 180.0, 0.0][k]
    for z in [0.1, 1.0]: plank("Batten", 0.5, Vector2(0.018, 0.06), wood[1], Vector3(0, 0.024, z), "x", hatch)
    for s in [-1.0, 1.0]:
        plank("Hinge", 0.2, Vector2(0.03, 0.005), iron, Vector3(0.245 * s, 0.019, 0.105), "z", hatch); cylinder("HingePin", 0.009, 0.05, iron, Vector3(0.245 * s, 0.017, 0.004), Vector3(0, 0, 90), hatch)
        for z in [0.05, 0.12, 0.185]: cylinder("Bolt", 0.0055, 0.006, iron, Vector3(0.245 * s, 0.023, z), Vector3.ZERO, hatch)
    var ring = TorusMesh.new(); ring.inner_radius = 0.02; ring.outer_radius = 0.026; ring.rings = 20; ring.ring_segments = 6; put("Ring", ring, iron, Transform3D(Basis(), Vector3(0, -0.012, 1.02)), hatch)

    for k in 3:
        var side = 0.2 - 0.032 * k; var part = group("Section%d" % (k + 1), hatch, Vector3(0, 0.045 + 0.03 * k, 0))
        plank("RailLeft", 1.05, Vector2(0.028, 0.06), wood[k], Vector3(-side, 0, 0.575), "z", part); plank("RailRight", 1.05, Vector2(0.028, 0.06), wood[(k + 1) % 3], Vector3(side, 0, 0.575), "z", part)
        for r in (4 if k == 2 else 3):
            var at = Vector3(0, 0, 0.17 + LADDER_SLIDE / 3.0 * r); var level = Basis(Vector3.RIGHT, -LADDER_ANGLE); var step = BoxMesh.new(); step.size = Vector3(0.022, side * 2 - 0.028, 0.07)
            put("Rung%d" % (r + 1), step, wood[(k + r) % 3], Transform3D(level * Basis(Vector3.BACK, -PI / 2), at), part)
            for s in [-1.0, 1.0]: cylinder("Bolt", 0.007, 0.004, iron, at + Vector3((side + 0.0155) * s, 0, 0), Vector3(0, 0, 90), part)
        # The irons that hold it to the section above
        if k > 0:
            for s in [-1.0, 1.0]:
                for z in [0.075, 0.33]: put("Iron", iron_strap(Vector3(0.006, 0.075, 0.032)), iron, Transform3D(Basis(), Vector3((side + 0.0165) * s, -0.012, z)), part)

    # The candles up there. AtticLadder.gd turns it up as the hatch opens
    var light = OmniLight3D.new(); light.name = "Candlelight"; light.position = Vector3(0, -0.12, 0.6); light.light_color = Color(1, 0.58, 0.26); light.light_energy = 1.4; light.omni_range = 3.6; prop.add_child(light); light.owner = prop
    save("AtticLadder.tscn")

# Wood with its grain along y, which is why plank() builds everything standing and turns it
func grained(n, color, tiles):
    var m = mat(n, color, 0.95, 0.0, "attic_beam", tiles); m.uv1_triplanar_sharpness = 4.0; m.normal_enabled = true; m.normal_scale = 0.6; m.normal_texture = load("res://Textures/attic_beam_normal.jpg"); dirt(m, "grime", 0.8); return m
func dirt(m, kind, metres):
    m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; m.detail_albedo = load("res://Materials/Worn/%s.png" % kind); m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.uv2_triplanar = true; m.uv2_scale = Vector3.ONE / metres
func group(n, parent, pos):
    var g = Node3D.new(); g.name = n; g.position = pos; parent.add_child(g); g.owner = prop; return g
func put(n, mesh, m, where, parent):
    var i = MeshInstance3D.new(); i.name = n; mesh.material = m; i.mesh = mesh; i.transform = where; parent.add_child(i, true); i.owner = prop; return i
func cylinder(n, r, h, m, pos, rot, parent):
    var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.radial_segments = 10; c.rings = 0; return put(n, c, m, Transform3D(Basis.from_euler(rot * PI / 180.0), pos), parent)
func iron_strap(size):
    var b = BoxMesh.new(); b.size = size; return b
# size: across and up
func plank(n, long, size, m, pos, along, parent = null):
    var b = BoxMesh.new(); b.size = Vector3(size.x, long, size.y); return put(n, b, m, Transform3D(Basis(Vector3.RIGHT, PI / 2) if along == "z" else Basis(Vector3.BACK, -PI / 2), pos), parent if parent else prop)

# ---- What lies in the crib: every piece is a grid of points that a function puts in place. The mattress is 0.6 by 1.1 m and its top is at 0.445 ----
const BED_TOP = 0.445
func cloth(n, color):
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_color = color; m.roughness = 1.0; m.metallic_specular = 0.2; m.albedo_texture = load("res://Textures/House/cloth_albedo.jpg"); m.normal_enabled = true; m.normal_texture = load("res://Textures/House/cloth_normal.jpg"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 4.0; dirt(m, "spills", 0.8); return m

func bedding(sheet, case, quilt):
    var noise = FastNoiseLite.new(); noise.seed = 8; noise.frequency = 1.0; noise.fractal_octaves = 2
    var fold = func(x, z): return pow(1.0 - absf(noise.get_noise_2d(x, z)), 6.0)      # sharp creases in between soft hollows
    # The sheet is stretched over the mattress and tucked in under it
    var over = func(a, half, r): return [a, 0.0] if absf(a) < half - r else ([(half - r + r * sin((absf(a) - half + r) / r)) * sign(a), r - r * cos((absf(a) - half + r) / r)] if absf(a) < half - r + r * PI / 2 else [half * sign(a), r + absf(a) - half + r - r * PI / 2])
    piece("Mattress", 36, 60, sheet, func(u, v):
        var x = over.call((u - 0.5) * 0.82, 0.3, 0.03); var z = over.call((v - 0.5) * 1.32, 0.55, 0.03); var flat = 1.0 - smoothstep(0.0, 0.02, maxf(x[1], z[1]))
        var y = BED_TOP - maxf(x[1], z[1]) + flat * (0.005 * fold.call(x[0] * 5.0, z[0] * 2.2 + 3.0) - 0.004 - 0.005 * exp(-pow(z[0] / 0.3, 2.0)) * exp(-pow(x[0] / 0.2, 2.0)))
        return Vector3(x[0] + 0.004 * noise.get_noise_2d(y * 22.0, z[0] * 9.0) * (1.0 - flat), y, z[0]))
    # The pillow: thin at the seam, drawn in between its corners, with a hollow where a head lay. u goes once round it
    var tilt = Transform3D(Basis(Vector3.UP, 0.13) * Basis(Vector3.RIGHT, 0.1), Vector3(-0.012, BED_TOP + 0.030, -0.405))
    piece("Pillow", 56, 26, case, func(u, v):
        var a = u * 4.0; var b = v * 2.0 - 1.0; var top = 1.0 if a < 2.0 else -1.0; var c = (a - 1.0) if a < 2.0 else (3.0 - a)
        var thick = pow(maxf(1.0 - pow(absf(c), 3.2), 0.0), 0.55) * pow(maxf(1.0 - pow(absf(b), 3.0), 0.0), 0.55)
        var x = c * 0.215 * (1.0 - 0.10 * (1.0 - b * b) * c * c); var z = b * 0.125 * (1.0 - 0.13 * (1.0 - c * c) * b * b)
        var y = thick * (0.043 if top > 0.0 else 0.027) * top
        if top > 0.0: y -= 0.022 * exp(-pow((x + 0.02) / 0.085, 2.0) - pow((z - 0.01) / 0.065, 2.0)); y += thick * (0.012 * fold.call(x * 7.0 + 20.0, z * 7.0) - 0.007)
        return tilt * Vector3(x, y, z))
    # The quilt was thrown over the foot end: rumpled, wider than the mattress, one corner folded back
    var line = Vector2(-0.6, -0.8).normalized(); var from = Vector2(-0.15, 0.13); var roll = 0.011
    piece("Quilt", 60, 56, quilt, func(u, v):
        var p = Vector2((u - 0.5) * 0.66, 0.075 + v * 0.50); p += Vector2(noise.get_noise_2d(p.y * 3.0, 5.0) * 0.03, noise.get_noise_2d(p.x * 4.0 + 9.0, 2.0) * 0.05 + 0.05 * p.x)
        var lift = 0.0; var past = (p - from).dot(line)
        if past > 0.0:      # rolls round the fold and lies back on itself
            var turn = minf(past / roll, PI); p += line * (roll * sin(turn) - past - maxf(past - roll * PI, 0.0)); lift = roll * (1.0 - cos(turn)) + 0.004 * noise.get_noise_2d(p.x * 20.0, p.y * 20.0)
        var side = over.call(p.x, 0.307, 0.018); var bear = smoothstep(0.17, 0.10, Vector2(p.x, p.y).length())
        var rumple = 0.030 * fold.call(p.x * 2.6 + p.y * 1.5, p.y * 2.1 - p.x + 7.0) + 0.012 * noise.get_noise_2d(p.x * 5.0, p.y * 5.0) - 0.004
        var foot = over.call(p.y, 0.556, 0.018)
        return Vector3(side[0], BED_TOP + 0.007 + lift + maxf(rumple, 0.0) * (1.0 - bear) * (1.0 - smoothstep(0.0, 0.02, maxf(side[1], foot[1]))) - maxf(side[1], foot[1]) - 0.005 * smoothstep(0.03, 0.0, v), foot[0]))
    # Its loose end has slipped out between two bars and hangs down the front
    piece("QuiltEnd", 14, 24, quilt, func(u, v):
        var out = v * 0.25; var wide = lerpf(0.062, 0.17, smoothstep(0.15, 0.9, v)); var w = (u - 0.5) * wide; var bend = minf(out, 0.045); var down = maxf(out - 0.045, 0.0)
        var crease = 0.012 * sin(u * 13.0 + 0.6) * smoothstep(0.0, 0.3, v) * lerpf(1.0, 0.7, v)
        return Vector3(-0.292 - 0.070 * sin(bend / 0.045 * PI / 2) + crease * smoothstep(0.02, 0.08, out) + 0.010 * down / 0.2, BED_TOP + 0.012 - 0.030 * (1.0 - cos(bend / 0.045 * PI / 2)) - down + 0.6 * crease * (1.0 - smoothstep(0.02, 0.08, out)), 0.33 + w + 0.05 * down - 0.014 * sin(v * 5.0) + down * (u - 0.5) * 0.1), Vector2(0.28, 0.5))

# at(u, v) gives the place of each point, 0 to 1 both ways. patch: the share of the picture on it
func piece(n, across, along, m, at, patch = Vector2.ONE):
    var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in along + 1:
        for j in across + 1:
            var u = float(j) / across; var v = float(k) / along; st.set_uv(Vector2(u, v) * patch); st.add_vertex(at.call(u, v))
    for k in along:
        for j in across:
            var a = k * (across + 1) + j; var b = a + across + 1
            for i in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(i)
    st.generate_normals(); st.generate_tangents(); var mesh = st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); mesh.surface_set_material(0, m)
    var path = OUT + "Crib%s.res" % n; mesh.resource_name = n; mesh.surface_set_material(0, null); ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS); mesh.take_over_path(path)
    var i = MeshInstance3D.new(); i.name = n; i.mesh = mesh; i.set_surface_override_material(0, m); prop.add_child(i, true); i.owner = prop
