extends Node3D

class_name StoryTrigger

signal interacted

@export var cutscene: PackedScene
## When the story director owns this trigger it just emits `interacted`
## instead of switching to the cutscene scene.
var use_director: bool = false

func interact():
    if use_director:
        interacted.emit()
        return
    Main.game.process_mode = PROCESS_MODE_DISABLED
    Main.transition_node.transition_to_without_freeing_current(cutscene)
