extends Node3D

class_name DoorAssembly

@export var closed_angle: float = fmod(-32.6 * PI / 180.0, 2.0 * PI)
@export var open_angle_diff: float = fmod(PI / 2.0, 2.0 * PI)
var open_angle: float = fmod(closed_angle + open_angle_diff, 2.0 * PI)

@export var door_node: Node3D
@export var closed_static_body: StaticBody3D
var closed_static_collision_mask: int = 0b0
var closed_static_collision_layer: int = 0b0

enum State {OPENED, CLOSED}
@export var state: State = State.CLOSED
var in_motion: bool = false

@export var open_progress: float = 0.0

@export var required_key_name: String = ""
@export var locked: bool = false
# Something stands in front of it, so there's nothing to try
var blocked: bool = false

const INTERACT_CD: float = 0.5
var interact_cd: float = 0.0

var being_traversed_by_npc: bool = false

const NEARLY_SHUT: float = 0.04 # when it falls into the frame
const SHAKE_ANGLE: float = 0.07
var shake: float = 0.0

@export var locked_noise_player: AudioStreamPlayer = null
@export var unlock_noise_player: AudioStreamPlayer = null

func _ready():
    if locked_noise_player == null:
        locked_noise_player = AudioManager.get_node("MiscSFX/DoorLocked")
    if unlock_noise_player == null:
        unlock_noise_player = AudioManager.get_node("MiscSFX/DoorUnlocked")

    closed_static_collision_mask = closed_static_body.collision_mask
    closed_static_collision_layer = closed_static_body.collision_layer
    update_door_angle()

func _process(delta):
    interact_cd = max(0.0, interact_cd - delta)

    if being_traversed_by_npc:
        if state == State.CLOSED:
            creak(-8.0)
        state = State.OPENED
        if open_progress < 1.0:
            in_motion = true

    if in_motion:
        match state:
            State.OPENED:
                var updated_progress: float = lerp(open_progress, 1.0, 1-pow(0.05, delta))
                if open_progress > .995:
                    open_progress = 1.0
                    in_motion = false
                else:
                    open_progress = updated_progress

                if open_progress > 0.3:
                    closed_static_body.collision_layer = 0

            State.CLOSED:
                var updated_progress: float = lerp(open_progress, 0.0, 1-pow(0.05, delta))
                if open_progress < 0.005:
                    open_progress = 0.0
                    in_motion = false
                else:
                    if open_progress > NEARLY_SHUT and updated_progress <= NEARLY_SHUT:
                        play_from_door(SynthSounds.door_bang(), -22.0, 1.2)
                    open_progress = updated_progress

                if open_progress < 0.3:
                    closed_static_body.collision_layer = closed_static_collision_layer

        update_door_angle()

    if shake > 0.0:
        shake = max(0.0, shake - 3.5 * delta)
        update_door_angle()

func openclose():
    if interact_cd > 0.0:
        return
    else:
        interact_cd = INTERACT_CD
    
    if locked and Main.game.player.use_item(required_key_name):
        unlock_noise_player.play()
        locked = false
        Main.game.player.gui.generate_feedback("The key turns.")

    if locked:
        locked_noise_player.play()
        Main.game.player.gui.generate_feedback("The keys don't fit." if Main.game.player.has_item("set_of_keys") else "It's locked.")
    else:
        in_motion = true
        state = State.OPENED if state == State.CLOSED else State.CLOSED
        if state == State.OPENED:
            creak(-16.0)

func creak(volume_db: float):
    play_from_door(SynthSounds.floor_creak(), volume_db, randf_range(0.5, 0.62))

func get_prompt():
    if state == State.OPENED:
        return "Close"
    if locked and Main.game.player.has_item(required_key_name):
        return "Unlock"
    return "Open"

# Story controls (used by StoryDirector)

func set_open(open: bool):
    state = State.OPENED if open else State.CLOSED
    in_motion = true

func slam():
    set_open(false)
    open_progress = min(open_progress, 0.25)
    play_from_door(SynthSounds.slam())

# Something hits it from the other side. It jumps in its frame but stays shut.
# Up close, anything above about -6 dB sounds the same (the 3D sound is capped).
func bang(volume_db: float = 0.0):
    shake = 1.0
    play_from_door(SynthSounds.door_bang(), volume_db, randf_range(0.9, 1.1))

func play_from_door(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0):
    var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
    sound.stream = stream
    sound.volume_db = volume_db
    sound.pitch_scale = pitch
    sound.unit_size = 6.0
    door_node.add_child(sound)
    sound.play()
    sound.finished.connect(sound.queue_free)

func lock(key_name: String = ""):
    locked = true
    required_key_name = key_name

func unlock():
    locked = false

func update_door_angle():
    door_node.rotation.y = closed_angle + open_angle_diff * open_progress + sin(shake * 40.0) * shake * SHAKE_ANGLE
