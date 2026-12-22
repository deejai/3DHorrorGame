extends Node2D

var car_transition_scene: PackedScene = preload("res://Views/Intro/CarTransition.tscn")

# Madeline's voicemail (Audio/Voice/phonecall_no_street.mp3), times in seconds
const SUBTITLES := [
    [0.0, "Hey Dad, just letting you know I won't be home when you get back."],
    [3.4, "You know that weird house?"],
    [5.8, "I met the girl from there today after school."],
    [8.1, "Her family is really nice and they invited me to dinner."],
    [10.8, "Interesting, right?"],
    [12.6, "Anyways, should be back by 9. Love you."],
    [16.7, "Oh, and for Mom's birthday tomorrow, we should do something special in her memory."],
]

@onready var voicemail: AudioStreamPlayer = $AudioStreamPlayer
var subtitle_label: Label

func _ready():
    SkipHint.add_to(self)
    var layer := CanvasLayer.new()
    add_child(layer)
    subtitle_label = Label.new()
    subtitle_label.theme = preload("res://Fonts/Title.tres")
    subtitle_label.add_theme_font_size_override("font_size", 26)
    subtitle_label.add_theme_color_override("font_outline_color", Color.BLACK)
    subtitle_label.add_theme_constant_override("outline_size", 8)
    subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layer.add_child(subtitle_label)
    subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    subtitle_label.offset_left = 140.0
    subtitle_label.offset_right = -140.0
    subtitle_label.offset_top = -130.0
    subtitle_label.offset_bottom = -40.0

func _process(_delta):
    if not voicemail.playing:
        subtitle_label.text = ""
        return
    var t := voicemail.get_playback_position()
    for line in SUBTITLES:
        if t >= line[0]:
            subtitle_label.text = "Madeline: " + line[1]

func _on_timer_timeout():
    Main.transition_node.transition_to(car_transition_scene)

func _input(event: InputEvent):
    if event is InputEventMouseButton or event.is_action_pressed("ui_accept"):
        Main.transition_node.transition_to(car_transition_scene)
