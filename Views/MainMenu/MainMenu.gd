extends Node2D

var intro_scene: PackedScene = preload("res://Views/Intro/Intro.tscn")
var game_scene: PackedScene = preload("res://Game.tscn")

@onready var enter_button: Button = $CanvasLayerUI/Button
@onready var settings_box: PanelContainer = $CanvasLayerUI/SettingsBox
@onready var settings_panel: SettingsPanel = $CanvasLayerUI/SettingsBox/SettingsPanel
@onready var lightning: Sprite2D = $CanvasLayerBackground/Lightning

const BUTTON_SPACING: float = 52.0
const ERASE_TEXT: String = "Erase saved game?"
const ERASE_CD: float = 0.7
var erase_cd: float = 0.0
var buttons: Array[Button] = []
var settings_button: Button

const FLASH_TIME: float = 0.75
var flash_time_left: float = 0.0
var lightning_cd: float = 5.0

const MUSIC_FADE_SPEED: float = 25.0
var leaving: bool = false

func _ready():
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    AudioManager.ambience_player.stop()

    # The other buttons are copies of the Enter button, going down the same crooked line
    if GameStateTracker.has_save():
        add_button("Continue", _on_continue_pressed)
        add_button("New Game", _on_new_game_pressed)
    else:
        add_button("Enter", start_new_game)
    add_button("Settings", _on_settings_pressed)
    settings_button = buttons[-1]
    add_button("Quit", _on_quit_pressed)
    enter_button.visible = false
    buttons[0].grab_focus()

func _process(delta):
    if leaving:
        $AudioStreamPlayer.volume_db -= MUSIC_FADE_SPEED * delta

    erase_cd = max(0.0, erase_cd - delta)

    lightning_cd = max(0.0, lightning_cd - delta)
    if lightning_cd == 0.0:
        lightning_cd = randf_range(9.0, 24.0)
        flash_time_left = FLASH_TIME

    flash_time_left = max(0.0, flash_time_left - delta)
    lightning.modulate.a = get_flash_level(1.0 - flash_time_left / FLASH_TIME)

# It stutters like the lightning in the game: a short flash, darkness, and a longer one that dies away
func get_flash_level(progress: float):
    if progress < 0.12:
        return 0.6
    if progress < 0.26:
        return 0.08
    return pow(1.0 - (progress - 0.26) / 0.74, 2.0)

func add_button(text: String, on_pressed: Callable):
    var button: Button = enter_button.duplicate(0)
    button.text = text
    button.position += Vector2.DOWN.rotated(button.rotation) * BUTTON_SPACING * len(buttons)
    enter_button.get_parent().add_child(button)
    button.pressed.connect(on_pressed)
    # One highlight, shared by the mouse and the keyboard
    button.mouse_entered.connect(button.grab_focus)

    # The arrow keys can't find the next button by themselves, because crooked buttons overlap
    if len(buttons) > 0:
        var above: Button = buttons[-1]
        above.focus_neighbor_bottom = above.get_path_to(button)
        above.focus_next = above.focus_neighbor_bottom
        button.focus_neighbor_top = button.get_path_to(above)
        button.focus_previous = button.focus_neighbor_top
    buttons.append(button)

func leave_to(scene: PackedScene):
    # Still fading in, so the change of scene would be refused
    if Main.transition_node.mouse_screen.visible:
        return

    for button in buttons:
        button.disabled = true
    leaving = true
    Settings.save()
    Main.transition_node.transition_to(scene)

func start_new_game():
    GameStateTracker.clear_save()
    leave_to(game_scene if Main.debug else intro_scene)

func _on_continue_pressed():
    if GameStateTracker.load_game_state():
        leave_to(game_scene)

# The first press only asks, and moving away takes the question back
func _on_new_game_pressed():
    var button: Button = buttons[1]
    if button.text == ERASE_TEXT:
        # A double click isn't an answer
        if erase_cd == 0.0:
            start_new_game()
        return

    erase_cd = ERASE_CD
    button.text = ERASE_TEXT
    button.focus_exited.connect(func(): button.text = "New Game", CONNECT_ONE_SHOT)

func _on_settings_pressed():
    settings_box.visible = !settings_box.visible
    Settings.save()
    if settings_box.visible:
        settings_panel.take_focus()

func _on_settings_panel_closed():
    settings_box.visible = false
    Settings.save()
    settings_button.grab_focus()

func _on_quit_pressed():
    Settings.save()
    get_tree().quit()
