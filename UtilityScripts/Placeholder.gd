extends RefCounted

class_name Placeholder

# Builds stand-in geometry for story props that don't have real art yet.
# Every placeholder carries a floating "PLACEHOLDER: <name>" label so it's
# obvious in-game what still needs a model.

static func make_mesh(shape: String, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh: PrimitiveMesh
    match shape:
        "sphere":
            var sphere := SphereMesh.new()
            sphere.radius = size.x / 2.0
            sphere.height = size.y
            mesh = sphere
        "cylinder":
            var cylinder := CylinderMesh.new()
            cylinder.top_radius = size.x / 2.0
            cylinder.bottom_radius = size.x / 2.0
            cylinder.height = size.y
            mesh = cylinder
        "capsule":
            var capsule := CapsuleMesh.new()
            capsule.radius = size.x / 2.0
            capsule.height = size.y
            mesh = capsule
        _:
            var box := BoxMesh.new()
            box.size = size
            mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = 0.15
    mesh.material = material
    mesh_instance.mesh = mesh
    mesh_instance.position.y = size.y / 2.0
    return mesh_instance

static func make_label(text: String, height: float) -> Label3D:
    var label := Label3D.new()
    label.text = "PLACEHOLDER: " + text
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 24
    label.pixel_size = 0.002
    label.modulate = Color(1, 0.85, 0.6, 0.9)
    label.outline_size = 6
    label.no_depth_test = false
    label.position.y = height + 0.15
    return label

## Adds a mesh + label to `parent`. Size is in meters; the shape sits on the parent's origin.
static func dress(parent: Node3D, text: String, shape: String, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh := make_mesh(shape, size, color)
    parent.add_child(mesh)
    parent.add_child(make_label(text, size.y))
    return mesh

# Clear pixels around the painted figures (see tools/prop_builders/figure_edges.py), so their feet don't show above their heads
const FIGURE_BORDER: float = 32.0

# A flat painted figure standing on its parent's origin. A glowing one ignores the light in the room.
static func make_cutout(path: String, height: float, glowing: bool = false):
    var figure: Sprite3D = Sprite3D.new()
    figure.texture = load(path)
    figure.pixel_size = height / (figure.texture.get_height() - FIGURE_BORDER * 2.0)
    figure.position.y = height / 2.0
    figure.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
    figure.shaded = not glowing
    if glowing:
        figure.modulate = Color(0.26, 0.26, 0.26)
    return figure

## Adds an InteractiveArea sized to the placeholder so the player's grab ray can hit it.
static func add_interactive_area(parent: Node3D, size: Vector3, prompt: String) -> InteractiveArea:
    var area := InteractiveArea.new()
    area.prompt = prompt
    area.collision_layer = 0
    area.collision_mask = 0
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size + Vector3(0.1, 0.1, 0.1)
    shape.shape = box
    shape.position.y = size.y / 2.0
    area.add_child(shape)
    parent.add_child(area)
    return area

## Adds a static collider so the player and ghost bump into the placeholder.
static func add_collider(parent: Node3D, size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    shape.position.y = size.y / 2.0
    body.add_child(shape)
    parent.add_child(body)
    return body
