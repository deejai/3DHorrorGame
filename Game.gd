extends Node3D

class_name Game

@onready var player: Player = $Player
@onready var ghost: Ghost = $Monster
@onready var environment: Environment = $WorldEnvironment.environment
# Every load of this scene shares one environment, so its own brightness is read once
static var scene_brightness: float = -1.0

var director: StoryDirector

func _ready():
    Main.game = self
    if scene_brightness < 0.0:
        scene_brightness = environment.adjustment_brightness
    AudioManager.ambience_player.play()

    if Main.debug:
        player.speed = 8.0
    else:
        player.speed = player.DEFAULT_SPEED / 2.0

    apply_graphics()

    director = StoryDirector.new(self)
    add_child(director)
    director.start()

func apply_graphics():
    environment.adjustment_brightness = scene_brightness * Settings.brightness
    environment.volumetric_fog_enabled = Settings.fog
    environment.ssao_enabled = Settings.detailed_light
    environment.ssil_enabled = Settings.detailed_light
    environment.glow_enabled = Settings.detailed_light
    get_tree().call_group("lamps", "apply_graphics")
    $Lights/Moon.apply_graphics()
    $Lights/Reflections.visible = Settings.detailed_light
    get_viewport().scaling_3d_scale = Settings.render_scale

func _on_go_upstairs_trigger_entered():
    AudioManager.ambience_player.set_mode(AmbiencePlayer.Mode.WITH_BASS)


func _on_go_upstairs_trigger_exited():
    AudioManager.ambience_player.set_mode(AmbiencePlayer.Mode.MIN)


func _on_go_into_upstairs_bathroom_trigger_entered():
    AudioManager.ambience_player.set_mode(AmbiencePlayer.Mode.MAX)


func _on_go_into_upstairs_bathroom_trigger_exited():
    AudioManager.ambience_player.set_mode(AmbiencePlayer.Mode.WITH_BASS)


func _on_callout_trigger_1_body_entered(body):
    if body is Player:
        GameStateTracker.trigger_event(GameStateTracker.TriggeredEvent.INTRO_CALL_MADDY_1, $CalloutTrigger1)


func _on_callout_trigger_2_body_entered(body):
    if body is Player:
        GameStateTracker.trigger_event(GameStateTracker.TriggeredEvent.INTRO_CALL_MADDY_2, $CalloutTrigger2)


func _on_callout_trigger_3_body_entered(body):
    if body is Player:
        GameStateTracker.trigger_event(GameStateTracker.TriggeredEvent.INTRO_CALL_MADDY_3, $CalloutTrigger3)


func _on_callout_trigger_4_body_entered(body):
    if body is Player:
        GameStateTracker.trigger_event(GameStateTracker.TriggeredEvent.INTRO_CALL_MADDY_4, $CalloutTrigger4)


func _on_first_encounter_trigger_body_entered(_body):
    pass # replaced by the "first_encounter" beat in Story/Act1.gd; the trigger is removed at startup
