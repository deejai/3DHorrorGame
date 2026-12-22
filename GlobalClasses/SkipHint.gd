extends Label

class_name SkipHint

# "[Space] skip" in the corner of the intro and the credits

static func add_to(scene: Node):
    var layer: CanvasLayer = CanvasLayer.new()
    scene.add_child(layer)
    var hint: SkipHint = SkipHint.new()
    layer.add_child(hint)
    hint.theme = preload("res://Fonts/Title.tres")
    hint.add_theme_font_size_override("font_size", 18)
    hint.add_theme_color_override("font_outline_color", Color.BLACK)
    hint.add_theme_constant_override("outline_size", 6)
    hint.modulate = Color(1.0, 1.0, 1.0, 0.6)
    hint.text = "[Space] skip"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    hint.offset_left = -220.0
    hint.offset_right = -20.0
    hint.offset_top = -40.0
    hint.offset_bottom = -14.0
