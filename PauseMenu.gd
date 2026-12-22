extends CanvasLayer

class_name PauseMenu

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 60 # above the HUD's fades
    visible = false

    var settings_panel: SettingsPanel = SettingsPanel.new()
    settings_panel.position = Vector2(40, 300) # bottom left, clear of the crooked buttons
    $Control.add_child(settings_panel)

func _process(delta):
    # Pausing behind a fade to black would look like a freeze
    var fading: bool = Main.transition_node.mouse_screen.visible and not visible
    if Input.is_action_just_pressed("pause_or_cancel") and not Main.in_cutscene and not fading:
        toggle_pause()

func _on_quit_button_pressed():
    Settings.save()
    get_tree().quit()

func _on_cancel_button_pressed():
    toggle_pause()

func toggle_pause():
    visible = !visible
    get_tree().paused = visible
    var inventory_open: bool = get_parent().inventory_canvas_node.visible
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible or inventory_open else Input.MOUSE_MODE_CAPTURED
    if not visible:
        Settings.save()
