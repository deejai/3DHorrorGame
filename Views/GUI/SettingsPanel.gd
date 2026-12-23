extends VBoxContainer

class_name SettingsPanel

# The settings in the pause menu and the main menu

signal closed

# What the arrow keys and Tab go through, from top to bottom
var rows: Array[Control] = []

func _ready():
    custom_minimum_size = Vector2(420, 0)
    add_theme_constant_override("separation", 3)
    add_slider("Mouse sensitivity", 0.2, 3.0, Settings.mouse_sensitivity,
        func(v): Settings.mouse_sensitivity = v)
    add_slider("Volume", 0.0, 1.0, Settings.master_volume,
        func(v):
            Settings.master_volume = v
            Settings.apply()
            # The game is silent while it's paused, so there would be nothing to go by
            var example: AudioStreamPlayer = AudioManager.get_node("MiscSFX/DoorUnlocked")
            if not example.playing:
                example.play())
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
    controls.add_theme_font_size_override("font_size", 18)
    controls.modulate.a = 0.75
    controls.text = "[WASD] walk    [Mouse] look    [E] use    [Space] jump\n[F] or [Right mouse] camera flash    [I] inventory    [Esc] pause"
    add_child(controls)

    var back_button: Button = Button.new()
    back_button.add_theme_font_size_override("font_size", 26)
    back_button.text = "Back"
    back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    back_button.pressed.connect(closed.emit)
    add_row(back_button)
    link_rows()

func _process(delta):
    if is_visible_in_tree() and Input.is_action_just_pressed("pause_or_cancel"):
        closed.emit()

func take_focus():
    rows[0].grab_focus()

# There is no house to change yet when this is open in the main menu
func apply_graphics():
    if is_instance_valid(Main.game):
        Main.game.apply_graphics()

func add_row(row: Control):
    add_child(row)
    rows.append(row)
    # One highlight, shared by the mouse and the keyboard
    row.mouse_entered.connect(row.grab_focus)

# Up and down go round in a circle, so the keyboard never wanders off into the menu behind
func link_rows():
    for i in range(len(rows)):
        var above: NodePath = rows[i].get_path_to(rows[i - 1])
        var below: NodePath = rows[i].get_path_to(rows[(i + 1) % len(rows)])
        rows[i].focus_neighbor_top = above
        rows[i].focus_previous = above
        rows[i].focus_neighbor_bottom = below
        rows[i].focus_next = below
        rows[i].focus_neighbor_left = ^"."
        rows[i].focus_neighbor_right = ^"."

func add_checkbox(text: String, on: bool, on_change: Callable):
    var checkbox: CheckBox = CheckBox.new()
    checkbox.text = text
    checkbox.button_pressed = on
    checkbox.toggled.connect(on_change)
    add_row(checkbox)

func add_slider(text: String, min_value: float, max_value: float,
        value: float, on_change: Callable):
    var label: Label = Label.new()
    label.text = text
    add_child(label)
    var slider: HSlider = HSlider.new()
    slider.min_value = min_value
    slider.max_value = max_value
    slider.step = 0.05
    slider.value = value
    slider.value_changed.connect(on_change)
    add_row(slider)
