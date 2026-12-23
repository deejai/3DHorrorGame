extends DirectionalLight3D

class_name Moon

# The moon, and a storm far away. Now and then its lightning comes in through the windows, and thunder follows.

@export var flash_energy: float = 1.8
@export var min_wait: float = 35.0
@export var max_wait: float = 95.0

@onready var thunder: AudioStreamPlayer = $Thunder
@onready var full_energy: float = light_energy
@onready var moon_color: Color = light_color
@onready var environment: Environment = get_world_3d().environment

# On weak graphics the moon casts no shadows, and then it would shine straight through the walls.
# So it only lights what is outside: these parts of the house, on a layer of their own. (The "Fridge" is the air conditioner.)
const EVERYTHING: int = 0xFFFFF
const OUTDOORS: int = 1 << 10
const OUTDOOR_PARTS: Array[String] = ["Yard", "FenceNodes", "Playgroundequipment", "Fridge", "Gardenhoe", "Gardenhosemounted",
    "Trashcan", "Sewagehole", "Box wood 1", "FrontDoor", "GlassWindowDoor",
    "HouseSkeleton/horror_single_family_home_v3_gutted/house_outer_walls_outside", "HouseSkeleton/horror_single_family_home_v3_gutted/Roof"]

const FLASH_TIME: float = 0.75
const FLASH_COLOR: Color = Color(0.82, 0.88, 1.0)
const SKY_BRIGHTNESS: float = 3.5
# The rooms light up too, even those the moon doesn't reach. The first is the value in Game.tscn.
const CALM_AMBIENT: float = 0.33
const FLASH_AMBIENT: float = 1.1
var flash_time_left: float = 0.0
var lightning_cd: float = 0.0
var thunder_cd: float = -1.0

func _ready():
    lightning_cd = randf_range(min_wait, max_wait) * 0.6
    thunder.stream = SynthSounds.thunder()
    mark_outdoors()
    apply_graphics()
    show_flash(0.0)

func apply_graphics():
    shadow_enabled = Settings.detailed_light
    light_cull_mask = EVERYTHING if Settings.detailed_light else OUTDOORS

func mark_outdoors():
    var house: Node = get_node("../../NavigationRegion3D/House")
    for part in OUTDOOR_PARTS:
        if not house.has_node(part):
            printerr("Moon: no such part of the house: ", part)
            continue
        var node: Node = house.get_node(part)
        if node is GeometryInstance3D:
            node.layers |= OUTDOORS
        for mesh in node.find_children("*", "GeometryInstance3D", true, false):
            mesh.layers |= OUTDOORS
    for board in house.get_node("Trim").get_children():
        if board.name.begins_with("Outside"):
            board.layers |= OUTDOORS

func _process(delta):
    lightning_cd = max(0.0, lightning_cd - delta)
    if lightning_cd == 0.0:
        strike()

    if thunder_cd > 0.0:
        thunder_cd = max(0.0, thunder_cd - delta)
        if thunder_cd == 0.0:
            thunder.play()

    if flash_time_left > 0.0:
        flash_time_left = max(0.0, flash_time_left - delta)
        show_flash(get_flash_level(1.0 - flash_time_left / FLASH_TIME))

func strike():
    lightning_cd = randf_range(min_wait, max_wait)
    flash_time_left = FLASH_TIME
    thunder_cd = randf_range(1.6, 4.5)
    thunder.volume_db = randf_range(-15.0, -9.0)

# Lightning stutters: a short flash, darkness, and a longer one that dies away
func get_flash_level(progress: float):
    if progress < 0.12:
        return 0.6
    if progress < 0.26:
        return 0.08
    return pow(1.0 - (progress - 0.26) / 0.74, 2.0)

func show_flash(level: float):
    light_energy = full_energy + flash_energy * level
    light_color = moon_color.lerp(FLASH_COLOR, level)
    environment.background_energy_multiplier = 1.0 + SKY_BRIGHTNESS * level
    environment.ambient_light_energy = CALM_AMBIENT + FLASH_AMBIENT * level
