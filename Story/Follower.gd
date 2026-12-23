extends CharacterBody3D

class_name Follower

## Madeline during the final escape: follows the player around the navmesh.
## A drawn cut-out until there's a character model.

const SPEED: float = 2.6
const KEEP_DISTANCE: float = 1.9
const STEP_TIME: float = 0.42

var nav_agent: NavigationAgent3D
var steps: AudioStreamPlayer3D
var step_cd: float = 0.0

static func create() -> Follower:
    var follower := Follower.new()
    follower.name = "Madeline"
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.22
    capsule.height = 1.6
    shape.shape = capsule
    shape.position.y = 0.8
    follower.add_child(shape)
    var figure: Sprite3D = Placeholder.make_cutout("res://Images/flashbacks/madeline_figure.png", 1.68, true)
    figure.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    # She's flat, so right in front of his eyes she would only be a huge face
    figure.visibility_range_begin = 1.3
    figure.visibility_range_begin_margin = 0.15
    figure.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
    follower.add_child(figure)
    follower.nav_agent = NavigationAgent3D.new()
    follower.nav_agent.path_desired_distance = 0.3
    follower.nav_agent.target_desired_distance = KEEP_DISTANCE
    follower.add_child(follower.nav_agent)
    # So he can hear that she's still behind him
    follower.steps = AudioStreamPlayer3D.new()
    follower.steps.unit_size = 4.0
    follower.steps.volume_db = -6.0
    follower.add_child(follower.steps)
    # Don't block the player in doorways
    follower.collision_layer = 0
    follower.collision_mask = 1
    return follower

func _physics_process(delta):
    var player: Player = Main.game.player
    if not is_on_floor():
        velocity.y -= 9.8 * delta
    nav_agent.target_position = player.global_position
    if global_position.distance_to(player.global_position) > KEEP_DISTANCE and not nav_agent.is_navigation_finished():
        var dir := global_position.direction_to(nav_agent.get_next_path_position())
        velocity.x = dir.x * SPEED
        velocity.z = dir.z * SPEED
    else:
        velocity.x = 0.0
        velocity.z = 0.0
    # Fell behind badly (e.g. after a teleport): catch up
    if global_position.distance_to(player.global_position) > 8.0:
        global_position = player.global_position - player.global_transform.basis.z * -1.0
    move_and_slide()
    update_footsteps(delta)

func update_footsteps(delta):
    step_cd = max(0.0, step_cd - delta)
    if step_cd > 0.0 or Vector2(velocity.x, velocity.z).length() < 0.2:
        return

    step_cd = STEP_TIME
    steps.stream = SynthSounds.footstep(FloorType.at(position))
    steps.pitch_scale = randf_range(1.3, 1.6)
    steps.play()
