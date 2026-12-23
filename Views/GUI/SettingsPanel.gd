extends VBoxContainer

class_name SettingsPanel

# The settings in the pause menu and the main menu

const TITLE_THEME = preload("res://Fonts/Title.tres")

func _ready():
    custom_minimum_size = Vector2(400, 0)
    add_theme_constant_override("separation", 4)
    add_slider("Mouse sensitivity", 0.2, 3.0, Settings.mouse_sensitivity,
        func(v): Settings.mouse_sensitivity = v)
    add_slider("Volume", 0.0, 1.0, Settings.master_volume,
        func(v):
            Settings.master_volume = v
            Settings.apply())
    add_slider("Brightness", 0.5, 2.5, Settings.brightness,
        func(v):
            Settings.brightness = v
            apply_graphics())
    add_slider("Render quality (lower is faster)", 0.5, 1.0, Settings.render_scale,
        func(v):
            Settings.render_scale = v
            apply_graphics())
    add_checkbox("Fog (turn off if the game is slow)", Settings.fog,
        func(on):
            Settings.fog = on
            apply_graphics())
    add_checkbox("Shadows and glow (turn off if the game is slow)", Settings.detailed_light,
        func(on):
            Settings.detailed_light = on
            apply_graphics())
    add_checkbox("Fullscreen", Settings.fullscreen,
        func(on):
            Settings.fullscreen = on
            Settings.apply_fullscreen())

    var controls: Label = Label.new()
    controls.theme = TITLE_THEME
    controls.add_theme_font_size_override("font_size", 18)
    controls.text = "WASD move   E use   I inventory   F camera flash   Space jump"
    add_child(controls)

# There is no house to change yet when this is open in the main menu
func apply_graphics():
    if is_instance_valid(Main.game):
        Main.game.apply_graphics()

func add_checkbox(text: String, on: bool, on_change: Callable):
    var checkbox: CheckBox = CheckBox.new()
    checkbox.theme = TITLE_THEME
    checkbox.add_theme_font_size_override("font_size", 20)
    checkbox.text = text
    checkbox.button_pressed = on
    checkbox.toggled.connect(on_change)
    add_child(checkbox)

func add_slider(text: String, min_value: float, max_value: float,
        value: float, on_change: Callable):
    var label: Label = Label.new()
    label.theme = TITLE_THEME
    label.add_theme_font_size_override("font_size", 20)
    label.text = text
    add_child(label)
    var slider: HSlider = HSlider.new()
    slider.min_value = min_value
    slider.max_value = max_value
    slider.step = 0.05
    slider.value = value
    slider.value_changed.connect(on_change)
    add_child(slider)
