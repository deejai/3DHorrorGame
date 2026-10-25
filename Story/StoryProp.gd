extends Node3D

class_name StoryProp

## Something the story waits on the player to use: a photo, the crib, the attic cord.
## The director awaits `interacted`.

signal interacted

var interactive_area: InteractiveArea

func interact():
    interacted.emit()

func set_enabled(value: bool):
    visible = value
    if interactive_area:
        interactive_area.enabled = value

static func create(name_text: String, shape: String, size: Vector3, color: Color, prompt: String) -> StoryProp:
    var prop := StoryProp.new()
    prop.name = "Prop_" + name_text.replace(" ", "_")
    Placeholder.dress(prop, name_text, shape, size, color)
    prop.interactive_area = Placeholder.add_interactive_area(prop, size, prompt)
    return prop
