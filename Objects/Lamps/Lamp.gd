extends Node3D

class_name Lamp

# Anything in the house that gives light. It flickers in its own way, and falters when the demon is close.

enum Flicker {STEADY, CANDLE, FAILING, TELEVISION}

@export var flicker: Flicker = Flicker.STEADY
@export var swing_angle: float = 0.0 # degrees, for a bulb on a cord
@export var seen_from_afar: bool = false # the street lamp and the porch light, lit from any distance even on weak graphics
@export var over_the_stairs: bool = false # seen from both storeys
@export var light: Light3D
@export var glowing_parts: Array[MeshInstance3D]

@onready var full_energy: float = light.light_energy
@onready var full_reach: float = light.distance_fade_begin
@onready var full_fade: float = light.distance_fade_length
@onready var full_glint: float = light.light_specular
@onready var full_pattern: Texture2D = light.light_projector

# On weak graphics only the lamps close by are lit
const SHORT_REACH: float = 5.0
const SHORT_FADE: float = 1.5
# And without shadows nothing stops their light at the floor, so they go out when he's on the other storey
const STOREY_FADE_SPEED: float = 2.0
# A table lamp that has lost the pattern of its shade is too bright at the sides
const NO_PATTERN_LEVEL: float = 0.6
const DEMON_DISTANCE: float = 7.0
# How much every lamp in the house falters when the demon is furious, wherever she is
static var rage: float = 0.0
const FALTER_TIME: float = 0.06
const SWING_SPEED: float = 1.3

# The story puts lamps out, and on again
var out: bool = false
var time_elapsed: float = 0.0
var falter_cd: float = 0.0
var falter: float = 1.0
var failing_cd: float = 3.0
var glow_energy: Array[float] = []
var storey_level: float = 1.0
var pattern_level: float = 1.0

func _ready():
    add_to_group("lamps")
    time_elapsed = randf() * 20.0
    for part in glowing_parts:
        # Each lamp dims on its own, so it needs its own copy
        part.material_override = part.get_active_material(0).duplicate()
        glow_energy.append(part.material_override.emission_energy_multiplier)
    apply_graphics()

func apply_graphics():
    light.shadow_enabled = Settings.detailed_light
    var all_the_way: bool = Settings.detailed_light or seen_from_afar
    light.distance_fade_begin = full_reach if all_the_way else SHORT_REACH
    light.distance_fade_length = full_fade if all_the_way else SHORT_FADE
    # Without shadows its glint shows on the walls and ceilings of other rooms
    light.light_specular = full_glint if Settings.detailed_light else 0.0
    # The pattern a lampshade throws only works with shadows. Without them the lamp gives next to no light.
    light.light_projector = full_pattern if Settings.detailed_light else null
    pattern_level = NO_PATTERN_LEVEL if full_pattern and not Settings.detailed_light else 1.0

func _process(delta):
    time_elapsed += delta
    falter_cd = max(0.0, falter_cd - delta)
    failing_cd = max(0.0, failing_cd - delta)

    if swing_angle > 0.0:
        rotation_degrees.x = sin(time_elapsed * SWING_SPEED) * swing_angle
        rotation_degrees.z = sin(time_elapsed * SWING_SPEED * 0.77) * swing_angle * 0.5

    if falter_cd == 0.0:
        falter_cd = FALTER_TIME
        falter = get_falter()

    var level: float = falter
    if flicker == Flicker.CANDLE:
        level *= 0.88 + 0.08 * sin(time_elapsed * 7.3) + 0.06 * sin(time_elapsed * 17.1 + 2.0) * sin(time_elapsed * 2.9)

    if out:
        level = 0.0

    storey_level = move_toward(storey_level, 0.0 if is_a_storey_away() else 1.0, STOREY_FADE_SPEED * delta)
    light.light_energy = full_energy * level * storey_level * pattern_level
    for i in range(len(glowing_parts)):
        glowing_parts[i].material_override.emission_energy_multiplier = glow_energy[i] * level

func is_a_storey_away():
    if Settings.detailed_light or seen_from_afar or over_the_stairs or not is_instance_valid(Main.game):
        return false

    # From the stairs he can already see the landing, but no longer the rooms below
    var height: float = Main.game.player.position.y
    return height > 1.6 if position.y < 2.45 else height < 1.0

# How bright the lamp is until the next flicker
func get_falter():
    var level: float = 1.0
    if flicker == Flicker.TELEVISION:
        level = randf_range(0.55, 1.0)
    elif flicker == Flicker.FAILING:
        if failing_cd == 0.0:
            failing_cd = randf_range(2.0, 9.0)
        # The last moments before the next long steady spell
        if failing_cd < 0.7:
            level = 1.0 if randf() < 0.45 else 0.12

    var fear: float = get_fear()
    if fear > 0.0 and randf() < 0.35 + fear * 0.4:
        level *= 1.0 - fear * randf_range(0.5, 0.95)
    return level

# 0 when the demon is far away, 1 when she is right here
func get_fear():
    if not is_instance_valid(Main.game) or Main.game.ghost.mode == Ghost.Mode.INACTIVE:
        return rage

    var distance: float = global_position.distance_to(Main.game.ghost.global_position)
    return max(rage, clampf(1.0 - distance / DEMON_DISTANCE, 0.0, 1.0))
