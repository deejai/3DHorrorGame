extends CanvasLayer

class_name PauseMenu

const TITLE_THEME = preload("res://Fonts/Title.tres")

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 60 # above the HUD's fades
    visible = false
    build_settings()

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

# Settings, built in code
func build_settings():
    var box := VBoxContainer.new()
    box.position = Vector2(40, 300) # bottom left, clear of the crooked buttons
    box.custom_minimum_size = Vector2(400, 0)
    box.add_theme_constant_override("separation", 4)
    $Control.add_child(box)
    add_slider(box, "Mouse sensitivity", 0.2, 3.0, Settings.mouse_sensitivity,
        func(v): Settings.mouse_sensitivity = v)
    add_slider(box, "Volume", 0.0, 1.0, Settings.master_volume,
        func(v):
            Settings.master_volume = v
            Settings.apply())
    add_slider(box, "Brightness", 0.5, 2.5, Settings.brightness,
        func(v):
            Settings.brightness = v
            Main.game.apply_graphics())
    add_slider(box, "Render quality (lower is faster)", 0.5, 1.0, Settings.render_scale,
        func(v):
            Settings.render_scale = v
            Main.game.apply_graphics())
    add_checkbox(box, "Fog (turn off if the game is slow)", Settings.fog,
        func(on):
            Settings.fog = on
            Main.game.apply_graphics())
    add_checkbox(box, "Fullscreen", Settings.fullscreen,
        func(on):
            Settings.fullscreen = on
            Settings.apply_fullscreen())

    var controls: Label = Label.new()
    controls.theme = TITLE_THEME
    controls.add_theme_font_size_override("font_size", 18)
    controls.text = "WASD move   E use   I inventory   F camera flash   Space jump"
    box.add_child(controls)

func add_checkbox(box: VBoxContainer, text: String, on: bool, on_change: Callable):
    var checkbox: CheckBox = CheckBox.new()
    checkbox.theme = TITLE_THEME
    checkbox.add_theme_font_size_override("font_size", 20)
    checkbox.text = text
    checkbox.button_pressed = on
    checkbox.toggled.connect(on_change)
    box.add_child(checkbox)

func add_slider(box: VBoxContainer, text: String, min_value: float, max_value: float,
        value: float, on_change: Callable):
    var label := Label.new()
    label.theme = TITLE_THEME
    label.add_theme_font_size_override("font_size", 20)
    label.text = text
    box.add_child(label)
    var slider := HSlider.new()
    slider.min_value = min_value
    slider.max_value = max_value
    slider.step = 0.05
    slider.value = value
    slider.value_changed.connect(on_change)
    box.add_child(slider)
