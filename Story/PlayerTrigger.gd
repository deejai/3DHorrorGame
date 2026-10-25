extends Area3D

class_name PlayerTrigger

## An invisible box that fires once when the player walks into it.

signal player_entered

static func create(name_text: String, size: Vector3) -> PlayerTrigger:
    var trigger := PlayerTrigger.new()
    trigger.name = "Trigger_" + name_text.replace(" ", "_")
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    shape.position.y = size.y / 2.0
    trigger.add_child(shape)
    return trigger

func _ready():
    collision_layer = 0
    collision_mask = 1
    monitoring = true
    body_entered.connect(_on_body_entered)

func _on_body_entered(body):
    if body is Player:
        player_entered.emit()

## True if the player is already standing inside.
func contains_player() -> bool:
    for body in get_overlapping_bodies():
        if body is Player:
            return true
    return false
