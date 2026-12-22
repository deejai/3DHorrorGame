extends Node3D

class_name HeldCamera

@export var low_position: Vector3 = Vector3(0.09, -0.09, -0.2)
@export var low_rotation: Vector3 = Vector3(0.3, 0.4, 0.0)
@export var raised_position: Vector3 = Vector3(0.0, -0.05, -0.17)
@export var lower_speed: float = 5.0

@onready var player: Player = owner
@onready var model: Node3D = $Model
@onready var ready_light: MeshInstance3D = $ReadyLight

const HOLD_TIME: float = 0.5
var hold_cd: float = 0.0
var raised: float = 0.0
var walked: float = 0.0

func _ready():
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta):
    hold_cd = max(0.0, hold_cd - delta)
    if hold_cd == 0.0:
        raised = lerp(raised, 0.0, 1 - exp(-lower_speed * delta))

    # A hiding place is too cramped to see it, unless he's taking a picture
    visible = player.has_item("camera") and (not player.is_hidden() or raised > 0.05)
    if not visible:
        return

    if not player.is_hidden():
        walked += Vector2(player.velocity.x, player.velocity.z).length() * delta
    position = low_position.lerp(raised_position, raised)
    position.y += sin(walked * 5.0) * 0.002 * (1.0 - raised)
    rotation = low_rotation.lerp(Vector3.ZERO, raised)

    ready_light.material_override.albedo_color = Color.GREEN if player.flash_cd == 0.0 else Color.RED

# The white flash covers the moment it jumps to his eye
func _on_player_flashed():
    hold_cd = HOLD_TIME
    raised = 1.0
