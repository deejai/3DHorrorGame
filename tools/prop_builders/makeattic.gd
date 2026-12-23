extends SceneTree
# Builds the attic of the climax to match the flashback paintings, and saves it as a small text scene.
# The meshes too big for a text scene (the sheets and the boot) go beside it. The pictures come from tools/house_textures/props.py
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
    # Every beam starts at the same place in the picture, so three versions of it keep neighbours from looking alike
    var beams = [beam, wood("beams b", "res://Textures/attic_beam.png", 0.8, Color(0.47, 0.42, 0.39), Vector3(0.37, 0.41, 0.63)), wood("beams c", "res://Textures/attic_beam.png", 0.8, Color(0.52, 0.45, 0.4), Vector3(0.71, 0.77, 0.19))]; var k = 0
    var iron = flat_mat("iron", Color(0.1, 0.09, 0.08), 0.5, 0.6); var trunk = wood("trunks", "res://Textures/attic_beam.png", 1.2, Color(0.4, 0.26, 0.18))
    body = StaticBody3D.new(); body.name = "StaticBody3D"; own(body, attic)
    var L = FRONT - BACK; var mid = (FRONT + BACK) / 2.0
    box("Floor", Vector3(W * 2, 0.1, L), planks, Vector3(0, -0.05, mid)); solid(Vector3(W * 2 + 1, 0.4, L + 1), Vector3(0, -0.2, mid))
    var slope = Vector2(W, RIDGE - KNEE); var ang = rad_to_deg(slope.angle()); var len = slope.length()
    for s in [-1.0, 1.0]:
        box("KneeWall", Vector3(0.06, KNEE, L), boards, Vector3(W * s, KNEE / 2, mid)); solid(Vector3(0.4, 3.0, L), Vector3((W + 0.17) * s, 1.5, mid))
        timber("Rail", L, 0.1, 0.12, beam, Vector3((W - 0.06) * s, KNEE, mid), "z")
        var c = Vector3(W / 2 * s, (KNEE + RIDGE) / 2, mid)
        box("Roof", Vector3(len + 0.1, 0.05, L), boards, c + Vector3(0, 0.1, 0), Vector3(0, 0, -ang * s)); solid(Vector3(len, 0.3, L), c + Vector3(0, 0.2, 0), Vector3(0, 0, -ang * s))
        var z = BACK + 0.35
        while z < FRONT:
            timber("Rafter", len, 0.2, 0.11, beams[k % 3], Vector3(c.x, c.y - 0.03, z), "x", -ang * s); z += 0.92; k += 1
        z = BACK + 0.35
        while z < FRONT:
            box("Post", Vector3(0.09, KNEE, 0.09), beams[k % 3], Vector3((W - 0.07) * s, KNEE / 2, z)); z += 0.92; k += 1
    timber("Ridge", L, 0.14, 0.26, beam, Vector3(0, RIDGE - 0.12, mid), "z")
    for z in [BACK + 1.27, BACK + 3.11, BACK + 4.95, BACK + 6.79]: timber("Collar", 2.9, 0.16, 0.1, beams[k % 3], Vector3(0, 2.62, z), "x"); k += 1
    for z in [BACK, FRONT]: gable(z, boards); solid(Vector3(W * 2 + 1, 5, 0.4), Vector3(0, 2, z + (0.2 if z > 0 else -0.2)))
    window(beam)
    circle(Vector3(0, 0.004, -2.35), 1.25)
    # The hatch he climbs up through, behind him
    for s in [-1.0, 1.0]:
        timber("HatchSide", 0.9, 0.08, 0.06, beam, Vector3(0.45 * s, 0.03, 3.65), "z"); timber("HatchEnd", 0.98, 0.06, 0.08, beam, Vector3(0, 0.03, 3.65 + 0.45 * s), "x"); box("LadderRail", Vector3(0.05, 0.75, 0.05), beam, Vector3(0.27 * s, 0.3, 3.95), Vector3(-14, 0, 0))
    box("HatchHole", Vector3(0.84, 0.012, 0.84), flat_mat("dark", Color(0.004, 0.004, 0.004)), Vector3(0, 0.004, 3.65))
    # Forgotten things along the walls
    for t in [[Vector3(-2.65, 0, -1.2), Vector3(0.95, 0.5, 0.55), 8.0], [Vector3(-2.75, 0, -2.7), Vector3(0.75, 0.42, 0.5), -12.0], [Vector3(2.7, 0, -3.6), Vector3(0.9, 0.48, 0.55), 172.0], [Vector3(-2.7, 0, 1.3), Vector3(1.0, 0.55, 0.6), 94.0], [Vector3(2.75, 0, 0.9), Vector3(0.7, 0.4, 0.5), 80.0]]: chest(t[0], t[1], t[2], trunk, iron)
    var linen = cloth("stained sheet", Color(0.62, 0.58, 0.5), 1.3); linen.cull_mode = BaseMaterial3D.CULL_DISABLED; linen.vertex_color_use_as_albedo = true
    var shoe = boot()
    # who, where, turned, wide, tall, seed, boots, what the leg wears
    sheet_body("Billy", Vector3(-1.45, 0, 1.35), 24.0, 1.0, 1.0, 1, linen, shoe, leather("work boots", Color(0.42, 0.27, 0.16)), cloth("denim", Color(0.13, 0.16, 0.24), 0.0), 0.062)
    sheet_body("Merideth", Vector3(1.55, 0, 1.45), -31.0, 1.32, 0.93, 2, linen, shoe, leather("tan boots", Color(0.6, 0.45, 0.3)), cloth("brown trousers", Color(0.2, 0.14, 0.1), 0.0), 0.066)
    sheet_body("Peggy", Vector3(-1.95, 0, -0.45), 78.0, 0.82, 0.92, 3, linen, shoe, leather("black boots", Color(0.13, 0.12, 0.12)), flat_mat("cold skin", Color(0.36, 0.33, 0.31), 0.7), 0.045)
    lights()
    var p = PackedScene.new(); p.pack(attic); print("Attic ", ResourceSaver.save(p, OUT), " ", attic.get_child_count(), " parts"); quit()
func own(n, parent): parent.add_child(n, true); n.owner = attic
# The grain in both wood pictures runs up and down: along y on an upright face, along z on a flat one
func wood(n, path, scale, tint, offset = Vector3.ZERO):
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_texture = load(path); m.albedo_color = tint; m.roughness = 0.95; m.uv1_triplanar = true; m.uv1_triplanar_sharpness = 4.0; m.uv1_scale = Vector3.ONE * scale; m.uv1_offset = offset
    m.normal_enabled = true; m.normal_scale = 0.45; m.normal_texture = load(path.replace(".png", "_normal.jpg")); return m
func cloth(n, tint, stained):      # stained: how wide the stains are laid, 0 for none
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_color = tint; m.roughness = 1.0; m.metallic_specular = 0.2; m.albedo_texture = load("res://Textures/House/cloth_albedo.jpg"); m.normal_enabled = true; m.normal_texture = load("res://Textures/House/cloth_normal.jpg"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 2.4
    if stained > 0.0: m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; m.detail_albedo = load("res://Materials/Worn/spills.png"); m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.uv2_triplanar = true; m.uv2_scale = Vector3.ONE / stained
    return m
func leather(n, tint):
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_color = tint; m.roughness = 0.8; m.albedo_texture = load("res://Textures/House/leather_albedo.jpg"); m.normal_enabled = true; m.normal_texture = load("res://Textures/House/leather_normal.jpg"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 5.0
    m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; m.detail_albedo = load("res://Materials/Worn/grime.png"); m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.uv2_triplanar = true; m.uv2_scale = Vector3.ONE * 2.5; return m
func flat_mat(n, c, rough = 0.95, metal = 0.0, glow = Color.BLACK, energy = 0.0):
    var m = StandardMaterial3D.new(); m.resource_name = n; m.albedo_color = c; m.roughness = rough; m.metallic = metal
    if energy > 0.0: m.emission_enabled = true; m.emission = glow; m.emission_energy_multiplier = energy
    return m
func mesh(n, me, m, pos, rot = Vector3.ZERO, parent = null):
    me.material = m; var i = MeshInstance3D.new(); i.name = n; i.mesh = me; i.position = pos; i.rotation_degrees = rot; own(i, parent if parent else attic); return i
func box(n, size, m, pos, rot = Vector3.ZERO, parent = null):
    var b = BoxMesh.new(); b.size = size; return mesh(n, b, m, pos, rot, parent)
# A beam lying down. It is built standing and then turned, so that the grain runs along it. high and deep are its other two sides; tilt is only for "x"
func timber(n, long, high, deep, m, pos, along, tilt = 0.0, parent = null):
    return box(n, Vector3(high, long, deep), m, pos, Vector3(90, 0, 0) if along == "z" else Vector3(0, 0, tilt - 90.0), parent)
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
    var at = Vector3(0, 2.05, BACK + 0.05); var round_pane = ArrayMesh.new(); var v = PackedVector3Array(); var uv = PackedVector2Array(); var nor = PackedVector3Array(); var arr = []; arr.resize(Mesh.ARRAY_MAX)
    for k in 40:
        for a in [null, TAU * k / 40, TAU * (k + 1) / 40]: var q = Vector2.ZERO if a == null else Vector2(sin(a), cos(a)); v.append(Vector3(q.x, q.y, 0) * 0.47); uv.append(Vector2(0.5 + q.x / 2, 0.5 - q.y / 2)); nor.append(Vector3(0, 0, 1))
    arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nor; arr[Mesh.ARRAY_TEX_UV] = uv; round_pane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    # The sky and the dirt are one picture that shines by itself
    var glass = flat_mat("moonlit glass", Color(0.03, 0.035, 0.04), 0.35); glass.emission_enabled = true; glass.emission = Color.BLACK; glass.emission_texture = load("res://Textures/attic_window.jpg"); glass.emission_energy_multiplier = 2.2
    round_pane.surface_set_material(0, glass); var i = MeshInstance3D.new(); i.name = "Moonlight"; i.mesh = round_pane; i.position = at; own(i, attic)
    var t = TorusMesh.new(); t.inner_radius = 0.44; t.outer_radius = 0.56; t.rings = 48; t.ring_segments = 10; mesh("WindowFrame", t, beam, at, Vector3(90, 0, 0))
    box("WindowBar", Vector3(0.05, 0.92, 0.04), beam, at + Vector3(0, 0, 0.03)); timber("WindowBar", 0.92, 0.05, 0.04, beam, at + Vector3(0, 0, 0.03), "x")
# The chalk is one picture on the floor, drawn to fit the boards under it: if the circle or the floor moves, draw it again
func circle(at, r):
    var holder = Node3D.new(); holder.name = "ChalkCircle"; holder.position = at; own(holder, attic)
    var chalk = flat_mat("chalk", Color(0.7, 0.69, 0.65), 1.0); chalk.albedo_texture = load("res://Textures/attic_chalk.png"); chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; chalk.metallic_specular = 0.1; chalk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; chalk.texture_repeat = false
    var plane = PlaneMesh.new(); plane.size = Vector2(2.8, 2.8); mesh("Chalk", plane, chalk, Vector3.ZERO, Vector3.ZERO, holder).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var wax = flat_mat("wax", Color(0.75, 0.68, 0.52), 0.6, 0.0, Color(0.9, 0.5, 0.2), 0.12); var flame = flat_mat("flame", Color(1, 0.8, 0.4), 1.0, 0.0, Color(1.0, 0.62, 0.22), 7.0)
    for k in 9:
        var h = [0.2, 0.13, 0.24, 0.09, 0.17, 0.22, 0.12, 0.19, 0.15][k]; var q = Vector3(sin(TAU * (k + 0.5) / 9), 0, cos(TAU * (k + 0.5) / 9)) * (r + 0.13)
        var c = CylinderMesh.new(); c.top_radius = 0.026; c.bottom_radius = 0.032; c.height = h; c.radial_segments = 14; mesh("Candle", c, wax, q + Vector3.UP * h / 2, Vector3.ZERO, holder)
        var pool = CylinderMesh.new(); pool.top_radius = 0.03; pool.bottom_radius = 0.037 + 0.014 * (k * 5 % 4) / 3.0; pool.height = 0.006; pool.radial_segments = 14; pool.rings = 0; mesh("Wax", pool, wax, q + Vector3(0.006 * (k % 3 - 1), 0.0, 0.005), Vector3.ZERO, holder).scale = Vector3(1, 1, 0.8 + 0.1 * (k % 4))
        if k % 4 == 3: continue      # some have burnt out
        var f = SphereMesh.new(); f.radius = 0.013; f.height = 0.06; f.radial_segments = 10; f.rings = 6; mesh("Flame", f, flame, q + Vector3.UP * (h + 0.035), Vector3.ZERO, holder)
func chest(at, size, yaw, m, iron):
    var c = Node3D.new(); c.name = "Trunk"; c.position = at; c.rotation_degrees.y = yaw; own(c, attic)
    timber("Box", size.x, size.y * 0.72, size.z, m, Vector3(0, size.y * 0.36, 0), "x", 0.0, c); timber("Lid", size.x * 1.02, size.y * 0.26, size.z * 1.03, m, Vector3(0, size.y * 0.86, 0), "x", 0.0, c)
    for s in [-0.36, 0.36]: box("Band", Vector3(0.045, size.y * 1.01, size.z * 1.05), iron, Vector3(size.x * s, size.y * 0.5, 0), Vector3.ZERO, c)
    box("Lock", Vector3(0.09, 0.11, 0.03), iron, Vector3(0, size.y * 0.7, size.z * 0.52), Vector3.ZERO, c); solid(size, at + Vector3(0, size.y / 2, 0), Vector3(0, yaw, 0))
# Somebody lying under a sheet: the cloth is a grid that rests on simple body shapes
func sheet_body(who, at, yaw, wide, tall, seed_value, linen, shoe, hide, leg, leg_thick):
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
            # What has soaked through, at the throat and the chest
            var wet = 1.15 - Vector2((x - 0.05 * sign(yaw)) / 0.17, (z / tall + 0.5) / 0.24).length() + 0.8 * noise.get_noise_2d(x * 1.4 + 50.0, z * 1.4); st.set_color(Color(1, 1, 1).lerp(Color(0.2, 0.05, 0.03), smoothstep(0.1, 0.45, wet) * 0.88).lerp(Color(0.13, 0.03, 0.02), smoothstep(0.5, 0.9, wet)))
            st.set_uv(Vector2(ix / float(nx), iz / float(nz))); st.add_vertex(Vector3(x * edge, h + 0.006 + absf(fold) * 0.035 * (0.35 + min(h * 5.0, 1.0)), z + 0.04 * noise.get_noise_2d(x * 4.0, z * 0.2 + 30.0)))
    for iz in nz:
        for ix in nx:
            var k = iz * (nx + 1) + ix
            for i in [k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]: st.add_index(i)
    st.generate_normals(); var path = "res://Objects/Attic/Sheet%s.res" % who; var am = st.commit(); am.surface_set_material(0, linen); ResourceSaver.save(am, path, ResourceSaver.FLAG_COMPRESS); am.take_over_path(path)
    var i = MeshInstance3D.new(); i.name = "Sheet"; i.mesh = am; own(i, holder)
    for s in [-1.0, 1.0]:      # on their backs: the soles face away and the toes fall outwards
        var b = MeshInstance3D.new(); b.name = "Boot"; b.mesh = shoe; b.position = Vector3(0.135 * s, 0.075, 0.9 * tall); b.basis = Basis(Vector3.BACK, deg_to_rad(-26.0 * s - 5.0 * seed_value + 10.0)) * Basis(Vector3.RIGHT, deg_to_rad(-72.0)) * Basis.from_scale(Vector3.ONE * (1.0 if who == "Billy" else 0.88)); b.set_surface_override_material(0, hide); own(b, holder)
        var a = CylinderMesh.new(); a.top_radius = leg_thick; a.bottom_radius = leg_thick * 1.05; a.height = 0.22; a.radial_segments = 14; a.rings = 1; mesh("Ankle", a, leg, Vector3(0.135 * s, 0.07, 0.72 * tall), Vector3(90, 0, 0), holder)

# A laced work boot standing on y = 0 with its toe at +z: rings of leather from the top of the shaft down round the heel and out to the toe, on a rubber sole
func boot():
    # inner edge (z, y), outer edge (z, y), half the width
    var rings = [[0.05, 0.245, -0.062, 0.25, 0.053], [0.056, 0.243, -0.068, 0.247, 0.057], [0.055, 0.225, -0.066, 0.232, 0.056], [0.049, 0.18, -0.058, 0.18, 0.047], [0.05, 0.135, -0.058, 0.12, 0.043], [0.058, 0.118, -0.068, 0.065, 0.041], [0.066, 0.108, -0.066, 0.018, 0.039], [0.08, 0.1, -0.02, 0.012, 0.038], [0.1, 0.088, 0.05, 0.012, 0.043], [0.128, 0.074, 0.11, 0.012, 0.05], [0.158, 0.068, 0.155, 0.012, 0.05], [0.184, 0.06, 0.188, 0.014, 0.043], [0.203, 0.045, 0.208, 0.016, 0.029], [0.21, 0.03, 0.212, 0.02, 0.012]]
    var sides = 16; var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for q in rings:
        var a = Vector3(0, q[1], q[0]); var b = Vector3(0, q[3], q[2])
        for s in sides + 1:
            var t = TAU * s / sides; var c = cos(t); var d = sin(t); st.add_vertex(a.lerp(b, 0.5 - 0.5 * sign(c) * pow(absf(c), 0.75)) + Vector3.RIGHT * q[4] * sign(d) * pow(absf(d), 0.75))
    for k in rings.size() - 1:
        for s in sides:
            var a = k * (sides + 1) + s; var b = a + sides + 1
            for i in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(i)
    st.generate_normals(); var am = st.commit()
    var rubber = SurfaceTool.new(); rubber.begin(Mesh.PRIMITIVE_TRIANGLES); rubber.set_smooth_group(-1)
    var outline = []; var half = [[-0.078, 0.018], [-0.066, 0.034], [-0.03, 0.043], [0.02, 0.041], [0.06, 0.044], [0.11, 0.054], [0.16, 0.053], [0.193, 0.042], [0.213, 0.024], [0.219, 0.008]]
    for h in half: outline.append(Vector2(h[1], h[0]))
    half.reverse()
    for h in half: outline.append(Vector2(-h[1], h[0]))
    slab(rubber, outline, 0.0, 0.017, Color(0.055, 0.05, 0.045)); slab(rubber, outline.filter(func(o): return o.y < 0.005) , -0.02, 0.0, Color(0.04, 0.036, 0.033))
    for k in 5:      # laces
        var y = 0.118 + 0.026 * k; var z = [0.062, 0.057, 0.054, 0.056, 0.06][k]
        for s in [-1.0, 1.0]: strap(rubber, Vector3(-0.022 * s, y - 0.008, z - 0.004), Vector3(0.022 * s, y + 0.014, z - 0.004), 0.0035, Color(0.24, 0.2, 0.14))
    rubber.generate_normals(); rubber.commit(am)
    var sole = flat_mat("sole", Color.WHITE, 0.85); sole.vertex_color_use_as_albedo = true; am.surface_set_material(1, sole)
    var path = "res://Objects/Attic/Boot.res"; ResourceSaver.save(am, path, ResourceSaver.FLAG_COMPRESS); am.take_over_path(path); return am
func slab(st, outline, low, high, color):
    st.set_color(color); var n = outline.size()
    for k in n:
        var a = outline[k]; var b = outline[(k + 1) % n]; var p = [Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high, b.y), Vector3(a.x, high, a.y)]
        for i in [0, 1, 2, 0, 2, 3]: st.add_vertex(p[i])
        if k > 0 and k < n - 1:
            for q in [[low, k + 1, k], [high, k, k + 1]]: st.add_vertex(Vector3(outline[0].x, q[0], outline[0].y)); st.add_vertex(Vector3(outline[q[1]].x, q[0], outline[q[1]].y)); st.add_vertex(Vector3(outline[q[2]].x, q[0], outline[q[2]].y))
func strap(st, a, b, thick, color):
    st.set_color(color); var up = (b - a).cross(Vector3.BACK).normalized() * thick; var out = Vector3(0, 0, thick * 1.6)
    for q in [[a - up, b - up, b + out, a + out], [a + out, b + out, b + up, a + up]]:
        for i in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[i])

func lights():
    var m = SpotLight3D.new(); m.name = "MoonThroughWindow"; m.position = Vector3(0, 2.25, BACK + 0.3); m.light_color = Color(0.55, 0.72, 1.0); m.light_energy = 5.5; m.spot_range = 11.0; m.spot_angle = 38.0; m.spot_attenuation = 0.7; m.shadow_enabled = true; m.light_volumetric_fog_energy = 0.9; own(m, attic); m.look_at_from_position(m.position, Vector3(0, 0.2, 0.6), Vector3.UP)
    for c in [["CandleLight", Vector3(-0.9, 0.5, -1.35), 2.6, 4.6, Color(1.0, 0.52, 0.2)], ["CandleLight", Vector3(1.0, 0.5, -2.7), 2.2, 4.6, Color(1.0, 0.52, 0.2)], ["Bulb", Vector3(0, 2.8, 0.6), 1.7, 6.5, Color(1.0, 0.74, 0.45)]]:
        var o = OmniLight3D.new(); o.name = c[0]; o.position = c[1]; o.light_energy = c[2]; o.omni_range = c[3]; o.light_color = c[4]; o.shadow_enabled = c[0] == "CandleLight"; own(o, attic)
    var g = SphereMesh.new(); g.radius = 0.035; g.height = 0.09; mesh("BulbGlass", g, flat_mat("bulb", Color(1, 0.9, 0.7), 0.3, 0.0, Color(1.0, 0.8, 0.5), 3.0), Vector3(0, 2.85, 0.6)); box("BulbWire", Vector3(0.012, 0.7, 0.012), flat_mat("wire", Color(0.02, 0.02, 0.02)), Vector3(0, 3.24, 0.6))
