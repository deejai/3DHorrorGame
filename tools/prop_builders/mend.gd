extends SceneTree

# Repairs furniture models that came broken: flat panels lit as if they were round, things pushed through shelves,
# boards that don't reach the wall. Writes into the small X.tscn, never into the model. Run it before wear.gd.
# Every number starts from the model as it came, so running it twice gives the same result. See README.md.

# Meshes whose normals run smoothly over their square edges. Each is rebuilt with the edges sharp,
# saved as <node>.res beside the object, and used in place of the model's own.
const SHARP: Dictionary = {
    "Bathroom Vanity/Bathroom Vanity": ["Top"],
    "Bed/Bed": ["Backboard", "drawer01", "drawer02", "drawer03", "front", "sides", "sides2", "storage", "storage2"],
    "Commode/Commode": ["Commode Structure", "Drawer", "Drawer2", "Drawer3"],
    "Gorenje fridge freezer/Gorenje fridge freezer": ["body", "top_door", "bottom_door"],
    "Makeup Vanity Table/Makeup Vanity Table": ["make up table body", "make up mirror"],
    "Meliades/Meliades": ["Shelve", "Doors", "book_001", "book_003", "book_005", "book_007", "book_009", "book_011", "book_013", "book_014", "book_015", "book_017", "book_019", "book_021", "book_025", "book_027"],
    "Old closet/Old closet": ["frame"],
    "Open wardrobe/Open wardrobe": ["Cube_029", "Cube_031"],
    "Tv cabinet/Tv cabinet": ["Cube_042", "Cube_052", "Cube_055", "Cube_057", "Cube_058", "Cube_059", "Cube_060", "Cube_067"],
    "Wood and metal Shelf/Wood and metal Shelf": ["Shelves", "Structure"],
    "Writing Desk/Writing Desk": ["Object", "Object_002", "Object_003", "Object_006"],
}
const SHARP_ANGLE: float = 30.0

const FOLDER: String = "res://Objects/HouseholdObjects/c1/"

var piece: Node = null
var model: Node = null
var nail_head: CylinderMesh = null

func _init():
    for object in SHARP:
        open(object)
        for node in SHARP[object]:
            sharpen(piece.find_child(node, true, false), object)
        close(object)

    open("Commode/Commode")
    drawers()
    close("Commode/Commode")

    open("Neoclassic Kitchen E/Neoclassic Kitchen E")
    kitchen()
    close("Neoclassic Kitchen E/Neoclassic Kitchen E")

    open("Dishwasher WDT540HAMZ/Dishwasher WDT540HAMZ")
    dishwasher()
    close("Dishwasher WDT540HAMZ/Dishwasher WDT540HAMZ")

    open("PBR Wooden Planks/PBR Wooden Planks")
    planks()
    close("PBR Wooden Planks/PBR Wooden Planks")

    open("Kenny t-shirt over pipe folded/Kenny t-shirt over pipe folded")
    shirt()
    close("Kenny t-shirt over pipe folded/Kenny t-shirt over pipe folded")
    quit()

# The drawer fronts met so closely that the chest looked like one solid block. The middle one was left a little open
func drawers():
    for drawer in ["Drawer", "Drawer2", "Drawer3"]:
        var front: MeshInstance3D = moved(drawer, Vector3.ZERO)
        var middle: Vector3 = front.mesh.get_aabb().get_center()
        front.transform *= Transform3D(Basis.from_scale(Vector3(0.988, 0.945, 1.0)), middle - middle * Vector3(0.988, 0.945, 1.0))
    piece.find_child("Drawer2").position.z += 0.03

# The house shows the kitchen at 0.98 x 0.97 x 1, so these are the kitchen's own units, not quite metres
func kitchen():
    # The oven was taller than its niche, and level with the cupboard door above it
    var oven: Node3D = moved("kitchen_modern102_010", Vector3.ZERO)
    oven.position.y = 0.5184
    oven.position.z += 0.01
    oven.scale.y = 0.829

    # Its drawer handle hung over the gap below it; the door under that had none
    moved("Kitchen_NeoClassic135_103", Vector3(0, -0.098, 0))

    # Glasses, bowl and vase, up onto their shelves
    moved("kitchen_modern05_122_029", Vector3(0, 0.0526, 0))
    moved("kitchen_modern05_122_030", Vector3(0, 0.0522, 0))
    moved("kitchen_modern05_122_031", Vector3(0, 0.0536, 0))
    moved("kitchen_modern05_122_032", Vector3(0, 0.0526, 0))
    moved("kitchen_modern05_109_009", Vector3(0, 0.0505, 0))
    moved("kitchen_modern05_109_007", Vector3(0, 0.0082, 0))

    # The worktop stopped at the dishwasher. It goes on to the fridge now, with one more cupboard under it
    box("Worktop End", Vector3(2.8409, 0.8865, -0.466), Vector3(0.9987, 0.0325, 0.63))
    box("Corner Cupboard", Vector3(3.152, 0.4848, -0.481), Vector3(0.3775, 0.7698, 0.6))
    box("Corner Plinth", Vector3(3.152, 0.05, -0.503), Vector3(0.3775, 0.1, 0.556))

    var door: MeshInstance3D = copy_of("Kitchen_NeoClassic135_099", "Corner Door")
    door.position.x = 3.152
    door.scale.x = 1.38
    var handle: MeshInstance3D = copy_of("Kitchen_NeoClassic135_113", "Corner Handle")
    handle.position.x = 3.0

# The house stretches it to one and a half times its width, which is undone here. It stands against the kitchen cupboards
func dishwasher():
    var machine: Node3D = moved("Image Plane Reference_01_png", Vector3(0, 0, 0.018))
    machine.position.x = -0.1312
    machine.scale = Vector3(1.0 / 1.48, 0.97, 1.0)

# In the planks' own space x runs down the wall, y comes out of it and z runs along it
func planks():
    nail_head = CylinderMesh.new()
    nail_head.top_radius = 0.007
    nail_head.bottom_radius = 0.010
    nail_head.height = 0.005
    nail_head.radial_segments = 10
    nail_head.rings = 1
    nail_head.material = load("res://Materials/Worn/BlackIron.tres")

    nail_up("PLANK 1", 0.431, 7.0, 1)
    nail_up("PLANK 2", 0.002, -5.0, 2)
    nail_up("PLANK 3", -0.370, 6.0, 3)

func nail_up(plank: String, down: float, tilt: float, number: int):
    const LONGER: float = 1.38
    const OUT: float = 0.034

    var board: Node3D = moved(plank, Vector3.ZERO)
    var turn: Basis = Basis(Vector3.UP, deg_to_rad(tilt))
    board.transform = Transform3D(turn * original(plank).basis * Basis.from_scale(Vector3(1, 1, LONGER)), Vector3(down, OUT, board.position.z))

    for nail in 4:
        var head: MeshInstance3D = added("Nail %d-%d" % [number, nail + 1])
        head.mesh = nail_head
        var side: float = -1.0 if nail < 2 else 1.0
        var across: float = 0.055 if nail % 2 else -0.048
        head.position = board.position + turn * Vector3(across, 0.0135, side * (0.565 + 0.012 * (nail % 2)))

# The closet has a rail of its own, 10 cm further in, so the shirt hangs there and its pipe goes
func shirt():
    piece.find_child("Pipe_001").visible = false
    moved("T-shirt crossbar 1_2", Vector3(0, -0.028, 0.104))

# Helpers

func open(object: String):
    var path: String = FOLDER + object
    piece = load(path + ".tscn").instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
    model = load(path + ".scn").instantiate() if FileAccess.file_exists(path + ".scn") else null

func close(object: String):
    var path: String = FOLDER + object + ".tscn"
    var uid: int = ResourceLoader.get_resource_uid(path)
    var scene: PackedScene = PackedScene.new()
    scene.pack(piece)
    ResourceSaver.save(scene, path)
    keep_uid(path, uid)
    print("%s: %d KB" % [object, FileAccess.get_file_as_bytes(path).size() / 1024])
    piece.free()
    if model:
        model.free()

# A script can't save a scene's uid, only the editor can, so put it back in the first line
func keep_uid(path: String, uid: int):
    var text: String = FileAccess.get_file_as_string(path)
    var first: String = text.get_slice("\n", 0)
    if uid == ResourceUID.INVALID_ID or "uid=" in first:
        return

    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    file.store_string(first.replace("]", " uid=\"%s\"]" % ResourceUID.id_to_text(uid)) + text.substr(first.length()))

func original(node: String):
    return (model if model else piece).find_child(node, true, false).transform

func moved(node: String, by: Vector3):
    var found: Node3D = piece.find_child(node, true, false)
    found.transform = original(node).translated(by)
    return found

func added(node: String):
    var found: MeshInstance3D = piece.get_node_or_null(node)
    if found == null:
        found = MeshInstance3D.new()
        found.name = node
        piece.add_child(found)
        found.owner = piece
    return found

func box(node: String, middle: Vector3, size: Vector3):
    var found: MeshInstance3D = added(node)
    if found.mesh == null:
        found.mesh = BoxMesh.new()
    found.mesh.size = size
    found.position = middle

# A second one of something in the model. Its mesh gets a file of its own, or the .tscn would swallow it
func copy_of(node: String, copy: String):
    var source: MeshInstance3D = model.find_child(node, true, false)
    var found: MeshInstance3D = added(copy)
    found.mesh = keep(source.mesh.duplicate(), copy)
    found.transform = source.transform
    return found

func keep(mesh: ArrayMesh, file: String):
    var path: String = piece.scene_file_path.get_base_dir() + "/" + file + ".res"
    ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
    mesh.take_over_path(path)
    return mesh

func sharpen(node: MeshInstance3D, object: String):
    var source: Mesh = (model.get_node(piece.get_path_to(node)) if model else node).mesh
    var sharp: ArrayMesh = ArrayMesh.new()
    for surface in source.get_surface_count():
        sharp_surface(source, surface, sharp)
        sharp.surface_set_name(surface, source.surface_get_name(surface))
    node.mesh = keep(sharp, str(node.name))

# Gives every corner of every triangle the average direction of the faces that meet there,
# leaving out faces that turn away by more than SHARP_ANGLE
func sharp_surface(source: Mesh, surface: int, sharp: ArrayMesh):
    var arrays: Array = source.surface_get_arrays(surface)
    var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
    var uvs = arrays[Mesh.ARRAY_TEX_UV]
    var size: float = source.get_aabb().size.length()

    var faces: PackedVector3Array = []
    var meeting: Dictionary = {}
    for i in range(0, corners.size(), 3):
        var a: Vector3 = points[corners[i]]
        faces.append((points[corners[i + 2]] - a).cross(points[corners[i + 1]] - a))
        for k in 3:
            var spot: Vector3 = (points[corners[i + k]] / size).snapped(Vector3.ONE * 0.00002)
            if spot not in meeting:
                meeting[spot] = []
            meeting[spot].append(i / 3)

    var tool: SurfaceTool = SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var limit: float = cos(deg_to_rad(SHARP_ANGLE))
    for i in corners.size():
        var face: Vector3 = faces[i / 3].normalized()
        if face == Vector3.ZERO:
            face = arrays[Mesh.ARRAY_NORMAL][corners[i]]
        var normal: Vector3 = face * 0.000001
        for other in meeting[(points[corners[i]] / size).snapped(Vector3.ONE * 0.00002)]:
            if faces[other].normalized().dot(face) > limit:
                normal += faces[other]

        tool.set_normal(normal.normalized())
        if uvs:
            tool.set_uv(uvs[corners[i]])
        tool.add_vertex(points[corners[i]])

    tool.index()
    if uvs:
        tool.generate_tangents()
    tool.set_material(source.surface_get_material(surface))
    tool.commit(sharp)
