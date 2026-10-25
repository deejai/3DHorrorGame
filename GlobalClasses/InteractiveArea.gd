extends Area3D

class_name InteractiveArea

## Text shown after "[E]" when the player looks at this area
@export var prompt: String = "Interact"
## Disabled areas can't be hovered or used
@export var enabled: bool = true

func _ready():
    monitoring = false
    collision_layer |= Globals.COLLISION_MASK_INTERACTIVE

func interact():
    if not enabled:
        return
    if get_parent().has_method("interact"):
        get_parent().interact()
    else:
        printerr("Tried to interact, but no interaction set")
