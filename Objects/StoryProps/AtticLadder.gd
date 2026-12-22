extends Node3D

class_name AtticLadder

signal landed

# A hatch in the ceiling. The hatch swings down, then the ladder slides out of it to the floor.

@export var open_angle: float = 1.13
@export var slide_length: float = 0.7

@onready var hatch: Node3D = $Hatch
@onready var hole: MeshInstance3D = $Hole
@onready var candlelight: OmniLight3D = $Candlelight
@onready var candlelight_energy: float = candlelight.light_energy
@onready var sections: Array[Node3D] = [$Hatch/Section1, $Hatch/Section2, $Hatch/Section3]

const OPEN_TIME: float = 1.7
const SWING_PART: float = 0.55 # the rest of the time the ladder slides
var time_open: float = 0.0
var opening: bool = false

func _ready():
    update_ladder()

func _process(delta):
    if not opening:
        return

    time_open = min(OPEN_TIME, time_open + delta)
    update_ladder()
    if time_open == OPEN_TIME:
        opening = false
        landed.emit()

func open():
    opening = true

# For resuming after the player has already pulled it down
func set_open():
    time_open = OPEN_TIME
    update_ladder()

func update_ladder():
    var progress: float = time_open / OPEN_TIME
    var swing: float = smoothstep(0.0, SWING_PART, progress)
    var slide: float = smoothstep(SWING_PART, 1.0, progress)
    hatch.rotation.x = open_angle * swing
    hole.visible = swing > 0.0
    # The candles up there shine through the gap
    candlelight.visible = swing > 0.0
    candlelight.light_energy = candlelight_energy * swing
    for i in range(len(sections)):
        # Folded away above the ceiling until the hatch opens
        sections[i].visible = progress > 0.0
        sections[i].position.z = slide_length * i * slide
