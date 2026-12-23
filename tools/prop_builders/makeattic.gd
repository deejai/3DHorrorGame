extends SceneTree
# Builds the attic of the climax to match the flashback paintings, and saves it as a small text scene
const OUT = "res://Objects/Attic/Attic.tscn"
const W = 3.4        # half the width
const KNEE = 1.0     # height of the low side walls
const RIDGE = 3.7
const BACK = -5.2
const FRONT = 4.2
var attic: Node3D
var body: StaticBody3D
func _init():
    DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
    attic = Node3D.new(); attic.name = "Attic"
    var planks = wood("planks", "res://Textures/attic_planks.png", 0.5, Color(0.62, 0.58, 0.55)); var boards = wood("roof boards", "res://Textures/attic_planks.png", 0.6, Color(0.42, 0.38, 0.35)); var beam = wood("beams", "res://Textures/attic_beam.png", 0.8, Color(0.5, 0.44, 0.4))
    var iron = flat_mat("iron", Color(0.1, 0.09, 0.08), 0.5, 0.6); var cloth = flat_mat("dust sheet", Color(0.45, 0.43, 0.4)); var trunk = wood("trunks", "res://Textures/attic_beam.png", 1.2, Color(0.4, 0.26, 0.18))
    body = StaticBody3D.new(); body.name = "StaticBody3D"; own(body, attic)
    var L = FRONT - BACK; var mid = (FRONT + BACK) / 2.0
    box("Floor", Vector3(W * 2, 0.1, L), planks, Vector3(0, -0.05, mid)); solid(Vector3(W * 2 + 1, 0.4, L + 1), Vector3(0, -0.2, mid))
    var slope = Vector2(W, RIDGE - KNEE); var ang = rad_to_deg(slope.angle()); var len = slope.length()
    for s in [-1.0, 1.0]:
        box("KneeWall", Vector3(0.06, KNEE, L), boards, Vector3(W * s, KNEE / 2, mid)); solid(Vector3(0.4, 3.0, L), Vector3((W + 0.17) * s, 1.5, mid))
        box("Rail", Vector3(0.1, 0.12, L), beam, Vector3((W - 0.06) * s, KNEE, mid))
        var c = Vector3(W / 2 * s, (KNEE + RIDGE) / 2, mid)
        box("Roof", Vector3(len + 0.1, 0.05, L), boards, c + Vector3(0, 0.1, 0), Vector3(0, 0, -ang * s)); solid(Vector3(len, 0.3, L), c + Vector3(0, 0.2, 0), Vector3(0, 0, -ang * s))
        var z = BACK + 0.35
        while z < FRONT:
            box("Rafter", Vector3(len, 0.2, 0.11), beam, Vector3(c.x, c.y - 0.03, z), Vector3(0, 0, -ang * s)); z += 0.92
        z = BACK + 0.35
        while z < FRONT:
            box("Post", Vector3(0.09, KNEE, 0.09), beam, Vector3((W - 0.07) * s, KNEE / 2, z)); z += 0.92
    box("Ridge", Vector3(0.14, 0.26, L), beam, Vector3(0, RIDGE - 0.12, mid))
    for z in [BACK + 1.27, BACK + 3.11, BACK + 4.95, BACK + 6.79]: box("Collar", Vector3(2.9, 0.16, 0.1), beam, Vector3(0, 2.62, z))
    for z in [BACK, FRONT]: gable(z, boards); solid(Vector3(W * 2 + 1, 5, 0.4), Vector3(0, 2, z + (0.2 if z > 0 else -0.2)))
    window(beam)
    circle(Vector3(0, 0.004, -2.35), 1.25)
    # The hatch he climbs up through, behind him
    for s in [-1.0, 1.0]:
        box("HatchSide", Vector3(0.08, 0.06, 0.9), beam, Vector3(0.45 * s, 0.03, 3.65)); box("HatchEnd", Vector3(0.98, 0.06, 0.08), beam, Vector3(0, 0.03, 3.65 + 0.45 * s)); box("LadderRail", Vector3(0.05, 0.75, 0.05), beam, Vector3(0.27 * s, 0.3, 3.95), Vector3(-14, 0, 0))
    box("HatchHole", Vector3(0.84, 0.012, 0.84), flat_mat("dark", Color(0.004, 0.004, 0.004)), Vector3(0, 0.004, 3.65))
    # Forgotten things along the walls
    for t in [[Vector3(-2.65, 0, -1.2), Vector3(0.95, 0.5, 0.55), 8.0], [Vector3(-2.75, 0, -2.7), Vector3(0.75, 0.42, 0.5), -12.0], [Vector3(2.7, 0, -3.6), Vector3(0.9, 0.48, 0.55), 172.0], [Vector3(-2.7, 0, 1.3), Vector3(1.0, 0.55, 0.6), 94.0], [Vector3(2.75, 0, 0.9), Vector3(0.7, 0.4, 0.5), 80.0]]: chest(t[0], t[1], t[2], trunk, iron)
    var linen = flat_mat("stained sheet", Color(0.52, 0.49, 0.43)); linen.cull_mode = BaseMaterial3D.CULL_DISABLED; linen.detail_enabled = false
    var leather = flat_mat("boots", Color(0.12, 0.065, 0.035), 0.6)
    sheet_body("Billy", Vector3(-1.45, 0, 1.35), 24.0, 1.0, 1.0, 1, linen, leather); sheet_body("Merideth", Vector3(1.55, 0, 1.45), -31.0, 1.32, 0.93, 2, linen, leather); sheet_body("Peggy", Vector3(-1.95, 0, -0.45), 78.0, 0.82, 0.92, 3, linen, leather)
    lights()
    var p = PackedScene.new(); p.pack(attic); print("Attic ", ResourceSaver.save(p, OUT), " ", attic.get_child_count(), " parts"); quit()
func own(n, parent): parent.add_child(n, true); n.owner = attic
func wood(n, path, scale, tint):
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_texture = load(path); m.albedo_color = tint; m.roughness = 0.95; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * scale; return m
func flat_mat(n, c, rough = 0.95, metal = 0.0, glow = Color.BLACK, energy = 0.0):
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_color = c; m.roughness = rough; m.metallic = metal
    if energy > 0.0: m.emission_enabled = true; m.emission = glow; m.emission_energy_multiplier = energy
    return m
func mesh(n, me, m, pos, rot = Vector3.ZERO, parent = null):
    me.material = m; var i = MeshInstance3D.new(); i.name = n; i.mesh = me; i.position = pos; i.rotation_degrees = rot; own(i, parent if parent else attic); return i
func box(n, size, m, pos, rot = Vector3.ZERO, parent = null):
    var b = BoxMesh.new(); b.size = size; return mesh(n, b, m, pos, rot, parent)
func solid(size, pos, rot = Vector3.ZERO):
    var c = CollisionShape3D.new(); c.name = "CollisionShape3D"; c.shape = BoxShape3D.new(); c.shape.size = size; c.position = pos; c.rotation_degrees = rot; own(c, body)
func gable(z, m):
    var pts = [Vector3(-W, 0, z), Vector3(W, 0, z), Vector3(W, KNEE, z), Vector3(0, RIDGE + 0.1, z), Vector3(-W, KNEE, z)]; var inward = Vector3(0, 0, 1 if z < 0 else -1)
    var v = PackedVector3Array(); var n = PackedVector3Array()
    for t in [[0, 1, 2], [0, 2, 3], [0, 3, 4]]:
        var a = [pts[t[0]], pts[t[1]], pts[t[2]]]
        if (a[2] - a[0]).cross(a[1] - a[0]).dot(inward) < 0: a = [a[0], a[2], a[1]]
        for q in a: v.append(q); n.append(inward)
    var am = ArrayMesh.new(); var arr = []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(0, m)
    var i = MeshInstance3D.new(); i.name = "Gable"; i.mesh = am; own(i, attic)
func window(beam):
    var at = Vector3(0, 2.05, BACK + 0.05); var pane = CylinderMesh.new(); pane.top_radius = 0.46; pane.bottom_radius = 0.46; pane.height = 0.02; pane.radial_segments = 48
    mesh("Moonlight", pane, flat_mat("moonlit glass", Color(0.5, 0.62, 0.75), 0.3, 0.0, Color(0.62, 0.78, 1.0), 6.0), at, Vector3(90, 0, 0))
    var t = TorusMesh.new(); t.inner_radius = 0.44; t.outer_radius = 0.56; t.rings = 48; t.ring_segments = 10; mesh("WindowFrame", t, beam, at, Vector3(90, 0, 0))
    box("WindowBar", Vector3(0.05, 0.92, 0.04), beam, at + Vector3(0, 0, 0.03)); box("WindowBar", Vector3(0.92, 0.05, 0.04), beam, at + Vector3(0, 0, 0.03))
func circle(at, r):
    var chalk = flat_mat("chalk", Color(0.75, 0.73, 0.68), 1.0, 0.0, Color(0.7, 0.68, 0.62), 0.12); var holder = Node3D.new(); holder.name = "ChalkCircle"; holder.position = at; own(holder, attic)
    for k in [1.0, 0.93]:
        var t = TorusMesh.new(); t.outer_radius = r * k; t.inner_radius = r * k - 0.022; t.rings = 72; t.ring_segments = 4; var i = mesh("Ring", t, chalk, Vector3.ZERO, Vector3.ZERO, holder); i.scale = Vector3(1, 0.12, 1)
    var pts = []
    for k in 8: pts.append(Vector3(sin(TAU * k / 8), 0, cos(TAU * k / 8)) * r * 0.92)
    for k in 8:
        var a = pts[k]; var b = pts[(k + 3) % 8]; var d = b - a; box("Line", Vector3(0.018, 0.003, d.length()), chalk, (a + b) / 2, Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0), holder)
    var wax = flat_mat("wax", Color(0.75, 0.68, 0.52), 0.6, 0.0, Color(0.9, 0.5, 0.2), 0.12); var flame = flat_mat("flame", Color(1, 0.8, 0.4), 1.0, 0.0, Color(1.0, 0.62, 0.22), 7.0)
    for k in 9:
        var h = [0.2, 0.13, 0.24, 0.09, 0.17, 0.22, 0.12, 0.19, 0.15][k]; var q = Vector3(sin(TAU * (k + 0.5) / 9), 0, cos(TAU * (k + 0.5) / 9)) * (r + 0.13)
        var c = CylinderMesh.new(); c.top_radius = 0.026; c.bottom_radius = 0.032; c.height = h; c.radial_segments = 14; mesh("Candle", c, wax, q + Vector3.UP * h / 2, Vector3.ZERO, holder)
        if k % 4 == 3: continue      # some have burnt out
        var f = SphereMesh.new(); f.radius = 0.013; f.height = 0.06; f.radial_segments = 10; f.rings = 6; mesh("Flame", f, flame, q + Vector3.UP * (h + 0.035), Vector3.ZERO, holder)
func chest(at, size, yaw, m, iron):
    var c = Node3D.new(); c.name = "Trunk"; c.position = at; c.rotation_degrees.y = yaw; own(c, attic)
    box("Box", Vector3(size.x, size.y * 0.72, size.z), m, Vector3(0, size.y * 0.36, 0), Vector3.ZERO, c); box("Lid", Vector3(size.x * 1.02, size.y * 0.26, size.z * 1.03), m, Vector3(0, size.y * 0.86, 0), Vector3.ZERO, c)
    for s in [-0.36, 0.36]: box("Band", Vector3(0.045, size.y * 1.01, size.z * 1.05), iron, Vector3(size.x * s, size.y * 0.5, 0), Vector3.ZERO, c)
    box("Lock", Vector3(0.09, 0.11, 0.03), iron, Vector3(0, size.y * 0.7, size.z * 0.52), Vector3.ZERO, c); solid(size, at + Vector3(0, size.y / 2, 0), Vector3(0, yaw, 0))
# Somebody lying under a sheet: the cloth is a grid that rests on simple body shapes
func sheet_body(who, at, yaw, wide, tall, seed_value, linen, leather):
    var holder = Node3D.new(); holder.name = "Body" + who; holder.position = at; holder.rotation_degrees.y = yaw; own(holder, attic)
    var noise = FastNoiseLite.new(); noise.seed = seed_value; noise.frequency = 2.2; noise.fractal_octaves = 3
    var shapes = [[0.02, -0.8, 0.12, 0.13, 0.2], [0.0, -0.36, 0.25 * wide, 0.34, 0.23 * lerp(1.0, wide, 0.6)], [0.0, 0.05, 0.2 * wide, 0.26, 0.19 * wide], [-0.13, 0.5, 0.1 * wide, 0.52, 0.13], [0.14, 0.52, 0.1 * wide, 0.5, 0.14], [-0.33 * wide, -0.2, 0.08, 0.34, 0.1], [0.32 * wide, -0.16, 0.08, 0.36, 0.1]]
    var nx = 44; var nz = 84; var hx = 0.52 * lerp(1.0, wide, 0.5); var z0 = -1.02 * tall; var z1 = 0.86 * tall; var hs = []
    for iz in nz + 1:
        for ix in nx + 1:
            var x = lerp(-hx, hx, ix / float(nx)); var z = lerp(z0, z1, iz / float(nz)); var top = 0.0
            for s in shapes:
                var q = pow((x - s[0]) / s[2], 2) + pow((z / tall - s[1]) / s[3], 2)
                top = max(top, s[4] * sqrt(max(1.0 - q, 0.0)))
            hs.append(top)
    for pass_index in 5:      # the cloth hangs between the high points, it doesn't follow every hollow
        var next = hs.duplicate()
        for iz in range(1, nz):
            for ix in range(1, nx):
                var k = iz * (nx + 1) + ix; next[k] = max(hs[k], (hs[k - 1] + hs[k + 1] + hs[k - nx - 1] + hs[k + nx + 1]) / 4.0 * 0.985)
        hs = next
    var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for iz in nz + 1:
        for ix in nx + 1:
            var x = lerp(-hx, hx, ix / float(nx)); var z = lerp(z0, z1, iz / float(nz)); var h = hs[iz * (nx + 1) + ix]; var fold = noise.get_noise_2d(x * 3.2, z * 1.4)
            var edge = 1.0 + 0.07 * noise.get_noise_2d(z * 4.0 + 9.0, sign(x))
            st.set_uv(Vector2(ix / float(nx), iz / float(nz))); st.add_vertex(Vector3(x * edge, h + 0.006 + absf(fold) * 0.035 * (0.35 + min(h * 5.0, 1.0)), z + 0.04 * noise.get_noise_2d(x * 4.0, z * 0.2 + 30.0)))
    for iz in nz:
        for ix in nx:
            var k = iz * (nx + 1) + ix
            for i in [k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]: st.add_index(i)
    st.generate_normals(); var path = "res://Objects/Attic/Sheet%s.res" % who; var am = st.commit(); am.surface_set_material(0, linen); ResourceSaver.save(am, path, ResourceSaver.FLAG_COMPRESS); am.take_over_path(path)
    var i = MeshInstance3D.new(); i.name = "Sheet"; i.mesh = am; own(i, holder)
    for s in [-1.0, 1.0]:
        var b = CapsuleMesh.new(); b.radius = 0.048; b.height = 0.27; mesh("Boot", b, leather, Vector3(0.14 * s, 0.13, 0.93 * tall), Vector3(12, 0, -18 * s), holder); var a = CapsuleMesh.new(); a.radius = 0.045; a.height = 0.2; mesh("Ankle", a, leather, Vector3(0.125 * s, 0.055, 0.86 * tall), Vector3(90, 0, 0), holder)

func lights():
    var m = SpotLight3D.new(); m.name = "MoonThroughWindow"; m.position = Vector3(0, 2.25, BACK + 0.3); m.light_color = Color(0.55, 0.72, 1.0); m.light_energy = 5.5; m.spot_range = 11.0; m.spot_angle = 38.0; m.spot_attenuation = 0.7; m.shadow_enabled = true; m.light_volumetric_fog_energy = 0.9; own(m, attic); m.look_at_from_position(m.position, Vector3(0, 0.2, 0.6), Vector3.UP)
    for c in [["CandleLight", Vector3(-0.9, 0.5, -1.35), 2.6, 4.6, Color(1.0, 0.52, 0.2)], ["CandleLight", Vector3(1.0, 0.5, -2.7), 2.2, 4.6, Color(1.0, 0.52, 0.2)], ["Bulb", Vector3(0, 2.8, 0.6), 1.7, 6.5, Color(1.0, 0.74, 0.45)]]:
        var o = OmniLight3D.new(); o.name = c[0]; o.position = c[1]; o.light_energy = c[2]; o.omni_range = c[3]; o.light_color = c[4]; o.shadow_enabled = c[0] == "CandleLight"; own(o, attic)
    var g = SphereMesh.new(); g.radius = 0.035; g.height = 0.09; mesh("BulbGlass", g, flat_mat("bulb", Color(1, 0.9, 0.7), 0.3, 0.0, Color(1.0, 0.8, 0.5), 3.0), Vector3(0, 2.85, 0.6)); box("BulbWire", Vector3(0.012, 0.7, 0.012), flat_mat("wire", Color(0.02, 0.02, 0.02)), Vector3(0, 3.24, 0.6))
