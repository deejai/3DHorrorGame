extends Node2D

var time_elapsed: float = 0.0

var house_scene: PackedScene = preload("res://Game.tscn")
# Each name comes up, stays long enough to read and goes: six of them in about 17 seconds
enum TextFade {OUT, IN, HOLD, WAIT}
var text_fade: TextFade = TextFade.WAIT
var text_fade_wait_timer: float = 1.0
const FADE_IN_SPEED: float = 1.8
const FADE_OUT_SPEED: float = 2.2
const HOLD_TIME: float = 1.5
const GAP_TIME: float = 0.2

var credits_playing: bool = true
var credits_index: int = 0
@onready var credits_array: Array[CanvasItem] = [
    $Credits/GameTitle,
    $Credits/CreditMark,
    $Credits/CreditSam,
    $Credits/Credit4v,
    $Credits/CreditCorndog,
    $Credits/CreditDave,
]

var leaving: bool = false

func _ready():
    SkipHint.add_to(self)
    for label in credits_array:
        label.modulate.a = 0.0
        label.visible = true

func _process(delta):
    # Slowly drawing nearer
    $Street.scale += Vector2.ONE * 0.0025 * delta

    if credits_playing:
        match text_fade:
            TextFade.IN:
                credits_array[credits_index].modulate.a += FADE_IN_SPEED * delta
                if credits_array[credits_index].modulate.a >= 1.0:
                    text_fade_wait_timer = HOLD_TIME
                    text_fade = TextFade.HOLD

            TextFade.HOLD:
                text_fade_wait_timer -= delta
                if text_fade_wait_timer <= 0:
                    text_fade = TextFade.OUT

            TextFade.OUT:
                credits_array[credits_index].modulate.a -= FADE_OUT_SPEED * delta
                if credits_array[credits_index].modulate.a <= 0.0:
                    credits_index += 1
                    if credits_index >= credits_array.size():
                        credits_playing = false
                        $GoToNextSceneTimer.start()
                    else:
                        text_fade_wait_timer = GAP_TIME
                        text_fade = TextFade.WAIT

            TextFade.WAIT:
                text_fade_wait_timer -= delta
                if text_fade_wait_timer <= 0:
                    text_fade = TextFade.IN

    time_elapsed += delta
    if time_elapsed > 5.5:
        $CarSounds.volume_db -= 6.5 * delta
    if leaving:
        $BackgroundMusic.volume_db -= 15.0 * delta

func _input(event):
    if event is InputEventMouseButton or event.is_action_pressed("ui_accept"):
        leave()

func leave():
    # Still fading in, or already on the way out
    if Main.transition_node.mouse_screen.visible:
        return

    leaving = true
    Main.transition_node.transition_to(house_scene)


func _on_background_music_delay_start_timeout():
    $BackgroundMusic.play()


func _on_go_to_next_scene_timer_timeout():
    leave()
