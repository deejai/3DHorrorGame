extends Node

# Skips the intro, speeds the player up and turns on the debug keys. Never on in a release build.
@export var debug: bool = false

@onready var transition_node: TransitionNode = $CanvasLayer/TransitionNode

var game
## True while a flashback is on screen (blocks the pause menu)
var in_cutscene: bool = false

func _ready():
    # The project's own name decides where saves are kept, so it can't change
    get_window().title = "The Haunting on Burgundy Street"
    debug = debug and OS.is_debug_build()
    Settings.load_and_apply()
    # The biggest scares play several loud sounds at once
    AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())


func _process(delta):
    pass
