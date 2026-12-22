extends CanvasLayer

# HUD for the player. The labels and overlays below the feedback label are
# built in code so they don't depend on Player.tscn.

const TITLE_THEME = preload("res://Fonts/Title.tres")

@onready var feedback_label: Label = $FeedbackLabel

var prompt_label: Label
var objective_label: Label
var subtitle_label: Label
var flash_rect: ColorRect
var hiding_rect: ColorRect
var fade_rect: ColorRect
var center_label: Label
var photo_back: ColorRect
var photo_rect: TextureRect

var subtitle_time_left: float = 0.0

func _ready():
    prompt_label = make_label(20, HORIZONTAL_ALIGNMENT_CENTER)
    prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    prompt_label.position.y += 40
    prompt_label.size.x = 600
    prompt_label.position.x -= 300

    objective_label = make_label(20, HORIZONTAL_ALIGNMENT_LEFT)
    objective_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    objective_label.position = Vector2(24, 20)
    objective_label.modulate = Color(1, 1, 1, 0.8)

    subtitle_label = make_label(24, HORIZONTAL_ALIGNMENT_CENTER)
    subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    subtitle_label.offset_left = 140.0
    subtitle_label.offset_right = -140.0
    subtitle_label.offset_top = -150.0
    subtitle_label.offset_bottom = -70.0
    subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    hiding_rect = make_overlay(Color(0, 0, 0, 0.3))
    hiding_rect.visible = false
    # Behind the text, so objectives and subtitles stay readable while hidden
    move_child(hiding_rect, 0)
    photo_back = make_overlay(Color(0, 0, 0, 0.7))
    photo_back.visible = false
    photo_rect = TextureRect.new()
    photo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    photo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    photo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    photo_rect.anchor_top = 0.08
    photo_rect.anchor_bottom = 0.78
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

func set_objective(text: String):
    objective_label.text = text

func show_subtitle(text: String, duration: float):
    subtitle_label.text = text
    subtitle_time_left = duration

# Holds a photo up to the camera. Call it with null to put the photo away.
func show_photo(picture: Texture2D):
    photo_rect.texture = picture
    photo_rect.visible = picture != null
    photo_back.visible = picture != null

func set_hiding(on: bool):
    hiding_rect.visible = on

func flash_screen():
    flash_rect.visible = true
    flash_rect.color.a = 1.0
    var tween := create_tween()
    tween.tween_property(flash_rect, "color:a", 0.0, 0.6)
    tween.tween_callback(func(): flash_rect.visible = false)

func fade_to_black(duration: float, text: String = "") -> Tween:
    fade_rect.visible = true
    center_label.text = text
    center_label.visible = text != ""
    var tween := create_tween()
    tween.tween_property(fade_rect, "color:a", 1.0, duration)
    return tween
