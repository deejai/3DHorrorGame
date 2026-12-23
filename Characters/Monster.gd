extends CharacterBody3D

class_name Ghost

## The demon. Driven by the story director through a small set of commands
## (walk_to, linger, chase, search, stun, despawn) plus its own vision.
## See docs/STORY.md "Ghost action queue".

signal arrived            # finished a walk_to
signal saw_player
signal lost_player        # no vision for LOSE_PLAYER_TIME while chasing
signal caught_player
signal stunned
signal fled               # finished fleeing after a stun and despawned
signal search_finished    # gave up searching after losing the player

enum Mode {INACTIVE, WALK, LINGER, CHASE, SEARCH, STUNNED, FLEE}

const WALK_SPEED: float = 1.0
const CHASE_SPEED_LOW: float = 1.6
const CHASE_SPEED_HIGH: float = 2.2
const FLEE_SPEED: float = 2.6
const LOSE_PLAYER_TIME: float = 5.0
const VISION_RANGE: float = 14.0
const VISION_COS: float = 0.35          # ~140 degree cone
const CATCH_DISTANCE: float = 0.75
const STUN_TIME: float = 2.5
const HEAD_HEIGHT: float = 1.4

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var animation_player: AnimationPlayer = $ladymonstermodel/AnimationPlayer

var is_traversing_door: bool = false
var door_assembly_being_traversed: DoorAssembly = null
var clock: float = 0.0
var door_traversal_points: Array[Vector3]
# How close to the far side counts as through: half a metre past the door
var door_exit_distance: float = 1.0
var active = false

var mode: Mode = Mode.INACTIVE
var speed: float = WALK_SPEED
var high_intensity: bool = false
## While walking, switch to chasing if the player is seen
var interrupt_on_sight: bool = false
var walk_target: Vector3
var mode_time_left: float = 0.0
var last_seen_time: float = -100.0
var last_seen_position: Vector3
var can_catch: bool = true
var sees_player: bool = false
var hide_spot_target: HideSpot = null

var steps: AudioStreamPlayer3D
var voice: AudioStreamPlayer3D
var step_time: float = 0.0
var pain: float = 0.0

func _ready():
    animation_player.get_animation("hovering").loop_mode = Animation.LOOP_LINEAR
    animation_player.play("hovering")
    # Placeholder footsteps and voice (see UtilityScripts/SynthSounds.gd)
    steps = AudioStreamPlayer3D.new()
    steps.unit_size = 4.0
    steps.volume_db = -2.0
    add_child(steps)
    voice = AudioStreamPlayer3D.new()
    voice.unit_size = 5.0
    voice.position.y = HEAD_HEIGHT
    add_child(voice)

# 0.0 is her normal face, 1.0 a full scream
func scream(amount: float):
    for part in find_children("*", "MeshInstance3D", true, false):
        var shape: int = part.find_blend_shape_by_name("scream")
        if shape >= 0:
            part.set_blend_shape_value(shape, amount)

func update_animation(delta):
    var moving: bool = Vector2(velocity.x, velocity.z).length() > 0.2
    var animation: String = "Action" if moving else "hovering"
    if animation_player.current_animation != animation:
        animation_player.play(animation, 0.35)

    # Her legs keep up with her speed, and the flash makes her thrash and scream
    if mode == Mode.STUNNED:
        animation_player.speed_scale = 5.0
    else:
        animation_player.speed_scale = clampf(speed / WALK_SPEED, 1.0, 2.0) if moving else 1.0

    var target_pain: float = 1.0 if mode == Mode.STUNNED else 0.0
    if pain != target_pain:
        pain = move_toward(pain, target_pain, 5.0 * delta)
        scream(pain)

func play_voice(stream: AudioStream):
    voice.stream = stream
    voice.play()

func update_footsteps(delta):
    var moving := Vector2(velocity.x, velocity.z).length() > 0.2
    if not moving:
        step_time = 0.0
        return
    step_time -= delta
    if step_time <= 0.0:
        # What she walks on gives away which room she's in
        steps.stream = SynthSounds.footstep(FloorType.at(position))
        steps.pitch_scale = randf_range(0.85, 1.1)
        steps.play()
        step_time = 0.55 / clampf(speed / WALK_SPEED, 1.0, 2.5)

# Game time, so pausing doesn't make it lose the player
func now() -> float:
    return clock

func _physics_process(delta):
    clock += delta
    if not active:
        return

    update_vision()
    update_mode(delta)

    # stop traversing door and resume normal pathfinding if we made it through the door
    if is_traversing_door:
        var mypos_2d: Vector2 = Vector2(global_position.x, global_position.z)
        var targetpos_2d: Vector2 = Vector2(door_traversal_points[0].x, door_traversal_points[0].z)
        if mypos_2d.distance_to(targetpos_2d) < (door_exit_distance if len(door_traversal_points) == 1 else 0.17):
            door_traversal_points.pop_front()
            # The door is held open until the demon is all the way through
            if door_traversal_points.is_empty():
                door_assembly_being_traversed.being_traversed_by_npc = false
                is_traversing_door = false

    if mode in [Mode.LINGER, Mode.STUNNED]:
        velocity = Vector3.ZERO
    elif is_traversing_door:
        if door_assembly_being_traversed.open_progress > 0.98:
            var dir_3d: Vector3 = global_position.direction_to(door_traversal_points[0])
            velocity = Vector3(dir_3d.x, 0.0, dir_3d.z).normalized() * speed
        else:
            velocity = Vector3.ZERO
    elif nav_agent.is_navigation_finished():
        velocity = Vector3.ZERO
    else:
        velocity = global_position.direction_to(nav_agent.get_next_path_position()) * speed

    if velocity.length() > 0:
        var target_rotation = atan2(velocity.x, velocity.z)
        $ladymonstermodel.rotation.y = lerp_angle($ladymonstermodel.rotation.y, target_rotation, 4.0 * delta)

    move_and_slide()
    update_footsteps(delta)
    update_animation(delta)
    check_catch()

func update_mode(delta):
    var player: Player = Main.game.player
    match mode:
        Mode.WALK:
            nav_agent.target_position = walk_target
            if is_at(walk_target, 0.35):
                mode = Mode.LINGER
                mode_time_left = 0.0
                arrived.emit()
            elif interrupt_on_sight and sees_player:
                chase(false)

        Mode.LINGER:
            if mode_time_left > 0.0:
                mode_time_left -= delta
            if interrupt_on_sight and sees_player:
                chase(false)

        Mode.CHASE:
            if player.is_hidden():
                var spot: HideSpot = player.hide_spot
                # It watched the player climb in: go and get them
                if spot.entered_at - last_seen_time < 0.75 and flat_distance(global_position, spot.global_position) < 8.0:
                    hide_spot_target = spot
                    nav_agent.target_position = spot.global_position
                else:
                    hide_spot_target = null
                    nav_agent.target_position = last_seen_position
            else:
                hide_spot_target = null
                nav_agent.target_position = player.global_position if sees_player else last_seen_position

            if hide_spot_target == null and now() - last_seen_time > LOSE_PLAYER_TIME:
                search(last_seen_position)
                lost_player.emit()

        Mode.SEARCH:
            mode_time_left -= delta
            if sees_player:
                chase(high_intensity)
            elif mode_time_left <= 0.0:
                mode = Mode.LINGER
                mode_time_left = 0.0
                # Standing still after a search, it still notices the player walking past
                interrupt_on_sight = true
                search_finished.emit()
            elif nav_agent.is_navigation_finished():
                var offset := Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
                nav_agent.target_position = last_seen_position + offset

        Mode.STUNNED:
            mode_time_left -= delta
            if mode_time_left <= 0.0:
                flee()

        Mode.FLEE:
            nav_agent.target_position = walk_target
            if is_at(walk_target, 0.5) or nav_agent.is_navigation_finished():
                despawn()
                fled.emit()

func update_vision():
    var player: Player = Main.game.player
    var was_seeing := sees_player
    sees_player = false
    if player.is_hidden() or mode == Mode.STUNNED:
        return
    var eye := global_position + Vector3.UP * HEAD_HEIGHT
    var target: Vector3 = player.camera_node.global_position
    var to_player := target - eye
    if to_player.length() > VISION_RANGE:
        return
    var facing := Vector3(sin($ladymonstermodel.global_rotation.y), 0, cos($ladymonstermodel.global_rotation.y))
    var flat := Vector3(to_player.x, 0, to_player.z).normalized()
    # Very close: it notices you even from behind
    if facing.dot(flat) < VISION_COS and to_player.length() > 1.5:
        return
    var query := PhysicsRayQueryParameters3D.create(eye, target)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty() or hit.collider == player:
        sees_player = true
        last_seen_time = now()
        last_seen_position = player.global_position
        if not was_seeing:
            saw_player.emit()

func check_catch():
    if not can_catch or mode in [Mode.STUNNED, Mode.FLEE, Mode.INACTIVE]:
        return
    var player: Player = Main.game.player
    var target: Vector3 = player.global_position
    if player.is_hidden():
        if hide_spot_target == null or player.hide_spot != hide_spot_target:
            return
        target = hide_spot_target.global_position
    if flat_distance(global_position, target) < CATCH_DISTANCE and absf(global_position.y - target.y) < 1.6:
        # Not through a wall or a closed door
        if not player.is_hidden() and is_wall_between(target):
            return
        can_catch = false
        velocity = Vector3.ZERO
        caught_player.emit()

func is_wall_between(point: Vector3, height: float = 0.4):
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * height, point)
    query.collision_mask = collision_mask
    query.exclude = [get_rid(), Main.game.player.get_rid()]
    return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func flat_distance(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

# The front door is right below the master bedroom, so being on the same floor matters
func is_at(point: Vector3, distance: float):
    return flat_distance(global_position, point) < distance and absf(global_position.y - point.y) < 1.6

# Commands. Positions are local to the Game node, like everything the director places.

func spawn_at(local_position: Vector3):
    position = local_position
    spawn()

func walk_to(local_position: Vector3, look_for_player: bool = false):
    mode = Mode.WALK
    speed = WALK_SPEED
    interrupt_on_sight = look_for_player
    walk_target = get_parent().to_global(local_position)
    nav_agent.target_position = walk_target

func linger(seconds: float, look_for_player: bool = false):
    mode = Mode.LINGER
    mode_time_left = seconds
    interrupt_on_sight = look_for_player

func chase(high: bool):
    mode = Mode.CHASE
    high_intensity = high
    speed = CHASE_SPEED_HIGH if high else CHASE_SPEED_LOW
    last_seen_time = now()
    last_seen_position = Main.game.player.global_position

func search(around_global: Vector3, seconds: float = 8.0):
    mode = Mode.SEARCH
    speed = WALK_SPEED
    last_seen_position = around_global
    mode_time_left = seconds
    nav_agent.target_position = around_global

func stun():
    if mode in [Mode.STUNNED, Mode.FLEE, Mode.INACTIVE]:
        return
    mode = Mode.STUNNED
    mode_time_left = STUN_TIME
    # He can get past her, even in a doorway
    add_collision_exception_with(Main.game.player)
    play_voice(SynthSounds.screech())
    stunned.emit()

## Runs to the flee point (set by the story, defaults to the front door) and vanishes.
var flee_point_local: Vector3 = Vector3(0, 0, 4.0)
func flee():
    # Let go of the door it was coming through, and don't get stuck against the player
    if is_traversing_door:
        door_assembly_being_traversed.being_traversed_by_npc = false
        is_traversing_door = false
    add_collision_exception_with(Main.game.player)
    mode = Mode.FLEE
    speed = FLEE_SPEED
    walk_target = get_parent().to_global(flee_point_local)
    nav_agent.target_position = walk_target

func _on_nav_timer_timeout():
    pass # targets are updated every physics frame in update_mode()

func _on_navigation_agent_3d_link_reached(details):
    var link = details.owner
    if link is DoorNavLink and is_traversing_door == false:
        is_traversing_door = true
        door_assembly_being_traversed = link.door_assembly
        door_assembly_being_traversed.being_traversed_by_npc = true
        door_traversal_points = [details.link_entry_position, details.link_exit_position]
        door_exit_distance = maxf(0.17, flat_distance(link.global_position, details.link_exit_position) - 0.5)

func despawn():
    pain = 0.0
    scream(0.0)
    if is_traversing_door and door_assembly_being_traversed:
        door_assembly_being_traversed.being_traversed_by_npc = false
    is_traversing_door = false
    position.y = -10.0
    set("axis_lock_linear_y", true)
    # The axis lock leaves the physics body where it stood, so switch its shape off.
    # Deferred, because a trigger can call this in the middle of a physics step.
    collision_shape.set_deferred("disabled", true)
    active = false
    mode = Mode.INACTIVE
    sees_player = false

func spawn():
    if position.y < -5.0:
        position.y = 0.3
    set("axis_lock_linear_y", false)
    collision_shape.set_deferred("disabled", false)
    remove_collision_exception_with(Main.game.player)
    active = true
    can_catch = true
    if mode == Mode.INACTIVE:
        mode = Mode.LINGER
        mode_time_left = 0.0
