extends Area3D

class_name InteractiveArea

## Text shown after "[E]" when the player looks at this area
@export var prompt: String = "Interact"
## Disabled areas can't be hovered or used
@export var enabled: bool = true:
    set(value):
        enabled = value
        # Switched off, it doesn't get in the way of the things behind or inside it
        set_collision_layer_value(3, value)

func _ready():
    monitoring = false
    if enabled:
        collision_layer |= Globals.COLLISION_MASK_INTERACTIVE

func interact():
    if not enabled:
        return
    if get_parent().has_method("interact"):
        get_parent().interact()
    else:
        printerr("Tried to interact, but no interaction set")
