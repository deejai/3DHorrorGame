extends CanvasLayer

# HUD for the player. The labels and overlays below the feedback label are
# built in code so they don't depend on Player.tscn.

const TITLE_THEME = preload("res://Fonts/Title.tres")

@onready var feedback_label: Label = $FeedbackLabel
@onready var crosshair: TextureRect = $TextureRect

var prompt_label: Label
var objective_label: Label
var objective_shade: TextureRect
var notice: Control
var notice_label: Label
var notice_line: TextureRect
var hint_label: Label
var subtitle_label: Label
var flash_rect: ColorRect
var hiding_rect: TextureRect
var fade_rect: ColorRect
var center_label: Label
var photo_back: ColorRect
var photo_rect: TextureRect

var subtitle_time_left: float = 0.0

# A new objective is announced in the middle and then goes to the corner.
# An urgent one stays in the middle until the danger is over.
const NOTICE_TIME: float = 3.5
const URGENT_COLOR: Color = Color(1.0, 0.8, 0.74)
var notice_time_left: float = 0.0
var objective_urgent: bool = false
var heart_time: float = 0.0

const PROMPT_HEIGHT: float = 364.0
const HIDING_PROMPT_HEIGHT: float = 574.0
const HIDING_PROMPT_TIME: float = 5.0
var hiding_prompt_time_left: float = 0.0
var hiding: bool = false

# Controls the player hasn't been told about yet, as [name, text]
const HINT_TIME: float = 8.0
var hints: Array = []
var hint_time_left: float = HINT_TIME

func _ready():
    feedback_label.add_theme_color_override("font_outline_color", Color.BLACK)
    feedback_label.add_theme_constant_override("outline_size", 6)

    prompt_label = make_label(20, HORIZONTAL_ALIGNMENT_CENTER)
    prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    prompt_label.size.x = 600
    prompt_label.position = Vector2(276, PROMPT_HEIGHT)

    objective_shade = make_shade(0.55)
    objective_shade.position = Vector2(-330, -36)
    objective_shade.size = Vector2(760, 140)
    objective_label = make_label(24, HORIZONTAL_ALIGNMENT_LEFT)
    objective_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    objective_label.position = Vector2(24, 18)
    objective_label.modulate.a = 0.0
    make_notice()

    hint_label = make_label(20, HORIZONTAL_ALIGNMENT_CENTER)
    hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    hint_label.size.x = 700
    hint_label.position = Vector2(226, HIDING_PROMPT_HEIGHT)
    hint_label.modulate.a = 0.0

    subtitle_label = make_label(24, HORIZONTAL_ALIGNMENT_CENTER)
    subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    subtitle_label.offset_left = 140.0
    subtitle_label.offset_right = -140.0
    subtitle_label.offset_top = -150.0
    subtitle_label.offset_bottom = -70.0
    subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    # Darkness closing in from the corners
    hiding_rect = make_shade(0.05, 0.65)
    hiding_rect.texture.fill_to = Vector2(1.0, 1.0)
    hiding_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hiding_rect.visible = false
    # Behind the text, so objectives and subtitles stay readable while hidden
    move_child(hiding_rect, 0)
    photo_back = make_overlay(Color(0, 0, 0, 0.7))
    photo_back.visible = false
    photo_rect = TextureRect.new()
    photo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    photo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    photo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    photo_rect.anchor_top = 0.05
    photo_rect.anchor_bottom = 0.73
    photo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    photo_rect.visible = false
    add_child(photo_rect)
    flash_rect = make_overlay(Color(1, 1, 1, 0))
    fade_rect = make_overlay(Color(0, 0, 0, 0))
    # Subtitles stay readable over a fade to black
    move_child(subtitle_label, get_child_count() - 1)

    center_label = make_label(48, HORIZONTAL_ALIGNMENT_CENTER)
    center_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    center_label.visible = false

func _process(delta):
    if subtitle_time_left > 0.0:
        subtitle_time_left -= delta
        if subtitle_time_left <= 0.0:
            subtitle_label.text = ""

    # Text that comes up behind a fade from black would be missed
    if not Main.transition_node.mouse_screen.visible:
        update_objective(delta)
        update_hints(delta)
    update_hiding_prompt(delta)

func update_objective(delta):
    # It waits while he looks at a photo
    var waiting: bool = objective_label.text == "" or photo_rect.visible
    if not waiting:
        notice_time_left = max(0.0, notice_time_left - delta)
    var announcing: bool = not waiting and (objective_urgent or notice_time_left > 0.0)
    fade(notice, 1.0 if announcing else 0.0, 2.5 * delta)
    fade(objective_label, 0.0 if announcing or waiting else 1.0, 2.5 * delta)
    objective_shade.modulate.a = objective_label.modulate.a

    # The line under an urgent one beats like a heart
    heart_time = fmod(heart_time + delta, 0.9)
    notice_line.modulate.a = 1.0 - 0.6 * heart_time / 0.9 if objective_urgent else 0.0

func update_hints(delta):
    var showing: bool = not hints.is_empty() and not hiding and not photo_rect.visible
    # One thing at a time: "Picked up the hatchet" goes first
    if hint_label.modulate.a == 0.0 and feedback_label.visible:
        return
    if showing and hint_label.modulate.a == 0.0 and hint_label.text != hints[0][1]:
        hint_label.text = hints[0][1]
        hint_time_left = HINT_TIME
    showing = showing and hint_label.text == hints[0][1]
    fade(hint_label, 0.85 if showing else 0.0, 1.2 * delta)
    if not showing:
        return

    hint_time_left -= delta
    if hint_time_left <= 0.0:
        hints.pop_front()

# It goes away after a moment, and comes back when he tries to move or gets a new objective
func update_hiding_prompt(delta):
    if Input.get_vector("strafe_left", "strafe_right", "move_forward", "move_backward") != Vector2.ZERO:
        hiding_prompt_time_left = HIDING_PROMPT_TIME
    hiding_prompt_time_left = max(0.0, hiding_prompt_time_left - delta)
    fade(prompt_label, 0.0 if hiding and hiding_prompt_time_left == 0.0 else 1.0, 2.0 * delta)

func fade(thing: CanvasItem, alpha: float, step: float):
    thing.modulate.a = move_toward(thing.modulate.a, alpha, step)

func make_notice():
    notice = Control.new()
    notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
    notice.modulate.a = 0.0
    add_child(notice)
    var shade: TextureRect = make_shade(0.75)
    shade.position = Vector2(46, 0)
    shade.size = Vector2(1060, 200)
    shade.reparent(notice)

    notice_label = make_label(36, HORIZONTAL_ALIGNMENT_CENTER)
    notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    notice_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    notice_label.position = Vector2(196, 40)
    notice_label.size = Vector2(760, 86)
    notice_label.reparent(notice)

    notice_line = make_shade(1.0)
    notice_line.texture.gradient.set_color(0, Color(0.8, 0.05, 0.04, 1.0))
    notice_line.texture.gradient.set_color(1, Color(0.8, 0.05, 0.04, 0.0))
    notice_line.position = Vector2(396, 130)
    notice_line.size = Vector2(360, 5)
    notice_line.reparent(notice)

# A soft dark patch, so that text stays readable on pale wallpaper
func make_shade(middle: float, edge: float = 0.0):
    var gradient: Gradient = Gradient.new()
    gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
    gradient.set_color(0, Color(0.0, 0.0, 0.0, middle))
    gradient.set_color(1, Color(0.0, 0.0, 0.0, edge))
    gradient.set_offset(0, 0.2)
    var texture: GradientTexture2D = GradientTexture2D.new()
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1.0, 0.5)
    texture.width = 256
    texture.height = 256
    var shade: TextureRect = TextureRect.new()
    shade.texture = texture
    shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    return shade

func make_label(font_size: int, align: HorizontalAlignment) -> Label:
    var label := Label.new()
    label.theme = TITLE_THEME
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_outline_color", Color.BLACK)
    label.add_theme_constant_override("outline_size", 6)
    label.horizontal_alignment = align
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(label)
    return label

func make_overlay(color: Color) -> ColorRect:
    var rect := ColorRect.new()
    rect.color = color
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    rect.visible = color.a > 0.0
    add_child(rect)
    return rect

func generate_feedback(text: String):
    feedback_label.generate_feedback(text)

func set_prompt(text: String):
    prompt_label.text = text

func set_objective(text: String, urgent: bool = false):
    if text == objective_label.text and urgent == objective_urgent:
        return

    objective_label.text = text
    objective_urgent = urgent
    hiding_prompt_time_left = HIDING_PROMPT_TIME
    if text == "":
        return

    notice_label.text = text
    notice_label.modulate = URGENT_COLOR if urgent else Color.WHITE
    notice.modulate.a = 0.0
    notice_time_left = NOTICE_TIME

# Teaches a control, once per game. It goes away by itself, or when the player has used it.
func show_hint(hint: String, text: String):
    if GameStateTracker.flags.get("hint_" + hint, false):
        return

    hints.append([hint, text])
    remember_hint(hint)

func hint_used(hint: String):
    hints = hints.filter(func(waiting): return waiting[0] != hint)
    remember_hint(hint)

func remember_hint(hint: String):
    if not GameStateTracker.flags.get("hint_" + hint, false):
        GameStateTracker.flags["hint_" + hint] = true
        GameStateTracker.save_game_state()

func show_subtitle(text: String, duration: float):
    subtitle_label.text = text
    subtitle_time_left = duration

# Holds a photo up to the camera. Call it with null to put the photo away.
func show_photo(picture: Texture2D):
    photo_rect.texture = picture
    photo_rect.visible = picture != null
    photo_back.visible = picture != null

# Text showing through an open menu makes both hard to read
func show_text(on: bool):
    for text in [prompt_label, objective_label, objective_shade, notice, hint_label, subtitle_label]:
        text.visible = on
    crosshair.visible = on and not hiding
    # Its own visible means that there's something to say
    feedback_label.self_modulate.a = 1.0 if on else 0.0

func set_hiding(on: bool):
    hiding = on
    hiding_rect.visible = on
    crosshair.visible = not on
    # Out of the way of what he's hiding from
    prompt_label.position.y = HIDING_PROMPT_HEIGHT if on else PROMPT_HEIGHT
    hiding_prompt_time_left = HIDING_PROMPT_TIME

func flash_screen(seconds: float = 0.6):
    flash_rect.visible = true
    flash_rect.color.a = 1.0
    var tween := create_tween()
    tween.tween_property(flash_rect, "color:a", 0.0, seconds)
    tween.tween_callback(func(): flash_rect.visible = false)

func fade_to_black(duration: float, text: String = "") -> Tween:
    fade_rect.visible = true
    center_label.text = text
    center_label.visible = text != ""
    var tween := create_tween()
    tween.tween_property(fade_rect, "color:a", 1.0, duration)
    return tween
