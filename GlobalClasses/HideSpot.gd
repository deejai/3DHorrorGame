extends Node3D

class_name HideSpot

## A place the player can hide (closet, under the bed). While hidden the player
## can't move and the ghost can't see them, unless it watched them climb in.

signal player_entered
signal player_exited

@export var display_name: String = "closet"
## Where the player's body goes while hidden, relative to this node
@export var view_offset: Vector3 = Vector3(0, 0.6, 0)

# Real furniture this spot is in. The player looks out of an Old closet through its open door.
# Any other furniture is out of sight while he's in there.
var model: Node3D = null
# The closet has a wall down the middle, so he stands in one half, behind the gap beside door01
const CLOSET_VIEW: Vector3 = Vector3(0.42, 0.6, -0.1)
const CLOSET_DOOR_SLIDE: float = 0.1
var closet_glow: OmniLight3D = null

var occupied: bool = false
var entered_at: float = 0.0

func get_view_position() -> Vector3:
    return to_global(view_offset)

# Furniture faces the room. Anywhere else he looks back the way he came.
func get_way_out(came_from: Vector3):
    return global_basis.z if is_instance_valid(model) else came_from - global_position

func _exit_tree():
    if occupied:
        show_from_inside(false)

func show_from_inside(inside: bool):
    if not is_instance_valid(model):
        return
    if model.has_node("door01"):
        model.get_node("door01").position.x -= CLOSET_DOOR_SLIDE if inside else -CLOSET_DOOR_SLIDE
        closet_glow.visible = inside
    else:
        model.visible = not inside

# What little light comes in through the gap, so he can make out the wood around him
func add_closet_glow():
    closet_glow = OmniLight3D.new()
    closet_glow.position = Vector3(0.42, 1.42, 0.05)
    closet_glow.light_color = Color(1.0, 0.8, 0.6)
    closet_glow.light_energy = 0.14
    closet_glow.omni_range = 0.7
    closet_glow.visible = false
    add_child(closet_glow)

func interact():
    var player: Player = Main.game.player
    show_from_inside(not occupied)
    Main.game.director.play_stream(SynthSounds.floor_creak(), -8.0)
    if occupied:
        occupied = false
        player.exit_hiding()
        player_exited.emit()
    else:
        occupied = true
        entered_at = Main.game.ghost.now()
        player.enter_hiding(self)
        player_entered.emit()

# A hiding spot in something that's already standing there, such as a wardrobe.
# Give it the furniture if the player should look out through it.
static func create_in(name_text: String, size: Vector3, furniture: Node3D = null):
    var spot: HideSpot = HideSpot.new()
    spot.display_name = name_text
    spot.name = "HideSpot_" + name_text.replace(" ", "_")
    spot.model = furniture
    if furniture != null and furniture.has_node("door01"):
        spot.view_offset = CLOSET_VIEW
        spot.add_closet_glow()
    Placeholder.add_interactive_area(spot, size, "Hide in the " + name_text)
    return spot
