extends Node2D

var intro_scene: PackedScene = preload("res://Views/Intro/Intro.tscn")
var game_scene: PackedScene = preload("res://Game.tscn")

@onready var enter_button: Button = $CanvasLayerUI/Button

func _ready():
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    AudioManager.ambience_player.stop()
    if GameStateTracker.has_save():
        # "Continue" is a copy of the Enter button, placed just below it
        var continue_button: Button = enter_button.duplicate(0)
        continue_button.text = "Continue"
        continue_button.position.y += enter_button.size.y + 16
        enter_button.get_parent().add_child(continue_button)
        continue_button.pressed.connect(_on_continue_pressed)
        enter_button.text = "New Game"

    var quit_button: Button = enter_button.duplicate(0)
    quit_button.text = "Quit"
    quit_button.position.y += (enter_button.size.y + 16) * (2 if GameStateTracker.has_save() else 1)
    enter_button.get_parent().add_child(quit_button)
    quit_button.pressed.connect(get_tree().quit)

func _on_button_pressed():
    GameStateTracker.clear_save()
    if Main.debug:
        Main.transition_node.transition_to(game_scene)
    else:
        Main.transition_node.transition_to(intro_scene)

func _on_continue_pressed():
    if GameStateTracker.load_game_state():
        Main.transition_node.transition_to(game_scene)
