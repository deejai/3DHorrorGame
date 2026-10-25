extends InteractiveArea

@export var door_assembly: DoorAssembly

func _ready():
    super()
    if prompt == "Interact":
        prompt = "Open / close"

func interact():
    door_assembly.openclose()
