extends Node

@export var debug: bool = true

@onready var transition_node: TransitionNode = $CanvasLayer/TransitionNode

var game
## True while a flashback is on screen (blocks the pause menu)
var in_cutscene: bool = false

func _ready():
    Settings.load_and_apply()


func _process(delta):
    pass
