extends CanvasLayer

class_name FlashbackPlayer

## Full-screen flashback: sepia still images with a slow push-in, voice lines
## and subtitles. The game is paused while it plays.
##
## Two data formats (see Story/Flashbacks.gd):
## - "lines": played one after another. A line is [speaker, text] (subtitle only,
##   for parts nobody has recorded yet) or [speaker, text, clip_path, from, to]
##   (plays that slice of a voice take).
## - "track": one pre-mixed audio file plus "subs" = [[time, speaker, text], ...].
##   "image_times" = {seconds: image index} switches pictures during the track.

signal finished

const SEPIA_SHADER = """
shader_type canvas_item;
uniform float amount = 0.85;
uniform float vignette = 0.75;
uniform float grain = 0.06;
uniform float time_offset = 0.0;
float rand(vec2 co) { return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
    vec4 c = texture(TEXTURE, UV);
    float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    vec3 sepia = vec3(g * 1.07, g * 0.88, g * 0.66);
    c.rgb = mix(c.rgb, sepia, amount);
    float d = distance(UV, vec2(0.5));
    c.rgb *= smoothstep(0.85, 0.85 - vignette * 0.6, d);
    c.rgb += (rand(UV * (TIME + time_offset)) - 0.5) * grain;
    COLOR = c;
}
"""

const TITLE_THEME = preload("res://Fonts/Title.tres")
const SECONDS_PER_CHAR: float = 0.065
const MIN_LINE_TIME: float = 1.6

## Automated tests set this high to skip through flashbacks
static var test_speed: float = 1.0

var background: ColorRect
var image_rect: TextureRect
var art_note_label: Label
var subtitle_label: Label
var hint_label: Label
var fade_rect: ColorRect
var voice: AudioStreamPlayer
var skip_line: bool = false
var line_timer: Timer

func _ready():
    layer = 50
    process_mode = Node.PROCESS_MODE_ALWAYS

    background = ColorRect.new()
    background.color = Color(0.06, 0.05, 0.04)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    image_rect = TextureRect.new()
    image_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    var material := ShaderMaterial.new()
    var shader := Shader.new()
    shader.code = SEPIA_SHADER
    material.shader = shader
    image_rect.material = material
    add_child(image_rect)

    art_note_label = make_label(26)
    art_note_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    art_note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    art_note_label.modulate = Color(0.95, 0.85, 0.65, 0.85)

    subtitle_label = make_label(28)
    subtitle_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    subtitle_label.offset_left = 140.0
    subtitle_label.offset_right = -140.0
    subtitle_label.offset_top = -140.0
    subtitle_label.offset_bottom = -40.0

    hint_label = make_label(16)
    hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    hint_label.offset_left = -260.0
    hint_label.offset_right = -20.0
    hint_label.offset_top = -36.0
    hint_label.offset_bottom = -12.0
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    hint_label.modulate = Color(1, 1, 1, 0.5)
    hint_label.text = "[Space] skip line"

    fade_rect = ColorRect.new()
    fade_rect.color = Color(0, 0, 0, 1)
    fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(fade_rect)

    voice = AudioStreamPlayer.new()
    voice.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(voice)

    # Without it there is dead silence between the lines, and where nobody has recorded one yet
    var film: AudioStreamPlayer = AudioStreamPlayer.new()
    film.stream = SynthSounds.old_film()
    film.volume_db = -18.0
    add_child(film)
    film.play()

    line_timer = Timer.new()
    line_timer.one_shot = true
    line_timer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(line_timer)

func make_label(font_size: int) -> Label:
    var label := Label.new()
    label.theme = TITLE_THEME
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_outline_color", Color.BLACK)
    label.add_theme_constant_override("outline_size", 18)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(label)
    return label

func _input(event):
    if event.is_action_pressed("ui_accept"):
        skip_line = true
        line_timer.stop()
        line_timer.timeout.emit()
        get_viewport().set_input_as_handled()

func play(data: Dictionary) -> void:
    Main.in_cutscene = true
    get_tree().paused = true
    show_image(data, 0)
    if data.has("track"):
        hint_label.text = "[Space] skip scene"

    var tween := create_tween()
    tween.tween_property(fade_rect, "color:a", 0.0, 1.2 / test_speed)
    await tween.finished

    if data.has("track"):
        await play_track(data)
    else:
        for i in range(data.lines.size()):
            if data.has("image_at") and data.image_at.has(i):
                show_image(data, data.image_at[i])
            await play_line(data.lines[i])

    subtitle_label.text = ""
    tween = create_tween()
    tween.tween_property(fade_rect, "color:a", 1.0, 1.0 / test_speed)
    await tween.finished
    get_tree().paused = false
    Main.in_cutscene = false
    finished.emit()
    queue_free()

func show_image(data: Dictionary, index: int):
    var images: Array = data.get("images", [])
    if index < images.size() and ResourceLoader.exists(images[index]):
        image_rect.texture = load(images[index])
        art_note_label.text = ""
    else:
        image_rect.texture = null
        art_note_label.text = "[ART PLACEHOLDER]\n" + data.get("art_note", data.get("title", ""))
    # The next picture of the same scene carries on from where the first one has got to
    if image_rect.texture and index == 0:
        image_rect.pivot_offset = get_viewport().get_visible_rect().size / 2.0
        image_rect.scale = Vector2.ONE
        var push := create_tween()
        push.tween_property(image_rect, "scale", Vector2(1.08, 1.08), 20.0)

func format_line(speaker: String, text: String) -> String:
    if speaker == "":
        return "(" + text + ")"
    return speaker + ": " + text

func play_line(line: Array) -> void:
    skip_line = false
    var speaker: String = line[0]
    var text: String = line[1]
    # A line without text leaves the picture to speak for itself
    subtitle_label.text = format_line(speaker, text) if text != "" else ""
    var duration: float = max(MIN_LINE_TIME, text.length() * SECONDS_PER_CHAR)
    if line.size() >= 5 and ResourceLoader.exists(line[2]):
        voice.stream = load(line[2])
        voice.volume_db = Flashbacks.VOLUME.get(line[2], 0.0)
        if line.size() > 5:
            voice.volume_db += line[5]
        var from: float = line[3]
        duration = float(line[4]) - from
        voice.play(from)
    line_timer.start((duration + 0.25) / test_speed)
    await line_timer.timeout
    voice.stop()

func play_track(data: Dictionary) -> void:
    skip_line = false
    voice.stream = load(data.track)
    voice.volume_db = Flashbacks.VOLUME.get(data.track, 0.0)
    voice.play()
    var subs: Array = data.get("subs", [])
    var image_times: Dictionary = data.get("image_times", {}).duplicate()
    var index := 0
    while voice.playing:
        var t := voice.get_playback_position()
        while index < subs.size() and subs[index][0] <= t:
            subtitle_label.text = format_line(subs[index][1], subs[index][2])
            index += 1
        for time in image_times.keys():
            if time <= t:
                show_image(data, image_times[time])
                image_times.erase(time)
        if skip_line or test_speed > 1.0:
            break
        await get_tree().process_frame
    voice.stop()
