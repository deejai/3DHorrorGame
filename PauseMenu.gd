extends CanvasLayer

class_name PauseMenu

@onready var player: Player = get_parent()
@onready var buttons: VBoxContainer = $Control/Buttons
@onready var resume_button: Button = $Control/Buttons/ResumeButton
@onready var settings_button: Button = $Control/Buttons/SettingsButton
@onready var settings_box: PanelContainer = $Control/SettingsBox
@onready var settings_panel: SettingsPanel = $Control/SettingsBox/SettingsPanel

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 60 # above the HUD's fades
    visible = false

    # One highlight, shared by the mouse and the keyboard
    for button in buttons.get_children():
        button.mouse_entered.connect(button.grab_focus)

func _process(delta):
    # With the settings open, Esc only closes those
    if not Input.is_action_just_pressed("pause_or_cancel") or settings_box.visible:
        return

    if player.inventory_canvas_node.visible:
        player.inventory_control_node.close()
        return

    # Pausing behind a fade to black would look like a freeze
    var fading: bool = Main.transition_node.mouse_screen.visible and not visible
    if not Main.in_cutscene and not fading:
        toggle_pause()

func toggle_pause():
    visible = !visible
    get_tree().paused = visible
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
    settings_box.visible = false
    player.gui.show_text(not visible)
    if visible:
        resume_button.grab_focus()
    else:
        Settings.save()

# Nothing may happen to him, and no new checkpoint may be saved, while the screen fades
func leave_game():
    Main.game.director.failing = true
    player.frozen = true
    toggle_pause()

func _on_resume_button_pressed():
    toggle_pause()

func _on_settings_button_pressed():
    settings_box.visible = !settings_box.visible
    if settings_box.visible:
        settings_panel.take_focus()

func _on_settings_panel_closed():
    settings_box.visible = false
    settings_button.grab_focus()

func _on_restart_button_pressed():
    leave_game()
    Main.game.director.reload()

func _on_main_menu_button_pressed():
    leave_game()
    Main.transition_node.transition_to(load("res://Views/MainMenu/MainMenu.tscn"), 1.5)

func _on_quit_button_pressed():
    Settings.save()
    get_tree().quit()
