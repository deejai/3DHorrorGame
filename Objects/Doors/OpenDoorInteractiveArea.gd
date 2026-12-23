extends InteractiveArea

@export var door_assembly: DoorAssembly

func _process(delta):
    prompt = door_assembly.get_prompt()
    if enabled == door_assembly.blocked:
        enabled = not door_assembly.blocked

func interact():
    door_assembly.openclose()
