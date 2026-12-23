extends SceneTree
# Builds the woodwork of the house and saves it as Objects/House/Trim.tscn: boards around the windows and outer doors,
# skirting along every wall, balusters for the stairs, and what hides the joints of the house model.
# The openings come from the walls of the model; if a window moves, change its line here and run this again.
const INSIDE = 4.905       # where the inside walls are, measured from the middle of the house
const OUTSIDE = 5.015
const WIDTH = 0.085
const LAP = 0.02           # how far the boards reach over the opening, to cover the gap round the frame
# wall, from and to along the wall, bottom, top
const OPENINGS = [
    ["front", 2.178, 4.078, 1.025, 2.125], ["front", -4.1, -2.12, 1.025, 2.105], ["front", 2.287, 4.108, 3.425, 4.205], ["front", -4.112, -2.292, 3.425, 4.205],
    ["back", -0.69, 0.208, 1.123, 1.962], ["back", 2.11, 3.89, 3.425, 4.245], ["back", -1.423, -0.225, 3.355, 4.353], ["back", -4.021, -3.211, 3.425, 4.115],
    ["right", 1.05, 2.95, 1.025, 2.125], ["right", 1.107, 2.927, 3.425, 4.205], ["left", 1.107, 2.927, 3.425, 4.205], ["left", -1.585, -0.873, 1.123, 1.724]]
const DOORS = [["front", -0.38, 0.62, 2.188], ["right", -4.1, -3.11, 2.09]]
const WALLS = ["bathroom1", "laundry_room", "dining_kitchen_divider", "harry_potter_closet", "house_outer_walls_inside", "kids_room", "bathroom2", "master_bedroom", "orfice"]
const SKIRTING = Vector2(0.125, 0.016)     # height and thickness
var trim: Node3D
var cube = BoxMesh.new()

func _init():
    trim = Node3D.new(); trim.name = "Trim"; cube.size = Vector3.ONE
    for o in OPENINGS:
        for side in ["Inside", "Outside"]:
            var m = load("res://Materials/House/Trim%s.tres" % side); var n = "%s%s" % [side, o[0].capitalize()]; var a = o[1] + LAP; var b = o[2] - LAP; var low = o[3] + LAP; var top = o[4] - LAP
            board(n + "Post", o[0], side, a - WIDTH, a, low, top, 0.024, m); board(n + "Post", o[0], side, b, b + WIDTH, low, top, 0.024, m)
            board(n + "Head", o[0], side, a - WIDTH - 0.02, b + WIDTH + 0.02, top, top + WIDTH + 0.01, 0.032, m)
            board(n + "Sill", o[0], side, a - WIDTH - 0.04, b + WIDTH + 0.04, low - 0.035, low, 0.075, m); board(n + "Apron", o[0], side, a - WIDTH, b + WIDTH, low - 0.035 - 0.07, low - 0.035, 0.02, m)
            lining(n, o[0], side, o[1], o[2], o[3], o[4], m)
    for d in DOORS:
        for side in ["Inside", "Outside"]:
            var m = load("res://Materials/House/Trim%s.tres" % side); var n = "%sDoor%s" % [side, d[0].capitalize()]; var a = d[1] + 0.012; var b = d[2] - 0.012; var top = d[3] - 0.012
            board(n + "Post", d[0], side, a - WIDTH, a, 0.0, top, 0.024, m); board(n + "Post", d[0], side, b, b + WIDTH, 0.0, top, 0.024, m); board(n + "Head", d[0], side, a - WIDTH - 0.02, b + WIDTH + 0.02, top, top + WIDTH + 0.01, 0.032, m)
            lining(n, d[0], side, d[1], d[2], 0.0, d[3], m)
    var dark = load("res://Materials/House/TrimInside.tres"); var pale = load("res://Materials/House/OldWhitePaint.tres")
    skirting(dark)
    # The upstairs wall over the foot of the stairs hung past the corner below it, and the two walls met in an open crack
    block("StairsCorner", Vector3(-1.68, 2.402, 3.262), Vector3(-0.07, 4.9, 3.45), load("res://Materials/House/Walls.tres")); block("StairsCornerCeiling", Vector3(-1.69, 2.3975, 3.255), Vector3(-0.06, 2.404, 3.51), load("res://Materials/House/Ceiling.tres")); block("StairsJoint", Vector3(-1.685, 2.36, -1.1), Vector3(-1.66, 2.505, 3.262), dark); block("StairsJoint", Vector3(-1.685, 2.385, 3.243), Vector3(-0.07, 2.505, 3.264), dark)
    # The office's wall to the landing stops 13 mm short of the back wall, and light came through the slot
    block("OfficeCorner", Vector3(0.68, 2.5, -4.935), Vector3(0.712, 4.9, -4.895), load("res://Materials/House/Walls.tres"))
    # Stairs: a tread is 0.15 high and 0.272 deep, two balusters on each, up to the underside of the rail
    block("Newel", Vector3(-0.24, 0.14, 3.03), Vector3(-0.15, 1.1, 3.12), dark); block("NewelCap", Vector3(-0.255, 1.1, 3.015), Vector3(-0.135, 1.135, 3.135), dark)
    block("TopNewel", Vector3(-0.24, 2.5, -0.86), Vector3(-0.15, 3.42, -0.77), dark); block("TopNewelCap", Vector3(-0.255, 3.42, -0.875), Vector3(-0.135, 3.455, -0.755), dark)
    var z = 2.93
    while z > 0.8:
        var tread = 0.145 + 0.15 * floorf((3.271 - z) / 0.2717); block("Baluster", Vector3(-0.209, tread, z - 0.014), Vector3(-0.181, 0.875 + (3.06 - z) * 0.601, z + 0.014), pale); z -= 0.1358
    var p = PackedScene.new(); p.pack(trim); print("Trim ", ResourceSaver.save(p, "res://Objects/House/Trim.tscn"), " ", trim.get_child_count(), " boards"); quit()

func board(n, wall, side, a, b, low, top, thick, m):
    var plane = INSIDE - thick / 2.0 if side == "Inside" else OUTSIDE + thick / 2.0
    if wall == "back" and side == "Inside": plane = 4.923 - thick / 2.0
    var i = MeshInstance3D.new(); i.name = n; i.mesh = cube; i.material_override = m; var y = (low + top) / 2.0; var h = top - low; var along = (a + b) / 2.0
    if wall in ["front", "back"]: i.position = Vector3(along, y, plane * (1 if wall == "front" else -1)); i.scale = Vector3(b - a, h, thick)
    else: i.position = Vector3(plane * (1 if wall == "right" else -1), y, along); i.scale = Vector3(thick, h, b - a)
    trim.add_child(i, true); i.owner = trim

# Covers the inside of the hole in the wall, up to the middle of it. The boards on the wall reach over the edge of this.
func lining(n, wall, side, a, b, low, top, m):
    var middle = (INSIDE + OUTSIDE) / 2.0; var from = INSIDE - 0.001 if side == "Inside" else middle; var to = middle if side == "Inside" else OUTSIDE + 0.001; var thick = 0.009
    for one in [[a - 0.002, a + thick, low, top], [b - thick, b + 0.002, low, top], [a, b, top - thick, top + 0.002]]:
        var near = Vector3(one[0], one[2], from); var far = Vector3(one[1], one[3], to)
        if wall == "back": near = Vector3(one[0], one[2], -to); far = Vector3(one[1], one[3], -from)
        if wall == "right": near = Vector3(from, one[2], one[0]); far = Vector3(to, one[3], one[1])
        if wall == "left": near = Vector3(-to, one[2], one[0]); far = Vector3(-from, one[3], one[1])
        block(n + "Lining", near, far, m)

func block(n, from, to, m):
    var i = MeshInstance3D.new(); i.name = n; i.mesh = cube; i.material_override = m; i.position = (from + to) / 2.0; i.scale = to - from; trim.add_child(i, true); i.owner = trim

# Cuts the walls just above each floor, and lays a board along every straight piece it finds
func skirting(m):
    var house = load("res://3D_Imports/House/horror_single_family_home_v3_gutted.glb").instantiate(); var runs = {}
    for w in WALLS:
        var part = house.get_node(w); var faces = part.mesh.get_faces()
        for y in [0.05, 2.55]:
            for k in range(0, faces.size(), 3):
                var t = [part.transform * faces[k], part.transform * faces[k + 1], part.transform * faces[k + 2]]; var cut = []
                for e in [[0, 1], [1, 2], [2, 0]]:
                    var a = t[e[0]]; var b = t[e[1]]
                    if (a.y - y) * (b.y - y) < 0.0: cut.append(a.lerp(b, (y - a.y) / (b.y - a.y)))
                if cut.size() < 2 or cut[0].distance_to(cut[1]) < 0.001: continue
                var out = (t[2] - t[0]).cross(t[1] - t[0]).normalized(); var along = Vector3(-out.z, 0, out.x); var key = "%.2f %.2f %.2f %.2f" % [out.x, out.z, cut[0].dot(out), y]
                if not runs.has(key): runs[key] = {"out": out, "along": along, "plane": cut[0].dot(out), "y": y - 0.05, "pieces": []}
                var one = cut[0].dot(along); var two = cut[1].dot(along); runs[key].pieces.append([minf(one, two), maxf(one, two)])
    for key in runs:
        var r = runs[key]; r.pieces.sort_custom(func(a, b): return a[0] < b[0]); var joined = []
        for q in r.pieces:
            if joined.size() > 0 and q[0] <= joined[-1][1] + 0.06: joined[-1][1] = maxf(joined[-1][1], q[1])
            else: joined.append(q.duplicate())
        for q in joined:
            if q[1] - q[0] < 0.15: continue
            var i = MeshInstance3D.new(); i.name = "Skirting"; i.mesh = cube; i.material_override = m; i.position = r.along * (q[0] + q[1]) / 2.0 + r.out * (r.plane + SKIRTING.y / 2.0 - 0.002) + Vector3.UP * (r.y + SKIRTING.x / 2.0 - 0.003)
            i.basis = Basis(r.along * (q[1] - q[0]), Vector3.UP * SKIRTING.x, r.out * SKIRTING.y); trim.add_child(i, true); i.owner = trim
