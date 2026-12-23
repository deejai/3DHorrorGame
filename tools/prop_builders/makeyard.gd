extends Node
# Builds everything outside the house: ground, street, fence, trees, weeds, the houses around it and the street lamp.
# Writes Objects/House/Yard.tscn, the meshes in Objects/House/Yard/ and Objects/Lamps/StreetLamp.tscn.
# Run it as a scene (makeyard.tscn), because Lamp.gd needs the autoloads. Lengths are metres; the house stands at 0, the street is at +z.
const OUT = "res://Objects/House/Yard/"
const MAT = "res://Materials/House/"
const FENCE_X = 7.517            # the side fences, already in House.tscn
const FRONT_X = 8.95             # the front yard is wider: its fence stands just outside the walls that stop the player
const FRONT_Z = 14.72
const PATH_X = 0.317             # the stepping stones and the gate
const PAVEMENT = Vector2(15.0, 16.5)
const NEAR_KERB = 17.5
const FAR_KERB = 23.9
const FAR_PAVEMENT = Vector2(25.0, 26.4)
const POLES = [-7.6, 27.0, -42.0]
const POLE_Z = 24.55
var rng = RandomNumberGenerator.new()
var yard: Node3D
var no_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A pile of triangles that becomes one surface of a mesh
class Soup:
    var v = PackedVector3Array(); var n = PackedVector3Array(); var uv = PackedVector2Array(); var c = PackedColorArray(); var i = PackedInt32Array()
    func corner(p, normal, u, color = Color.WHITE):
        v.append(p); n.append(normal); uv.append(u); c.append(color); return v.size() - 1
    func quad(a, b, c2, d, normal = null, uvs = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], colors = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]):      # clockwise from where it is seen
        if normal == null: normal = (d - a).cross(b - a).normalized()
        var k = v.size(); var p = [a, b, c2, d]
        for j in 4: corner(p[j], normal, uvs[j], colors[j])
        i.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))
    func tri(a, b, c2, normal = null):
        if normal == null: normal = (c2 - a).cross(b - a).normalized()
        var k = v.size(); corner(a, normal, Vector2(a.x, a.y)); corner(b, normal, Vector2(b.x, b.y)); corner(c2, normal, Vector2(c2.x, c2.y)); i.append_array(PackedInt32Array([k, k + 1, k + 2]))
    func block(t: Transform3D, size: Vector3, bottom = true):       # a box; t is its middle
        var h = size / 2; var o = []
        for y in [-1, 1]:
            for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: o.append(t * Vector3(q.x * h.x, y * h.y, q.y * h.z))
        quad(o[4], o[5], o[6], o[7]); quad(o[7], o[6], o[2], o[3]); quad(o[5], o[4], o[0], o[1]); quad(o[6], o[5], o[1], o[2]); quad(o[4], o[7], o[3], o[0])
        if bottom: quad(o[3], o[2], o[1], o[0])
    func tube(points: Array, radii: Array, sides: int, uv_round = 1.0, uv_long = 1.0, root = 0.0):       # root spreads the first rings into the lobes of a tree foot
        var up = (points[1] - points[0]).normalized(); var side = up.cross(Vector3(0.31, 0.17, 0.93)).normalized(); var first = v.size(); var along = 0.0
        for k in points.size():
            var dir = (points[min(k + 1, points.size() - 1)] - points[max(k - 1, 0)]).normalized(); side = (side - dir * side.dot(dir)).normalized(); var other = dir.cross(side)
            if k: along += points[k].distance_to(points[k - 1])
            for s in sides + 1:
                var a = TAU * s / sides; var r = radii[k]
                if root > 0.0: r *= 1.0 + root * exp(-along / 0.38) * (0.75 + 0.55 * cos(a * 5.0 + 0.7) + 0.25 * cos(a * 3.0)) + 0.05 * sin(a * 4.0 + along * 1.7)
                var d = side * cos(a) + other * sin(a); corner(points[k] + d * r, d, Vector2(uv_round * s / sides, along * uv_long))
        for k in points.size() - 1:
            for s in sides:
                var a = first + k * (sides + 1) + s; var b = a + sides + 1; i.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
    func tidy():       # drops the corners no triangle uses
        var new = {}; var o = [v, n, uv, c, i]; v = PackedVector3Array(); n = PackedVector3Array(); uv = PackedVector2Array(); c = PackedColorArray(); i = PackedInt32Array()
        for k in o[4]:
            if not new.has(k): new[k] = corner(o[0][k], o[1][k], o[2][k], o[3][k])
            i.append(new[k])
    func arrays():
        var t = SurfaceTool.new(); var a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
        t.create_from_arrays(a); t.generate_tangents(); return t.commit_to_arrays()

func _ready():
    rng.seed = 1723; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    for old in DirAccess.get_files_at(OUT): DirAccess.remove_absolute(OUT + old)
    yard = Node3D.new(); yard.name = "Yard"
    sky(); ground(); street(); fence(); trees(); weeds(); houses(); wires()
    street_lamp()
    var lamp = load("res://Objects/Lamps/StreetLamp.tscn").instantiate(); lamp.position = Vector3(POLES[0], 0, POLE_Z); own(lamp, "Scenery/Street")
    mist()
    car()
    var p = PackedScene.new(); p.pack(yard); var file = "res://Objects/House/Yard.tscn"; print("Yard.tscn ", ResourceSaver.save(p, file))
    var text = FileAccess.get_file_as_string(file); if not "uid=\"uid://bo50qe0bn4mp5\"" in text.left(200): FileAccess.open(file, FileAccess.WRITE).store_string(text.replace(" format=3]\n", " format=3 uid=\"uid://bo50qe0bn4mp5\"]\n"))      # House.tscn finds the yard by this number
    get_tree().quit()

# Only what can be walked on goes straight under Yard. Everything else lives in Yard/Scenery, which the walking bot of the tests skips
func own(node, parent = "Scenery"):
    var at = yard
    for step in parent.split("/", false):
        if not at.has_node(step): var group = Node3D.new(); group.name = step; at.add_child(group); group.owner = yard
        at = at.get_node(step)
    at.add_child(node, true); node.owner = yard; return node
# Saves the mesh and puts it in the yard. parts: [soup, material] for each surface
func save(n, parts, lods = false):
    var im = ImporterMesh.new()
    for p in parts: im.add_surface(Mesh.PRIMITIVE_TRIANGLES, p[0].arrays(), [], {}, load(MAT + p[1] + ".tres"), p[1], Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if lods else 0)
    if lods: im.generate_lods(25, 60, [])
    var m = im.get_mesh(); var path = OUT + n + ".res"; var count = 0
    for p in parts: count += p[0].i.size() / 3
    var e = ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS); print("%-14s %6d triangles, %d KB, error %d" % [n, count, FileAccess.get_file_as_bytes(path).size() / 1024, e]); return load(path)
func put(n, mesh, parent = "Scenery", t = Transform3D.IDENTITY, shadow = true, reach = 0.0):
    var i = MeshInstance3D.new(); i.name = n; i.mesh = mesh; i.transform = t
    if not shadow: i.cast_shadow = no_shadow
    if reach > 0.0: i.visibility_range_end = reach; i.visibility_range_end_margin = 2.0
    return own(i, parent)
func turn(yaw, at = Vector3.ZERO, size = 1.0): return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
func r(a, b): return rng.randf_range(a, b)

# ---- Sky: a dome that takes the same fog as the ground, so there is no line where the world ends ----
func sky():
    var s = Soup.new(); var rings = 10; var sides = 24
    for y in rings + 1:
        for k in sides + 1: var up = lerp(-0.12, PI / 2, float(y) / rings); var d = Vector3(cos(TAU * k / sides) * cos(up), sin(up), sin(TAU * k / sides) * cos(up)); s.corner(d * 93.0, -d, Vector2(float(k) / sides, float(y) / rings))
    for y in rings:
        for k in sides: var a = y * (sides + 1) + k; var b = a + sides + 1; s.i.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
    put("Sky", save("Sky", [[s, "FoggySky"]]), "Scenery", Transform3D.IDENTITY, false)

# ---- Ground ----
func to_path(x, z):       # how far a place is from the trodden line between the gate, the front door and the back door
    var best = 99.0; var line = [Vector2(PATH_X, 15.0), Vector2(PATH_X, 5.0), Vector2(4.2, 6.0), Vector2(6.2, 4.9), Vector2(6.3, -3.6), Vector2(5.2, -6.2), Vector2(1.5, -7.2)]
    for k in line.size() - 1: best = min(best, Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), line[k], line[k + 1])) + (0.0 if k == 0 else 0.35))
    return best
func to_house(x, z): return Vector2(max(abs(x) - 5.0, 0.0), max(abs(z) - 5.0, 0.0)).length()
func bump(x, z): return 0.5 * sin(x * 0.83 + 1.3 * sin(z * 0.41)) + 0.5 * sin(z * 0.71 + 1.7 * sin(x * 0.37))
func height(x, z):
    var inside = abs(x) < FRONT_X and z < FRONT_Z and z > -16.0
    var h = -0.03 + bump(x, z) * 0.012
    if not inside:
        var out = max(abs(x) - FRONT_X, -16.0 - z); h += clamp(out / 6.0, 0.0, 1.0) * (0.12 + 0.12 * bump(x * 0.5, z * 0.5))
        if z > FRONT_Z: h = -0.05 + bump(x, z) * 0.015
        if z > 26.4: h += clamp((z - 26.4) / 5.0, 0.0, 1.0) * 0.12
    if z > NEAR_KERB + 0.05 and z < FAR_KERB - 0.05: h = -0.6
    return h
func lines(from, to, dense_from, dense_to, step):
    var a = []; var x = dense_from; var s = step
    while x > from: s *= 1.35; x -= s; a.push_front(max(x, from))
    x = dense_from
    while x < dense_to: a.append(x); x += step
    s = step
    while x < to: a.append(min(x, to)); s *= 1.35; x += s
    a.append(to); return a
func ground():
    var s = Soup.new(); var xs = lines(-95.0, 95.0, -9.45, 9.45, 0.9); var zs = lines(-95.0, 95.0, -16.2, 14.4, 0.9)
    zs = zs.filter(func(z): return z < 14.5 or z > 28.0); zs.append_array([14.85, 15.6, 16.6, NEAR_KERB, NEAR_KERB + 0.1, FAR_KERB - 0.1, FAR_KERB, 24.8, 26.6]); zs.sort()
    for z in zs:
        for x in xs:
            var e = 0.3; var normal = Vector3(height(x - e, z) - height(x + e, z), 2 * e, height(x, z - e) - height(x, z + e)).normalized()
            if abs(z - NEAR_KERB) < 0.5 or abs(z - FAR_KERB) < 0.5: normal = Vector3.UP
            var path = to_path(x, z); var wall = to_house(x, z); var mud = 0.18 + 0.5 * smoothstep(1.7, 0.4, path) + 0.3 * smoothstep(1.4, 0.1, wall); var leaf = 0.42; var water = 0.12
            if z > 5.0 and z < 14.6: water += 0.42 * smoothstep(2.6, 0.6, abs(x - 1.9)) * smoothstep(1.6, 0.3, abs(z - 7.4) * 0.4) + 0.3 * smoothstep(1.3, 0.3, path)
            leaf += 0.5 * smoothstep(8.0, 2.5, Vector2(x - 10.5, z - 10.0).length()) + 0.35 * smoothstep(1.3, 0.2, min(abs(abs(x) - (FRONT_X if z > 8.2 else FENCE_X)), abs(z + 15.78)))
            if z < -5.0: water += 0.32 * smoothstep(2.0, 0.5, Vector2(x - 4.4, z + 8.4).length()) + 0.2 * smoothstep(2.5, 0.5, path); leaf += 0.12
            if z > FRONT_Z: leaf += 0.25; mud += 0.15
            if abs(x) > FRONT_X + 1.0 or z < -17.0: leaf += 0.2; mud -= 0.1
            s.corner(Vector3(x, height(x, z), z), normal, Vector2(x, z), Color(clamp(mud, 0, 1), clamp(leaf, 0, 1), clamp(water, 0, 1)))
    # Two meshes on one grid, so they meet without a crack: the part inside the walls, and the rest
    var w = xs.size(); var far = Soup.new(); far.v = s.v; far.n = s.n; far.uv = s.uv; far.c = s.c
    for k in zs.size() - 1:
        for j in w - 1:
            var a = k * w + j; var inside = abs(xs[j] + xs[j + 1]) / 2 < 9.45 and zs[k] > -16.3 and zs[k + 1] < 14.9
            (s if inside else far).i.append_array(PackedInt32Array([a, a + 1, a + w, a + 1, a + w + 1, a + w]))
    s.tidy(); far.tidy()
    put("Ground", save("Ground", [[s, "Ground"]]), "", Transform3D.IDENTITY, false); put("FarGround", save("FarGround", [[far, "Ground"]]), "Scenery", Transform3D.IDENTITY, false)

# ---- Street ----
func slab(s, t: Transform3D, size: Vector3, edge = 0.014):       # a cast slab with worn edges; t is the middle of its top
    var h = size / 2; var a = []; var b = []; var d = []
    for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
        var chip = edge * (r(2.0, 5.5) if rng.randf() < 0.16 else r(0.7, 1.3)); var p = Vector3(q.x * h.x + r(-0.006, 0.006), 0, q.y * h.z + r(-0.006, 0.006))
        a.append(t * (p - Vector3(q.x * chip, 0, q.y * chip))); b.append(t * (p - Vector3(0, chip * 0.8, 0))); d.append(t * (p - Vector3(0, size.y, 0)))
    var up = t.basis.y; s.quad(a[0], a[1], a[2], a[3], up)
    for k in 4: var m = (k + 1) % 4; s.quad(b[k], b[m], a[m], a[k]); s.quad(d[k], d[m], b[m], b[k])
func tilt(yaw, at, amount): return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(1, 0, 0), deg_to_rad(r(-amount, amount))) * Basis(Vector3(0, 0, 1), deg_to_rad(r(-amount, amount))), at)
func street():
    var road = Soup.new(); var width = FAR_KERB - NEAR_KERB; var xs = lines(-95.0, 95.0, -12.0, 12.0, 3.0); var across = [0.0, 0.5, 1.6, 3.2, 4.8, width - 0.5, width]
    for z in across:
        for x in xs: var y = -0.15 + 0.07 * sin(PI * z / width) + 0.004 * bump(x * 2.0, z); road.corner(Vector3(x, y, NEAR_KERB + z), Vector3.UP, Vector2(x, z))
    for k in across.size() - 1:
        for j in xs.size() - 1: var a = k * xs.size() + j; road.i.append_array(PackedInt32Array([a, a + 1, a + xs.size(), a + 1, a + xs.size() + 1, a + xs.size()]))
    put("Road", save("Road", [[road, "Street"]]), "Scenery/Street", Transform3D.IDENTITY, false)
    var s = Soup.new()
    for strip in [PAVEMENT, FAR_PAVEMENT]:
        var x = -72.0
        while x < 72.0:
            var long = 1.5 if abs(x) < 24.0 else 3.0; var heave = 0.025 if rng.randf() < 0.2 else 0.0
            slab(s, tilt(0, Vector3(x + long / 2, 0.004 + heave + r(-0.006, 0.006), (strip.x + strip.y) / 2), 0.5 if heave == 0.0 else 1.6), Vector3(long - 0.016, 0.14, strip.y - strip.x)); x += long
    for z in [NEAR_KERB, FAR_KERB]:
        var x = -72.0
        while x < 72.0: var long = 2.4 if abs(x) < 24.0 else 4.8; slab(s, tilt(0, Vector3(x + long / 2, 0.012 + r(-0.008, 0.008), z), 0.35), Vector3(long - 0.012, 0.24, 0.16), 0.02); x += long
    var path = Soup.new()
    for p in [[6.532, 0.06], [8.664, -0.02], [11.046, 0.03], [13.38, 0.0415]]: slab(path, tilt(p[1], Vector3(PATH_X, 0.016, p[0]), 0.7), Vector3(1.04, 0.09, 1.2), 0.016)      # the stones to the front door
    slab(s, tilt(0, Vector3(PATH_X, 0.0, 14.72), 0.1), Vector3(1.3, 0.1, 0.5))
    slab(path, tilt(0.02, Vector3(0.13, 0.024, 5.42), 0.2), Vector3(1.5, 0.08, 0.72), 0.018)
    put("Path", save("Path", [[path, "Concrete"]]), "", Transform3D.IDENTITY, false)
    # The footing of the house: from corner to corner, with gaps for the two doors
    for f in [[-5.03, 5.0, -0.46, 5.0], [0.7, 5.0, 5.03, 5.0], [-5.03, -5.02, 5.03, -5.02], [-5.01, -5.03, -5.01, 5.03], [5.01, -5.03, 5.01, -4.18], [5.01, -3.03, 5.01, 5.03]]:
        var a = Vector3(f[0], 0, f[1]); var b = Vector3(f[2], 0, f[3]); slab(s, Transform3D(Basis(Vector3.UP, -Vector2(b.x - a.x, b.z - a.z).angle()), (a + b) / 2 + Vector3(0, 0.19, 0)), Vector3(a.distance_to(b), 0.3, 0.06), 0.012)
    # Boards on the corners of the house and under the eaves, and a drainpipe that came loose
    var board = Soup.new(); var pipe = Soup.new()
    for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
        board.block(Transform3D(Basis.IDENTITY, Vector3(q.x * 4.965, 2.56, q.y * 5.022)), Vector3(0.13, 4.66, 0.03)); board.block(Transform3D(Basis.IDENTITY, Vector3(q.x * 5.022, 2.56, q.y * 4.965)), Vector3(0.03, 4.66, 0.13))
    for z in [-5.022, 5.022]: board.block(Transform3D(Basis.IDENTITY, Vector3(0, 4.81, z)), Vector3(9.8, 0.17, 0.028))
    pipe.tube([Vector3(-4.74, 4.8, 5.2), Vector3(-4.74, 4.62, 5.12), Vector3(-4.74, 2.4, 5.09), Vector3(-4.7, 0.32, 5.12), Vector3(-4.66, 0.16, 5.24)], [0.04, 0.04, 0.04, 0.04, 0.04], 8)
    for y in [1.0, 3.6]: pipe.block(Transform3D(Basis.IDENTITY, Vector3(-4.73, y, 5.07)), Vector3(0.12, 0.03, 0.09))
    put("HouseBoards", save("HouseBoards", [[board, "OldWhitePaint"], [pipe, "Galvanised"]]), "Scenery/Street", Transform3D.IDENTITY, false)
    put("Concrete", save("Concrete", [[s, "Concrete"]]), "Scenery/Street", Transform3D.IDENTITY, false)

# ---- Fence ----
func fence():
    var wire = Soup.new(); var pipe = Soup.new()
    var gate = [PATH_X - 0.62, PATH_X + 0.62]
    # Runs of fence: from, to, and whether the mesh is new (the others are panels in House.tscn). The first and last post of a run are thick ones
    var runs = [[Vector2(-FENCE_X, -15.778), Vector2(-FENCE_X, 8.226), false], [Vector2(FENCE_X, -15.778), Vector2(FENCE_X, 8.226), false], [Vector2(-FENCE_X, -15.778), Vector2(FENCE_X, -15.778), false],
        [Vector2(5.05, 3.662), Vector2(FENCE_X, 3.662), false], [Vector2(-5.05, 3.962), Vector2(-FENCE_X, 3.962), false],
        [Vector2(-FENCE_X, 8.226), Vector2(-FRONT_X, 8.226), true], [Vector2(FENCE_X, 8.226), Vector2(FRONT_X, 8.226), true], [Vector2(-FRONT_X, 8.226), Vector2(-FRONT_X, FRONT_Z), true], [Vector2(FRONT_X, 8.226), Vector2(FRONT_X, FRONT_Z), true],
        [Vector2(-FRONT_X, FRONT_Z), Vector2(gate[0], FRONT_Z), true], [Vector2(FRONT_X, FRONT_Z), Vector2(gate[1], FRONT_Z), true]]
    var done = {}
    for run in runs:
        var long = run[0].distance_to(run[1]); var count = max(1, int(round(long / 2.4))); var rail = []
        for k in count + 1:
            var p = run[0].lerp(run[1], float(k) / count); var key = p.snapped(Vector2(0.1, 0.1)); var end = k == 0 or k == count; var at = Vector3(p.x, 0, p.y)
            rail.append(at + Vector3(0, 1.207 + (0.0 if end else r(-0.012, 0.008)), 0))
            if done.has(key): continue
            done[key] = true; var thick = 0.036 if end else 0.026; var lean = Vector3(r(-0.012, 0.012), 0, r(-0.012, 0.012)); var top = 1.3 if end else 1.235
            pipe.tube([at - Vector3(0, 0.1, 0), at + lean + Vector3(0, top, 0), at + lean + Vector3(0, top + thick * 0.7, 0), at + lean + Vector3(0, top + thick, 0)], [thick, thick, thick * 0.75, 0.002], 8)
        for k in count: pipe.tube([rail[k], rail[k + 1]], [0.02, 0.02], 6)
        if run[2]:
            var panels = max(1, int(ceil(long / 1.2)))
            for k in panels:
                var a = run[0].lerp(run[1], float(k) / panels); var b = run[0].lerp(run[1], float(k + 1) / panels); var u = long / 1.2
                wire.quad(Vector3(a.x, 1.203, a.y), Vector3(b.x, 1.203, b.y), Vector3(b.x, 0.01, b.y), Vector3(a.x, 0.01, a.y), null, [Vector2(u * k / panels, 0), Vector2(u * (k + 1) / panels, 0), Vector2(u * (k + 1) / panels, 1), Vector2(u * k / panels, 1)])
    # The gate, hung on the left post and sagging a little
    var g = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-0.9)), Vector3(gate[0] + 0.06, 0.07, FRONT_Z)); var w = 1.12; var h = 1.08
    for l in [[Vector3(0, 0, 0), Vector3(0, h, 0)], [Vector3(w, 0, 0), Vector3(w, h, 0)], [Vector3(0, h, 0), Vector3(w, h, 0)], [Vector3(0, 0, 0), Vector3(w, 0, 0)], [Vector3(0, 0.02, 0), Vector3(w, h - 0.02, 0)]]: pipe.tube([g * l[0], g * l[1]], [0.018, 0.018], 6)
    wire.quad(g * Vector3(0, h, 0), g * Vector3(w, h, 0), g * Vector3(w, 0, 0), g * Vector3(0, 0, 0), null, [Vector2(0, 0), Vector2(w / 1.2, 0), Vector2(w / 1.2, h / 1.2), Vector2(0, h / 1.2)])
    for y in [0.2, 0.95]: pipe.block(Transform3D(Basis.IDENTITY, Vector3(gate[0] + 0.03, y, FRONT_Z)), Vector3(0.09, 0.045, 0.05))
    pipe.block(Transform3D(Basis.IDENTITY, Vector3(gate[1] - 0.03, 0.78, FRONT_Z - 0.01)), Vector3(0.12, 0.035, 0.05))
    # A chain round the latch, with its padlock
    for k in 9: var a = TAU * k / 9.0; pipe.block(Transform3D(Basis(Vector3(0, 0, 1), a) * Basis(Vector3(1, 0, 0), k * 1.3), Vector3(gate[1] - 0.02 + cos(a) * 0.075, 0.66 + sin(a) * 0.055, FRONT_Z + 0.03 * sin(a * 2.0))), Vector3(0.012, 0.04, 0.02))
    pipe.block(Transform3D(Basis.IDENTITY, Vector3(gate[1] - 0.02, 0.57, FRONT_Z - 0.03)), Vector3(0.05, 0.055, 0.022))
    put("FencePipes", save("FencePipes", [[pipe, "Galvanised"]]), "Scenery/Fence"); put("FenceWire", save("FenceWire", [[wire, "ChainLinkFence"]]), "Scenery/Fence", Transform3D.IDENTITY, false)

# ---- Trees ----
var bark: Soup; var leafy: Soup; var shape: Dictionary; var low: Callable
# One branch: wanders, bends towards its liking and carries smaller ones. Returns nothing; everything lands in bark and leafy
func branch(from: Vector3, dir: Vector3, long: float, thick: float, level: int):
    var S = shape; var steps = max(3, int(long / [0.45, 0.5, 0.45, 0.4][level])); var points = [from]; var radii = [thick]; var p = from; var d = dir; var wander = Vector3.ZERO; var away = Vector3(dir.x, 0, dir.z).normalized()
    for k in steps:
        var t = float(k + 1) / steps; wander = wander * 0.6 + Vector3(r(-1, 1), r(-1, 1), r(-1, 1)) * S.wander[level]
        var aim = (away + Vector3(0, lerp(S.rise[level], S.tip[level], t), 0)).normalized(); d = (d + (aim - d) * S.obey[level] + wander).normalized(); p += d * long / steps; points.append(p); radii.append(max(lerp(thick, thick * S.taper[level], pow(t, 0.8)), 0.006))
    bark.tube(points, radii, [12, 8, 5, 3][level], [2.0, 1.0, 0.5, 0.25][level], [0.5, 0.5, 0.6, 0.8][level])
    if level < 3:
        var count = int(round(S.children[level] * long)); var side = 1.0 if rng.randf() < 0.5 else -1.0
        for k in count:
            var t = lerp(S.from[level], 0.98, (k + r(0.1, 0.9)) / count); var j = clamp(int(t * steps), 0, steps - 1); var q = points[j].lerp(points[j + 1], t * steps - j); var along = (points[j + 1] - points[j]).normalized(); side = -side
            var out = (along.cross(Vector3.UP).normalized() * side + Vector3.UP * r(-0.25, 0.75)).normalized(); var angle = deg_to_rad(r(35, 70))
            branch(q, (along * cos(angle) + out * sin(angle)).normalized(), long * r(0.28, 0.5) * (1.15 - 0.5 * t), min(radii[j] * r(0.45, 0.65), thick * 0.6), level + 1)
    if level >= 2 or (level == 1 and rng.randf() < 0.7): twig(points[-1], d, S.twig * r(0.8, 1.25))
    if level == 3 and rng.randf() < 0.55: twig(points[points.size() / 2], (d + Vector3(r(-1, 1), r(-0.3, 1), r(-1, 1))).normalized(), S.twig * r(0.6, 1.0))
    if level >= 1:      # moss hangs from the undersides, most of it from the big level limbs
        var amount = long * S.moss[level]
        for k in int(amount + rng.randf()):
            var j = rng.randi_range(1, steps - 1); moss(points[j] - Vector3(0, radii[j] * 0.6, 0), points[j + 1] - points[j - 1], r(0.5, 1.0) * S.beard[level])
func twig(p, d, size):
    var kind = 0 if rng.randf() < shape.leaves * 0.5 else (1 if rng.randf() < shape.leaves else 2 + rng.randi() % 2); var box = [Rect2(0, 0.125, 0.375, 0.375), Rect2(0.375, 0.125, 0.375, 0.375), Rect2(0.75, 0.25, 0.25, 0.25), Rect2(0.753, 0.003, 0.244, 0.244)][kind]; var tone = r(0.7, 1.1)
    if kind > 1: size *= 0.9
    var side = d.cross(Vector3(r(-1, 1), r(-1, 1), r(-1, 1))).normalized()
    for k in 2:
        if k: side = side.cross(d).normalized()
        var a = p - side * size / 2 - d * size * 0.04; var normal = (side.cross(d) + Vector3.UP * 0.6).normalized(); var still = Color(tone, tone, tone, 0.25); var loose = Color(tone, tone, tone, 0.8)
        leafy.quad(a + d * size, a + d * size + side * size, a + side * size, a, normal, [box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)], [loose, loose, still, still])
func moss(p, along, long):
    var floor_here = low.call(p)
    if p.y - long < floor_here: long = p.y - floor_here
    if long < 0.3: return
    var kind = rng.randi() % 4; var u0 = kind * 0.25 + 0.004; var u1 = u0 + 0.242; var wide = clamp(long * r(0.32, 0.5), 0.25, 0.75); var tone = r(0.6, 1.1)
    if rng.randf() < 0.5: var x = u0; u0 = u1; u1 = x
    var flat = Vector3(along.x, 0, along.z).normalized(); flat = Vector3.RIGHT if flat.length() < 0.5 else flat; var bend = Vector3(r(-0.08, 0.08), 0, r(-0.08, 0.08)) * long
    for k in 2:
        var side = (flat if k == 0 else flat.cross(Vector3.UP)) * wide * (1.0 if k == 0 else 0.7); var normal = (side.cross(Vector3.UP).normalized() + Vector3.UP * 0.35).normalized()
        for m in 2:
            var t0 = m / 2.0; var t1 = (m + 1) / 2.0; var a = p - Vector3(0, long * t0, 0) + bend * t0 * t0; var b = p - Vector3(0, long * t1, 0) + bend * t1 * t1; var c0 = Color(tone, tone, tone, t0); var c1 = Color(tone, tone, tone, t1)
            leafy.quad(a - side / 2, a + side / 2, b + side / 2, b - side / 2, normal, [Vector2(u0, 0.505 + t0 * 0.49), Vector2(u1, 0.505 + t0 * 0.49), Vector2(u1, 0.505 + t1 * 0.49), Vector2(u0, 0.505 + t1 * 0.49)], [c0, c0, c1, c1])
func tree(n, seed_number, S, limbs, tall, thick, clear = func(_p): return 0.9):
    rng.seed = seed_number; bark = Soup.new(); leafy = Soup.new(); shape = S; low = clear; var points = []; var radii = []; var lean = Vector3(r(-0.12, 0.12), 0, r(-0.12, 0.12)); var steps = 9
    for k in steps + 1: var t = float(k) / steps; points.append(Vector3(0, -0.25 + (tall + 0.25) * t, 0) + lean * tall * t * t + Vector3(sin(t * 5.0), 0, cos(t * 4.0)) * 0.05 * tall / 3.0 * t); radii.append(thick * lerp(1.0, 0.82, t))
    bark.tube(points, radii, 16, 3.0, 0.5, S.root)
    for l in limbs: branch(points[-1] - Vector3(0, r(0.0, 0.35) * thick * 2.0, 0), Vector3(sin(l[0]) * cos(l[1]), sin(l[1]), cos(l[0]) * cos(l[1])), l[2], thick * l[3], 1)
    return save(n, [[bark, "Bark"], [leafy, "OakLeaves"]], true)
func trees():
    # A live oak: short trunk, long level limbs that dip and rise again, moss on all of them, few leaves left
    var oak = {wander = [0, 0.12, 0.15, 0.2], rise = [0, 0.35, 0.4, 0.5], tip = [0, 0.05, 0.25, 0.4], obey = [0, 0.16, 0.12, 0.1], taper = [0, 0.22, 0.25, 0.4], children = [0, 0.95, 1.5, 0], from = [0, 0.22, 0.2, 0], twig = 0.95, leaves = 0.36, moss = [0, 0.95, 0.75, 0.25], beard = [0, 2.3, 1.7, 1.0], root = 0.75}
    var near_oak = Vector3(11.1, 0, 10.4)
    # azimuth from +z towards +x, rise, length, thickness. The first two reach over the yard; the moon throws them on the house
    var limbs = [[-1.75, 0.62, 9.0, 0.52], [-2.45, 0.75, 8.0, 0.46], [-0.7, 0.7, 7.5, 0.45], [0.6, 0.6, 8.0, 0.5], [1.7, 0.7, 7.5, 0.45], [2.9, 0.65, 8.0, 0.45], [-1.2, 1.25, 6.0, 0.42]]
    var a = tree("OakNear", 41, oak, limbs, 2.7, 0.62, func(p): return 2.9 if p.x + near_oak.x < FRONT_X + 0.5 else 0.8)
    var b = tree("Oak", 77, oak, [[0.3, 0.6, 8.0, 0.5], [1.4, 0.75, 7.5, 0.46], [2.5, 0.6, 8.5, 0.5], [3.7, 0.7, 7.0, 0.42], [4.9, 0.6, 8.0, 0.48], [5.6, 1.2, 6.5, 0.45]], 2.4, 0.66)
    # The same with fewer twigs, for the ones deep in the fog
    var plain_oak = oak.duplicate(); plain_oak.children = [0, 0.85, 0.7, 0]; plain_oak.twig = 1.25; plain_oak.moss = [0, 0.7, 0.4, 0.1]
    var c = tree("OakFar", 58, plain_oak, [[0.1, 0.6, 8.0, 0.5], [1.3, 0.75, 7.5, 0.46], [2.6, 0.6, 8.5, 0.5], [3.9, 0.7, 7.5, 0.42], [5.1, 0.7, 8.0, 0.48]], 2.5, 0.66)
    # A dead one: taller, no leaves, crooked fingers
    var dead_shape = {wander = [0, 0.2, 0.26, 0.3], rise = [0, 1.3, 0.8, 0.6], tip = [0, 0.7, 0.7, 0.7], obey = [0, 0.1, 0.08, 0.1], taper = [0, 0.18, 0.25, 0.4], children = [0, 1.05, 1.5, 0], from = [0, 0.2, 0.2, 0], twig = 0.9, leaves = 0.0, moss = [0, 0.25, 0.15, 0.0], beard = [0, 1.4, 1.0, 0.6], root = 0.6}
    var dead = tree("DeadTree", 12, dead_shape, [[0.2, 0.95, 5.0, 0.55], [1.5, 0.8, 5.0, 0.5], [2.9, 1.0, 5.5, 0.55], [4.2, 0.75, 4.6, 0.45], [5.3, 1.1, 5.5, 0.6]], 3.6, 0.36)
    plant_tree("OakNear", a, Transform3D(Basis.IDENTITY, near_oak), true)
    for t in [["OakMoon", b, 14.5, 30.0, 0.4, 1.15, true], ["OakBack", b, -13.5, -17.5, 2.0, 1.1, false], ["OakSide", b, 18.5, -8.5, 4.0, 1.05, false], ["OakFar", c, -26.0, 31.0, 5.2, 1.2, false], ["OakFar2", c, 34.0, 27.0, 1.0, 1.3, false], ["OakFar3", c, 6.0, -31.0, 3.0, 1.25, false], ["OakFar4", c, -30.0, -6.0, 0.9, 1.2, false], ["OakFar5", c, 30.0, 8.0, 2.4, 1.25, false],
        ["DeadBack", dead, 3.4, -20.0, 0.5, 1.1, false], ["DeadBack2", dead, -4.8, -23.5, 2.4, 1.3, false], ["DeadSide", dead, -11.2, 12.6, 1.2, 0.95, false], ["DeadSide2", dead, 11.8, -13.5, 3.3, 1.05, false], ["DeadStreet", dead, 6.2, 27.8, 4.4, 1.0, false], ["DeadFar", dead, -19.0, 28.5, 0.1, 1.2, false], ["DeadFar2", dead, 22.0, 30.5, 2.2, 1.25, false], ["DeadFar3", dead, 21.0, -21.0, 1.0, 1.3, false]]:
        plant_tree(t[0], t[1], turn(t[4], Vector3(t[2], height(t[2], t[3]), t[3]), t[5]), t[6])
# Leaves that move must not cast shadows: every lamp in the house they come near would draw its shadows again in every
# frame, which costs 2000 draw calls. So a second, still and invisible copy of the tree casts the shadow
func plant_tree(n, mesh, t, shadow):
    put(n, mesh, "Scenery/Trees", t, false, 52.0)
    if shadow: var twin = put(n + "Shadow", mesh, "Scenery/Trees", t); twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; twin.set_surface_override_material(1, load(MAT + "OakShadow.tres"))

# ---- Weeds ----
func card(s, at, side, long, box, lean = Vector3.ZERO, wide_top = 1.0, tone = 1.0):       # one picture standing on the ground
    var up = Vector3(0, long, 0) + lean; var root = Color(0.7 * tone, 0.7 * tone, 0.7 * tone, 0.0); var tip = Color(tone, tone, tone, 1.0)
    s.quad(at - side / 2 * wide_top + up, at + side / 2 * wide_top + up, at + side / 2, at - side / 2, (Vector3.UP + side.cross(Vector3.UP).normalized() * 0.15).normalized(), [box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)], [tip, tip, root, root])
func clear_of_things(x, z, wide):
    if to_house(x, z) < 0.12 or (z > 14.95 and z < 16.55) or z > NEAR_KERB - 0.1 and z < FAR_KERB + 0.1: return false
    for q in [[3.72, 7.38, 0.35], [2.98, 7.62, 0.3], [4.42, -8.4, 0.5], [5.9, -3.6, 1.0], [0.13, 5.4, 1.0], [-2.18, -5.48, 0.5], [3.43, -5.9, 0.3], [2.0, -5.5, 0.3]]:
        if Vector2(x - q[0], z - q[1]).length() < q[2] + wide: return false
    for p in [6.53, 8.66, 11.05, 13.38, 14.7]:
        if abs(x - PATH_X) < 0.55 + wide * 0.5 and abs(z - p) < 0.62 + wide * 0.5: return false
    return true
func weeds():
    rng.seed = 99
    var wide = Soup.new(); var small = Soup.new(); var tall = Soup.new(); var clumps = [Rect2(0, 0, 0.5, 0.25), Rect2(0, 0.25, 0.5, 0.25)]; var tufts = [Rect2(0.5, 0, 0.25, 0.25), Rect2(0.75, 0, 0.25, 0.25), Rect2(0.5, 0.25, 0.25, 0.25)]
    for k in 3: var a = PI * k / 3.0 + 0.2; card(wide, Vector3(r(-0.05, 0.05), -0.03, r(-0.05, 0.05)), Vector3(cos(a), 0, sin(a)) * 0.62, 0.33, clumps[k % 2], Vector3(sin(a), 0, -cos(a)) * r(-0.08, 0.08))
    for k in 3: var a = PI * k / 3.0; card(small, Vector3(0, -0.02, 0), Vector3(cos(a), 0, sin(a)) * 0.24, 0.24, tufts[k], Vector3(sin(a), 0, -cos(a)) * r(-0.05, 0.05))
    # A tall weed: dead stalks with seed heads, and curled leaves lower down
    for k in 7:
        var a = r(0, TAU); var at = Vector3(cos(a), 0, sin(a)) * r(0.02, 0.16); var b = r(0, TAU); var h = r(0.65, 1.15); var box = [Rect2(0.75, 0.25, 0.125, 0.375), Rect2(0.875, 0.25, 0.125, 0.375), Rect2(0.75, 0.625, 0.125, 0.375), Rect2(0.875, 0.625, 0.125, 0.375)][k % 4]
        card(tall, at, Vector3(cos(b), 0, sin(b)) * h * 0.34, h, box, Vector3(cos(a), 0, sin(a)) * h * r(0.05, 0.3))
    for k in 11:
        var a = r(0, TAU); var h = r(0.06, 0.5); var d = Vector3(cos(a), r(-0.2, 0.7), sin(a)).normalized(); var size = r(0.1, 0.19); var side = d.cross(Vector3.UP).normalized() * size * 0.8; var at = Vector3(cos(a) * 0.05, h, sin(a) * 0.05); var kind = rng.randi() % 6; var u = Vector2((kind % 3) * 0.25, 0.5 + (kind / 3) * 0.25); var c0 = Color(0.8, 0.8, 0.8, h); var up = (Vector3.UP + d * 0.3).normalized()
        tall.quad(at + d * size - side / 2, at + d * size + side / 2, at + side / 2, at - side / 2, up, [u, u + Vector2(0.25, 0), u + Vector2(0.25, 0.25), u + Vector2(0, 0.25)], [c0, c0, c0, c0])
    for k in 2: var a = PI * k / 2.0; card(tall, Vector3(0, -0.03, 0), Vector3(cos(a), 0, sin(a)) * 0.5, 0.3, clumps[1])
    var meshes = {"Wide": save("WeedWide", [[wide, "Weeds"]]), "Small": save("WeedSmall", [[small, "Weeds"]]), "Tall": save("WeedTall", [[tall, "Weeds"]])}
    # How far each kind reaches from its middle. What stands against the house is moved out until it ends inside the wall (10 cm thick), not in the room behind it
    var reach = {}
    for kind in meshes:
        reach[kind] = 0.0
        for p in meshes[kind].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: reach[kind] = max(reach[kind], Vector2(p.x, p.z).length())
    var spots = {}
    var plant = func(kind, x, z, size, bigness = 0.1):
        if not clear_of_things(x, z, bigness): return
        var short = reach[kind] * size - 0.04 - to_house(x, z)
        if short > 0.0:
            if abs(x) > abs(z): x += short * sign(x)
            else: z += short * sign(z)
        var zone = "Street" if z > 14.9 else ("Front" if z > 4.5 else "Back")
        var key = kind + zone; if not spots.has(key): spots[key] = []
        var tone = r(0.65, 1.15); spots[key].append([Transform3D(Basis(Vector3.UP, r(0, TAU)).scaled(Vector3(size, size * r(0.75, 1.2), size)), Vector3(x, height(x, z), z)), Color(tone * r(0.92, 1.05), tone, tone * r(0.85, 1.0))])
    # Along the fences and the walls it was never cut
    var edges = [[-FENCE_X, -15.7, -FENCE_X, 8.2], [FENCE_X, -15.7, FENCE_X, 8.2], [-FENCE_X, -15.7, FENCE_X, -15.7], [-FRONT_X, 8.3, -FRONT_X, 14.7], [FRONT_X, 8.3, FRONT_X, 14.7], [-FRONT_X, 14.75, -0.6, 14.75], [1.2, 14.75, FRONT_X, 14.75], [-FENCE_X, 8.2, -FRONT_X, 8.2], [FENCE_X, 8.2, FRONT_X, 8.2]]
    for e in edges:
        var a = Vector2(e[0], e[1]); var b = Vector2(e[2], e[3]); var long = a.distance_to(b)
        for k in int(long * 3.2): var p = a.lerp(b, rng.randf()) + Vector2(rng.randfn(0, 0.13), rng.randfn(0, 0.13)); plant.call("Wide" if rng.randf() < 0.6 else "Small", p.x, p.y, r(0.8, 1.5), 0.0)
        for k in int(long * 0.75): var p = a.lerp(b, rng.randf()) + Vector2(rng.randfn(0, 0.16), rng.randfn(0, 0.16)); if to_path(p.x, p.y) > 1.1: plant.call("Tall", p.x, p.y, r(0.7, 1.2))
    for w in [[-4.95, 5.12, -0.9, 5.12], [1.1, 5.12, 4.95, 5.12], [-5.12, -4.9, -5.12, 4.9], [5.12, -2.7, 5.12, 4.9], [-4.9, -5.14, 4.9, -5.14]]:
        var a = Vector2(w[0], w[1]); var b = Vector2(w[2], w[3]); var long = a.distance_to(b)
        for k in int(long * 3.0): var p = a.lerp(b, rng.randf()); plant.call("Small" if rng.randf() < 0.55 else "Wide", p.x + rng.randfn(0, 0.05), p.y + rng.randfn(0, 0.05), r(0.7, 1.3), 0.0)
        for k in int(long * 0.4): var p = a.lerp(b, rng.randf()); if to_path(p.x, p.y) > 1.3 and (p.y < 5.0 or p.x < -1.5): plant.call("Tall", p.x, p.y, r(0.55, 0.9))
    # Thin patches on the lawn, never on the trodden line
    for k in 4200:
        var x = r(-FRONT_X, FRONT_X); var z = r(-15.6, 14.6)
        if (z < 8.2 and abs(x) > FENCE_X) or to_house(x, z) < 0.2: continue
        var thick = bump(x * 1.7, z * 1.7) * 0.5 + 0.3 - 0.8 * smoothstep(1.5, 0.5, to_path(x, z))
        if rng.randf() < thick: plant.call("Small" if rng.randf() < 0.75 else "Wide", x, z, r(0.55, 1.15))
    # The empty lots and the verge along the kerb
    for k in 900:
        var x = r(-34, 34); var z = r(-34, 14.4)
        if (abs(x) < FRONT_X + 0.2 and z > -16.2) or (x < -11.0 and x > -18.0 and z > -8.5 and z < 9.5): continue
        plant.call("Tall" if rng.randf() < 0.4 else "Wide", x, z, r(0.9, 1.6))
    for k in 260: var x = rng.randfn(0, 13); plant.call("Small" if rng.randf() < 0.6 else "Wide", x, r(16.62, 17.35), r(0.6, 1.2), 0.0)
    for k in 200: var x = rng.randfn(0, 15); plant.call("Tall" if rng.randf() < 0.25 else "Wide", x, r(26.6, 28.2) if rng.randf() < 0.7 else r(24.1, 24.9), r(0.8, 1.4), 0.0)
    for k in 70: var x = roundf(r(-14, 14) / 1.5) * 1.5; spots["SmallStreet"].append([Transform3D(Basis(Vector3.UP, r(0, TAU)).scaled(Vector3.ONE * r(0.3, 0.75)), Vector3(x, -0.02, r(15.02, 16.48))), Color(0.8, 0.8, 0.7)])       # out of the joints of the pavement
    var total = 0
    for key in spots:
        var m = MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; var kind = "Wide" if key.begins_with("Wide") else ("Small" if key.begins_with("Small") else "Tall"); m.mesh = meshes[kind]; m.instance_count = spots[key].size(); total += m.instance_count
        var numbers = PackedFloat32Array()      # all at once: without a graphics card, Godot forgets what is set one by one
        for one in spots[key]: var b = one[0].basis; var o = one[0].origin; var c = one[1]; numbers.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, c.r, c.g, c.b, 1.0]))
        m.buffer = numbers
        var path = OUT + "Weeds" + key + ".res"; ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
        var i = MultiMeshInstance3D.new(); i.name = key; i.multimesh = load(path); i.cast_shadow = no_shadow; own(i, "Scenery/Weeds")
    print("weeds: ", total, " in ", spots.size())

# ---- Houses ----
func shotgun(n, wide, long, upstairs):      # the narrow houses of the city: porch in front, one room behind the other. The front faces +z
    var wall = Soup.new(); var trim = Soup.new(); var roof = Soup.new(); var dark = Soup.new(); var h = wide / 2; var foot = 0.62; var top = 4.0; var peak = 5.6; var porch = 1.8
    var at = func(x, y, z, rx = 0.0, ry = 0.0, rz = 0.0): return Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), Vector3(x, y, z))
    var box = func(s, x0, y0, z0, x1, y1, z1): s.block(at.call((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3(x1 - x0, y1 - y0, z1 - z0))
    box.call(wall, -h, foot, -long, h, top, -porch); box.call(trim, -h - 0.02, foot - 0.12, -long, h + 0.02, foot + 0.02, 0.0); box.call(dark, -h + 0.4, 0.0, -long + 0.4, h - 0.4, foot - 0.1, -0.5)
    var z = -0.25
    while z > -long: for x in [-h + 0.2, 0.0, h - 0.2]: box.call(wall, x - 0.2, -0.1, z - 0.2, x + 0.2, foot - 0.1, z + 0.2); z -= 2.6
    var gable = func(front, back, low, ridge, reach):       # two slopes with a triangle of boards at each end
        for q in [-1.0, 1.0]:
            var a = Vector3(q * (h + 0.32), low - 0.1, front + reach); var b = Vector3(0, ridge, front + reach); var c = Vector3(0, ridge, back - 0.25); var d = Vector3(q * (h + 0.32), low - 0.1, back - 0.25); var down = Vector3(0, -0.09, 0)
            if q > 0: roof.quad(b, c, d, a); trim.quad(b, a, a + down, b + down); trim.quad(a, d, d + down, a + down)
            else: roof.quad(c, b, a, d); trim.quad(a, b, b + down, a + down); trim.quad(d, a, a + down, d + down)
        wall.tri(Vector3(-h, low, front), Vector3(0, ridge - 0.05, front), Vector3(h, low, front)); wall.tri(Vector3(h, low, back), Vector3(0, ridge - 0.05, back), Vector3(-h, low, back)); trim.quad(Vector3(-h - 0.3, low - 0.02, back), Vector3(h + 0.3, low - 0.02, back), Vector3(h + 0.3, low - 0.02, front), Vector3(-h - 0.3, low - 0.02, front), Vector3.DOWN)
        box.call(dark, -0.3, low + 0.5, front, 0.3, low + 1.0, front + 0.02)
    gable.call(0.0, -long, top, peak, 0.3); box.call(trim, -h, top - 0.24, -0.16, h, top, -0.02)
    if upstairs: box.call(wall, -h, top - 0.1, -long, h, 7.1, -long * 0.55); gable.call(-long * 0.55, -long, 7.1, 8.5, 0.3)
    box.call(wall, 0.5, peak - 1.0, -long * 0.42 - 0.6, 1.1, peak + 0.9, -long * 0.42)
    for x in [-h + 0.12, -h * 0.36, h * 0.36, h - 0.12]: box.call(trim, x - 0.07, foot, -0.2, x + 0.07, top - 0.1, -0.06); box.call(trim, x - 0.1, foot, -0.23, x + 0.1, foot + 0.18, -0.03)
    # The railing, with balusters missing
    for side in [[-h + 0.12, -h * 0.36], [h * 0.36, h - 0.12]]:
        box.call(trim, side[0], foot + 0.82, -0.16, side[1], foot + 0.88, -0.1); box.call(trim, side[0], foot + 0.12, -0.15, side[1], foot + 0.16, -0.11); var x = side[0] + 0.14
        while x < side[1]:
            if rng.randf() < 0.82: trim.block(at.call(x, foot + 0.48, -0.13, 0, 0, r(-0.03, 0.03)), Vector3(0.028, 0.7, 0.028))
            x += 0.13
    for k in 3: box.call(trim, -0.65, 0.0, 0.0 + k * 0.28, 0.65, foot - 0.02 - k * 0.2, 0.28 + k * 0.28)
    var opening = func(face: Transform3D, w, tall, kind):       # face looks out along +z, its origin is the bottom middle of the opening
        var part = func(s, x, y, zz, sx, sy, sz, rz = 0.0): s.block(face * Transform3D(Basis(Vector3(0, 0, 1), rz), Vector3(x, y, zz)), Vector3(sx, sy, sz))
        part.call(dark, 0, tall / 2, 0.0, w, tall, 0.02); part.call(trim, -w / 2 - 0.05, tall / 2, 0.02, 0.11, tall + 0.1, 0.05); part.call(trim, w / 2 + 0.05, tall / 2, 0.02, 0.11, tall + 0.1, 0.05); part.call(trim, 0, tall + 0.06, 0.03, w + 0.28, 0.13, 0.07); part.call(trim, 0, -0.04, 0.04, w + 0.24, 0.06, 0.1)
        if kind == "window": part.call(trim, 0, tall / 2, 0.015, w, 0.05, 0.025); part.call(trim, 0, tall / 2, 0.012, 0.03, tall, 0.02)
        if kind == "boards":
            for k in 4: part.call(trim, r(-0.03, 0.03), tall * (0.14 + 0.24 * k) + r(-0.04, 0.04), 0.05, w + r(0.1, 0.3), 0.17, 0.025, r(-0.12, 0.12))
        if kind == "shutters":
            for q in [-1, 1]: part.call(trim, q * w * 0.252, tall / 2, 0.035, w * 0.49, tall, 0.035); for k in int(tall / 0.12): part.call(trim, q * w * 0.252, 0.12 + k * 0.12, 0.058, w * 0.38, 0.05, 0.02)
        if kind == "door": part.call(trim, 0, 1.02, 0.02, w - 0.06, 2.04, 0.04); part.call(dark, 0, 1.5, 0.045, w * 0.55, 0.7, 0.01); part.call(trim, 0, 2.1, 0.02, w, 0.07, 0.05)
    opening.call(at.call(-h * 0.62, foot + 0.05, -porch), 0.95, 2.45, "shutters"); opening.call(at.call(0.05, foot + 0.02, -porch), 0.95, 2.5, "door"); opening.call(at.call(h * 0.62, foot + 0.05, -porch), 0.95, 2.45, "boards" if upstairs else "shutters")
    var kinds = ["window", "boards", "shutters", "window", "boards"]; var k = 0; z = -porch - 1.6
    while z > -long + 1.0: opening.call(at.call(h, foot + 0.75, z, 0, PI / 2), 0.95, 1.7, kinds[k % 5]); opening.call(at.call(-h, foot + 0.75, z, 0, -PI / 2), 0.95, 1.7, kinds[(k + 2) % 5]); k += 1; z -= 3.1
    if upstairs: for x in [-1.2, 1.2]: opening.call(at.call(x, 5.75, -long * 0.55), 0.8, 1.05, "window")
    return save(n, [[wall, "SidingNeighbour"], [trim, "OldWhitePaint"], [roof, "Roof"], [dark, "Darkness"]])
func houses():
    rng.seed = 7
    var one = shotgun("Shotgun", 5.6, 16.0, false); var two = shotgun("Camelback", 6.0, 15.0, true)
    for h in [["Left", one, -14.9, 8.6, 0.0], ["Across", one, -3.0, 29.2, PI], ["AcrossTall", two, 23.5, 30.0, PI], ["AcrossLeft", two, -13.2, 29.6, PI], ["Right", two, 25.0, 7.0, 0.0], ["Behind", one, -10.0, -27.0, 0.0], ["AcrossFar", one, 36.0, 29.4, PI], ["AcrossFarLeft", one, -33.0, 29.5, PI]]:
        put(h[0], h[1], "Scenery/Houses", turn(h[4], Vector3(h[2], height(h[2], h[3]) - 0.05, h[3])), h[0] == "Left", 52.0)

# ---- Wires and poles ----
func wires():
    rng.seed = 5
    var pole = Soup.new(); var line = Soup.new(); var arm = 1.1
    for x in POLES:
        var lean = r(-0.18, 0.18); pole.tube([Vector3(x, -0.3, POLE_Z), Vector3(x + lean * 0.4, 5.0, POLE_Z), Vector3(x + lean, 10.2, POLE_Z)], [0.17, 0.145, 0.115], 9, 1.0, 0.4)
        pole.block(Transform3D(Basis(Vector3(1, 0, 0), r(-0.04, 0.04)), Vector3(x + lean + 0.12, 9.6, POLE_Z)), Vector3(0.1, 0.13, arm * 2 + 0.2))
        for z in [-arm, -arm * 0.35, arm]: pole.tube([Vector3(x + lean + 0.12, 9.66, POLE_Z + z), Vector3(x + lean + 0.12, 9.82, POLE_Z + z)], [0.045, 0.03], 6)
    pole.tube([Vector3(POLES[0] - 0.36, 7.7, POLE_Z), Vector3(POLES[0] - 0.36, 7.75, POLE_Z), Vector3(POLES[0] - 0.36, 8.7, POLE_Z), Vector3(POLES[0] - 0.36, 8.76, POLE_Z)], [0.01, 0.23, 0.23, 0.01], 12)     # the transformer
    var hang = func(a, b, sag, thick):
        var p = []; var t = []
        for k in 13: var u = k / 12.0; p.append(a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)); t.append(thick)
        line.tube(p, t, 3)
    for pair in [[POLES[2], POLES[0]], [POLES[0], POLES[1]], [POLES[1], 62.0]]:
        for z in [-arm, -arm * 0.35, arm]: hang.call(Vector3(pair[0] + 0.12, 9.83, POLE_Z + z), Vector3(pair[1] + 0.12, 9.83, POLE_Z + z), 0.9 + r(-0.15, 0.15), 0.011)
        hang.call(Vector3(pair[0], 7.0, POLE_Z - 0.15), Vector3(pair[1], 7.0, POLE_Z - 0.15), 0.7, 0.022); hang.call(Vector3(pair[0], 6.6, POLE_Z - 0.15), Vector3(pair[1], 6.6, POLE_Z - 0.15), 1.0, 0.016)
    hang.call(Vector3(POLES[0], 7.6, POLE_Z - 0.2), Vector3(-4.86, 4.72, 5.08), 0.75, 0.012); hang.call(Vector3(POLES[0], 7.4, POLE_Z - 0.2), Vector3(-13.0, 4.0, 8.5), 0.7, 0.012)
    put("Poles", save("Poles", [[pole, "Bark"]]), "Scenery/Street", Transform3D.IDENTITY, false); put("Wires", save("Wires", [[line, "Cable"]]), "Scenery/Street", Transform3D.IDENTITY, false)

# ---- The street lamp: an arm on the pole, a sodium bulb, and its cone in the fog ----
func street_lamp():
    var lamp = Lamp.new(); lamp.name = "StreetLamp"; lamp.flicker = Lamp.Flicker.STEADY; lamp.seen_from_afar = true; var iron = load(MAT + "Galvanised.tres"); var s = Soup.new(); var head = Vector3(0, 7.15, -2.3)
    var mine = func(node): lamp.add_child(node, true); node.owner = lamp; return node
    s.tube([Vector3(0, 6.35, -0.1), Vector3(0, 6.7, -0.5), Vector3(0, 6.98, -1.1), Vector3(0, 7.12, -1.75), Vector3(0, 7.17, -2.1)], [0.03, 0.03, 0.028, 0.028, 0.028], 7)
    s.tube([head + Vector3(0, 0.02, 0.32), head + Vector3(0, 0.03, 0.25), head + Vector3(0, 0.04, 0.05), head + Vector3(0, 0.035, -0.18), head + Vector3(0, 0.02, -0.34)], [0.02, 0.06, 0.12, 0.13, 0.03], 10)
    var im = ArrayMesh.new(); im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.arrays()); im.surface_set_material(0, iron); ResourceSaver.save(im, "res://Objects/Lamps/StreetLampArm.res", ResourceSaver.FLAG_COMPRESS)
    var i = MeshInstance3D.new(); i.name = "Arm"; i.mesh = load("res://Objects/Lamps/StreetLampArm.res"); i.cast_shadow = no_shadow; mine.call(i)
    var m = StandardMaterial3D.new(); m.albedo_color = Color(0.7, 0.5, 0.3); m.emission_enabled = true; m.emission = Color(1.0, 0.6, 0.2); m.emission_energy_multiplier = 8.0
    var b = SphereMesh.new(); b.radius = 0.1; b.height = 0.2; b.radial_segments = 14; b.rings = 7; b.material = m; var bulb = MeshInstance3D.new(); bulb.name = "Glass"; bulb.mesh = b; bulb.position = head + Vector3(0, -0.06, -0.08); bulb.scale = Vector3(1, 0.7, 1.5); bulb.cast_shadow = no_shadow; mine.call(bulb)
    var l = SpotLight3D.new(); l.name = "Light"; l.position = head + Vector3(0, -0.1, -0.08); l.rotation_degrees = Vector3(-90, 0, 0); l.light_color = Color(1.0, 0.7, 0.24); l.light_energy = 8.0; l.spot_range = 13.0; l.spot_angle = 58.0; l.spot_attenuation = 0.8; l.spot_angle_attenuation = 0.45; l.light_volumetric_fog_energy = 2.6
    l.shadow_enabled = true; l.shadow_bias = 0.06; l.shadow_blur = 1.5; l.distance_fade_enabled = true; l.distance_fade_begin = 38.0; l.distance_fade_shadow = 28.0; l.distance_fade_length = 6.0; mine.call(l)
    lamp.light = l; var glowing: Array[MeshInstance3D] = [bulb]; lamp.glowing_parts = glowing
    var p = PackedScene.new(); p.pack(lamp); print("StreetLamp ", ResourceSaver.save(p, "res://Objects/Lamps/StreetLamp.tscn")); lamp.free()

# ---- Mist lying on the ground outside; never inside the house ----
func mist():
    for f in [["StreetMist", Vector3(0, 0.6, 20.0), Vector3(48, 2.6, 18.5)], ["YardMist", Vector3(0, 0.3, 8.0), Vector3(17.8, 1.4, 5.4)], ["BackMist", Vector3(0, 0.6, -15.0), Vector3(40, 2.4, 18.6)]]:
        var v = FogVolume.new(); v.name = f[0]; v.position = f[1]; v.size = f[2]; v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX; v.material = load(MAT + "Mist.tres"); own(v, "Scenery/Mist")

# ---- Richard's car: the old sedan from the last picture of the story, parked at the kerb beside the gate ----
# Its front is at +x here; it's turned round when it's put on the street. Heights are above the road.
const CAR_AT = Vector3(4.15, -0.114, 18.62)
const ROAD_SLOPE = 1.64       # degrees, up to the middle of the road
const WHEELS = [1.4, -1.34]
const WHEEL = 0.31
func along(x, table):       # reads a height or width from a table of [x, value]
    for k in table.size() - 1:
        if x <= table[k + 1][0]: return lerpf(table[k][1], table[k + 1][1], clampf((x - table[k][0]) / (table[k + 1][0] - table[k][0]), 0.0, 1.0))
    return table[-1][1]
func strip(s, one: Array, two: Array, out: Vector3):       # a band between two lines, smooth along its length, seen from the side that out points to
    var flat = []
    for k in one.size() - 1:
        var n = (one[k + 1] - one[k]).cross(two[k] - one[k]) + (two[k + 1] - two[k]).cross(two[k + 1] - one[k + 1]); n = n.normalized(); flat.append(n if n.dot(out) >= 0.0 else -n)
    var first = s.v.size()
    for k in one.size():
        var n = (flat[max(k - 1, 0)] + flat[min(k, flat.size() - 1)]).normalized(); s.corner(one[k], n, Vector2(one[k].x, one[k].y)); s.corner(two[k], n, Vector2(two[k].x, two[k].y + 0.3))
    for k in one.size() - 1:
        var q = first + k * 2; var turned = (one[k + 1] - one[k]).cross(two[k] - one[k]).dot(out) > 0.0
        s.i.append_array(PackedInt32Array([q, q + 1, q + 2, q + 1, q + 3, q + 2] if turned else [q, q + 2, q + 1, q + 1, q + 2, q + 3]))
func on_face(f, a, b, lift, out): return f[0].lerp(f[1], a).lerp(f[3].lerp(f[2], a), b) + out * lift       # a place on a slanted side of the cabin
func disc(s, at, size, side, bulge):
    for k in 24:
        var a = TAU * k / 24.0; var b = TAU * (k + 1) / 24.0; var p = at + Vector3(cos(a), sin(a), 0) * size; var q = at + Vector3(cos(b), sin(b), 0) * size; var m = at + Vector3(0, 0, side * bulge)
        if side > 0: s.tri(m, q, p)
        else: s.tri(m, p, q)
func bar(s, x, y, z, size): s.block(Transform3D(Basis.IDENTITY, Vector3(x, y, z)), size)

func car():
    var paint = Soup.new(); var glass = Soup.new(); var black = Soup.new(); var metal = Soup.new(); var lamp = Soup.new(); var red = Soup.new(); var plate = Soup.new()
    var wide = [[-2.3, 0.7], [-2.22, 0.79], [-1.9, 0.83], [0.9, 0.84], [1.9, 0.82], [2.18, 0.78], [2.28, 0.7]]
    var top = [[-2.3, 0.86], [-2.24, 0.92], [-1.5, 0.95], [-1.3, 0.94], [0.8, 0.93], [1.0, 0.93], [2.1, 0.83], [2.28, 0.78]]
    var xs = []; var x = -2.3
    while x < 2.281: xs.append(x); x += 0.0458
    # The side of the body from the sill up, then the bonnet and the boot. The lower lines rise over the wheels.
    for side in [-1.0, 1.0]:
        var lines_up = [[], [], [], [], [], []]
        for at in xs:
            var w = along(at, wide); var t = along(at, top); var low = 0.21 if abs(at) < 2.0 else 0.3
            for wheel in WHEELS:
                if abs(at - wheel) < 0.385: low = max(low, WHEEL + sqrt(0.385 * 0.385 - (at - wheel) * (at - wheel)))
            var k = 0
            for q in [[w - 0.05, 0.2], [w, 0.3], [w + 0.012, t - 0.22], [w - 0.012, t - 0.05], [w - 0.05, t], [0.0, t + 0.03]]: lines_up[k].append(Vector3(at, max(q[1], min(low, t - 0.1) if k < 4 else 0.0), q[0] * side)); k += 1
        for k in 5: strip(paint, lines_up[k], lines_up[k + 1], Vector3(0, 0.05 if k < 4 else 1.0, side if k < 4 else 0.0))
        for end in [0, -1]:
            for k in 5: var a = lines_up[k][end]; var b = lines_up[k + 1][end]; strip(paint, [a, Vector3(a.x, a.y, 0)], [b, Vector3(b.x, b.y, 0)], Vector3(-1 if end == 0 else 1, 0, 0))
        # Gaps of the doors, the rubber strip, handles, mirror
        for gap in [0.72, -0.3, -1.12]: bar(black, gap, 0.6, 0.845 * side, Vector3(0.012, 0.6 if gap > -1.0 else 0.4, 0.012))
        bar(black, -0.0, 0.5, 0.85 * side, Vector3(2.0, 0.05, 0.022)); bar(metal, 0.0, 0.533, 0.85 * side, Vector3(2.0, 0.012, 0.024))
        for handle in [-0.17, -0.98]: bar(metal, handle, 0.8, 0.852 * side, Vector3(0.15, 0.028, 0.03))
        bar(black, 0.6, 1.0, 0.86 * side, Vector3(0.09, 0.11, 0.17))
        for wheel in WHEELS:
            var middle = Vector3(wheel, WHEEL, 0.7 * side); var round = []; var sizes = []
            for q in [[-0.1, 0.27], [-0.085, 0.3], [-0.05, WHEEL], [0.05, WHEEL], [0.085, 0.3], [0.1, 0.27]]: round.append(middle + Vector3(0, 0, q[0] * side)); sizes.append(q[1])
            black.tube(round, sizes, 28); disc(black, middle + Vector3(0, 0, 0.1 * side), 0.27, side, -0.012); disc(metal, middle + Vector3(0, 0, 0.098 * side), 0.185, side, 0.022)
            for k in 8: var a = TAU * k / 8.0; black.block(Transform3D(Basis(Vector3(0, 0, 1), a), middle + Vector3(cos(a) * 0.125, sin(a) * 0.125, 0.112 * side)), Vector3(0.05, 0.022, 0.012))
        bar(lamp, 2.283, 0.655, 0.53 * side, Vector3(0.03, 0.14, 0.3)); bar(metal, 2.27, 0.655, 0.53 * side, Vector3(0.03, 0.17, 0.33))
        bar(red, -2.3, 0.69, 0.51 * side, Vector3(0.03, 0.15, 0.34)); bar(black, -2.29, 0.69, 0.51 * side, Vector3(0.03, 0.18, 0.37))
    # Under the body it's dark, and the road beneath it too, even when there are no shadows
    bar(black, 0.0, 0.46, 0.0, Vector3(4.3, 0.5, 1.16))
    var shade = Soup.new(); var dark = Color(0, 0, 0, 0.8); var clear = Color(0, 0, 0, 0); var xx = [-2.75, -2.05, 2.05, 2.75]; var zz = [-1.2, -0.65, 0.65, 1.2]
    for j in 3:
        for k in 3:
            var at = []; var tones = []
            for q in [[j, k], [j + 1, k], [j + 1, k + 1], [j, k + 1]]: at.append(Vector3(xx[q[0]], 0.02, zz[q[1]])); tones.append(dark if q[0] in [1, 2] and q[1] in [1, 2] else clear)
            shade.quad(at[0], at[1], at[2], at[3], Vector3.UP, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], tones)
    # Bumpers, grille, number plates
    for end in [[2.33, 1], [-2.35, -1]]:
        bar(black, end[0], 0.43, 0, Vector3(0.13, 0.15, 1.62)); bar(metal, end[0] + 0.062 * end[1], 0.455, 0, Vector3(0.02, 0.035, 1.6))
        for side in [-1, 1]: bar(black, end[0] - 0.16 * end[1], 0.43, 0.8 * side, Vector3(0.36, 0.13, 0.06))
        bar(plate, end[0] + (0.07 if end[1] > 0 else -0.012) * end[1], 0.41 if end[1] > 0 else 0.68, 0, Vector3(0.02, 0.15, 0.3))
    bar(black, 2.275, 0.655, 0, Vector3(0.03, 0.17, 0.72))
    for k in 5: bar(metal, 2.293, 0.595 + k * 0.03, 0, Vector3(0.008, 0.008, 0.7))
    # The cabin: four slanted sides and a roof, with the windows laid on them
    var b = [Vector3(0.86, 0.93, 0.76), Vector3(-1.5, 0.945, 0.76), Vector3(-0.98, 1.36, 0.585), Vector3(0.12, 1.36, 0.585)]; var flip = Vector3(1, 1, -1)
    var faces = [[b, Vector3(0, 0.3, 1), [[0.13, 0.46], [0.5, 0.86]]], [[b[1] * flip, b[0] * flip, b[3] * flip, b[2] * flip], Vector3(0, 0.3, -1), [[0.14, 0.5], [0.54, 0.87]]],
        [[b[0] * flip, b[0], b[3], b[3] * flip], Vector3(1, 0.6, 0), [[0.05, 0.95]]], [[b[1], b[1] * flip, b[2] * flip, b[2]], Vector3(-1, 0.6, 0), [[0.07, 0.93]]]]
    for f in faces:
        var out = (f[0][1] - f[0][0]).cross(f[0][3] - f[0][0]).normalized(); out = out if out.dot(f[1]) > 0 else -out
        strip(paint, [f[0][0], f[0][1]], [f[0][3], f[0][2]], out)
        for w in f[2]:
            for layer in [[black, 0.0, 0.003], [glass, 0.012, 0.007]]:
                var q = [on_face(f[0], w[0] + layer[1], 0.05 + layer[1] * 2, layer[2], out), on_face(f[0], w[1] - layer[1], 0.05 + layer[1] * 2, layer[2], out), on_face(f[0], w[1] - layer[1], 0.9 - layer[1] * 2, layer[2], out), on_face(f[0], w[0] + layer[1], 0.9 - layer[1] * 2, layer[2], out)]
                strip(layer[0], [q[0], q[1]], [q[3], q[2]], out)
    for side in [-1.0, 1.0]:
        var edge = []; var inner = []; var ridge = []
        for q in [[-0.98, 1.36], [-0.8, 1.375], [-0.4, 1.383], [-0.1, 1.38], [0.12, 1.36]]: edge.append(Vector3(q[0], 1.36, 0.585 * side)); inner.append(Vector3(q[0], q[1], 0.52 * side)); ridge.append(Vector3(q[0], q[1] + 0.012, 0))
        strip(paint, edge, inner, Vector3(0, 1, 0.3 * side)); strip(paint, inner, ridge, Vector3.UP)
    put("Car", save("Car", [[paint, "CarPaint"], [glass, "CarGlass"], [black, "CarRubber"], [metal, "Galvanised"], [lamp, "CarLamp"], [red, "CarRedLamp"], [plate, "OldWhitePaint"], [shade, "CarShade"]]), "Scenery/Street", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-ROAD_SLOPE)) * Basis(Vector3.UP, PI - 0.02), CAR_AT))
