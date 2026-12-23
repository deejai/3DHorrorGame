extends Node

## Story progress and save data.
## - `checkpoint`: id of the story beat to resume from (see Story/StoryDirector.gd)
## - `flags`: free-form story facts (photos found, ...)
## Saved to user://savegame.json whenever a new beat starts.

const SAVE_PATH := "user://savegame.json"

enum TriggeredEvent {
    INTRO_CALL_MADDY_1,
    INTRO_CALL_MADDY_2,
    INTRO_CALL_MADDY_3,
    INTRO_CALL_MADDY_4,
}

var checkpoint: String = ""
var flags: Dictionary = {}
var eventDict := {}

func _ready():
    reset_game_state()

func reset_game_state():
    checkpoint = ""
    flags = {}
    eventDict = {}
    for event in TriggeredEvent.values():
        eventDict[event] = false

func set_checkpoint(beat_id: String):
    checkpoint = beat_id
    save_game_state()

func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)

func save_game_state():
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        printerr("Couldn't write save: ", FileAccess.get_open_error())
        return
    file.store_string(JSON.stringify({"checkpoint": checkpoint, "flags": flags}))

func load_game_state() -> bool:
    if not has_save():
        return false
    var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
    if typeof(data) != TYPE_DICTIONARY:
        return false
    reset_game_state()
    checkpoint = data.get("checkpoint", "")
    flags = data.get("flags", {})
    return true

func clear_save():
    reset_game_state()
    if has_save():
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

## Richard calling out for Madeline as he walks up to the house (CalloutTrigger1-4 in Game.tscn).
func trigger_event(event: TriggeredEvent, node_to_free: Node3D = null):
    if not is_triggered(event):
        match event:
            TriggeredEvent.INTRO_CALL_MADDY_1:
                AudioManager.get_node("GlobalSoundClips/MaddyCalm2").play()
                Main.game.player.gui.show_subtitle("Richard: Maddy?", 2.0)
            TriggeredEvent.INTRO_CALL_MADDY_2:
                AudioManager.get_node("GlobalSoundClips/MadelineCalm2").play()
                Main.game.player.gui.show_subtitle("Richard: Madeline?", 2.0)
            TriggeredEvent.INTRO_CALL_MADDY_3:
                AudioManager.get_node("GlobalSoundClips/MaddySharp").play()
                Main.game.player.gui.show_subtitle("Richard: Maddy!", 2.0)
            TriggeredEvent.INTRO_CALL_MADDY_4:
                AudioManager.get_node("GlobalSoundClips/MadelineSharp").play()
                Main.game.player.gui.show_subtitle("Richard: Madeline!", 2.0)
                if not Main.debug:
                    Main.game.player.speed = Main.game.player.DEFAULT_SPEED

    eventDict[event] = true
    if is_instance_valid(node_to_free):
        node_to_free.queue_free()

func is_triggered(event: TriggeredEvent) -> bool:
    return eventDict.get(event, false)
