extends Node3D

class_name HideSpot

## A place the player can hide (closet, under the bed). While hidden the player
## can't move and the ghost can't see them, unless it watched them climb in.

signal player_entered
signal player_exited

@export var display_name: String = "closet"
## Where the player's body goes while hidden, relative to this node
@export var view_offset: Vector3 = Vector3(0, 0.6, 0)

# Real furniture this spot is in. Out of sight while the player looks out of it.
var model: Node3D = null

var occupied: bool = false
var entered_at: float = 0.0

func get_view_position() -> Vector3:
    return to_global(view_offset)

func _exit_tree():
    if is_instance_valid(model):
        model.visible = true

func interact():
    var player: Player = Main.game.player
    if is_instance_valid(model):
        model.visible = occupied
    if occupied:
        occupied = false
        player.exit_hiding()
        player_exited.emit()
    else:
        occupied = true
        entered_at = Time.get_ticks_msec() / 1000.0
        player.enter_hiding(self)
        player_entered.emit()

# A hiding spot inside a wardrobe that's already standing in the house
static func create_in(name_text: String, furniture: Node3D):
    var spot: HideSpot = HideSpot.new()
    spot.display_name = name_text
    spot.name = "HideSpot_" + name_text.replace(" ", "_")
    spot.model = furniture
    Placeholder.add_interactive_area(spot, Vector3(1.22, 2.01, 0.62), "Hide in the " + name_text)
    return spot

## Builds a placeholder wardrobe with an interact area. Used by the story director.
static func create_placeholder(name_text: String) -> HideSpot:
    var spot := HideSpot.new()
    spot.display_name = name_text
    spot.name = "HideSpot_" + name_text.replace(" ", "_")
    var size := Vector3(0.9, 1.9, 0.6)
    Placeholder.dress(spot, "hiding spot (" + name_text + ")", "box", size, Color(0.25, 0.18, 0.12))
    Placeholder.add_interactive_area(spot, size, "Hide in " + name_text)
    # Solid, so the player stands in front of it instead of walking inside, where there's no prompt
    Placeholder.add_collider(spot, size)
    return spot
