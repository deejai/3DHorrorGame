extends "res://tests/StoryPlaythrough.gd"

# The same story bot, but it plays with the real controls: it walks, opens doors,
# aims and presses E. It reports every place a real player couldn't get through.
#
#   godot --headless --path . res://tests/WalkingPlaythrough.tscn --fixed-fps 60

const REACH: float = 1.9
const GIVE_UP_TIME: float = 40.0

var problems: int = 0
var goal: Vector3
var planned_goal: Vector3
var human_map: RID
var human_region: RID
var bakes: int = 0
var stuck_log: Array = []
var trace: Array = []
var trace_time: float = 0.0
var rebaked: bool = false
var replan_after_path: bool = false
var goal_node: Node3D = null
var walking: bool = false
var walk_time: float = 0.0
var path: PackedVector3Array = PackedVector3Array()
var path_index: int = 0
var stuck_time: float = 0.0
var stuck_count: int = 0
var aim_time: float = 0.0
var last_position: Vector3
var escape_time: float = 0.0
var escape_direction: Vector3
var use_frames: int = 0
var flash_frames: int = 0
var jump_frames: int = 0

func _ready():
    await super()
    # Newer Godot versions connect the links a moment later
    await get_tree().create_timer(1.0).timeout
    report_links()

# Each door has a navigation link for the demon. A broken one means it can't follow through that door.
func report_links():
    var map: RID = game.get_world_3d().navigation_map
    for link in game.find_children("*", "NavigationLink3D", true, false):
        var from: Vector3 = link.get_global_start_position()
        var to: Vector3 = link.get_global_end_position()
        var route: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
        var short: float = flat_distance(route[route.size() - 1], to) if not route.is_empty() else 99.0
        # Links of locked doors are switched off on purpose
        if link.enabled and (short > 0.8 or route.size() > 4):
            say("  NAV LINK %s (enabled %s) from %s to %s is not connected: route has %d points and ends %.1f m short" % [
                link.name, link.enabled, from.snapped(Vector3.ONE * 0.1), to.snapped(Vector3.ONE * 0.1), route.size(), short])

func _physics_process(delta):
    release_taps()
    if walking and is_instance_valid(director):
        if director.current_beat != beat or director.failing:
            stop_walk() # the story moved on
        elif not get_tree().paused:
            total_time += delta
            beat_time += delta
            walk(delta)
            return

    release_movement()
    super(delta)

func _on_beat_started(id: String):
    super(id)
    var ghost: Ghost = game.ghost
    if ghost.active or ghost.position.y > -5.0:
        say("  ghost left in the house at the start of '%s': active %s, mode %s, at %s" % [id, ghost.active,
            Ghost.Mode.keys()[ghost.mode], ghost.position.snapped(Vector3.ONE * 0.1)])

func finish(ok: bool, reason: String):
    if not ok and is_instance_valid(director):
        var ghost: Ghost = game.ghost
        say("  at the end: player at %s, ghost %s at %s, %.1f m apart" % [game.player.position.snapped(Vector3.ONE * 0.1),
            Ghost.Mode.keys()[ghost.mode], ghost.position.snapped(Vector3.ONE * 0.1), game.player.position.distance_to(ghost.position)])
        for note in trace:
            say("    " + note)
        if goal_node != null and is_instance_valid(goal_node):
            var eye: Vector3 = game.player.camera_node.global_position
            var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, goal, game.player.collision_mask)
            query.exclude = [game.player.get_rid()]
            var blocker: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
            say("    was going to %s, %.1f m from the eye; prompt '%s'; in the way: %s" % [goal_node.name, eye.distance_to(goal),
                game.player.gui.prompt_label.text, blocker.collider.get_path() if not blocker.is_empty() else "nothing"])
    if ok and problems > 0:
        super(false, "%d places a player would get stuck" % problems)
    else:
        super(ok, reason)

# ---------------------------------------------------------------- what the story bot asks for

func teleport(local: Vector3):
    start_walk(game.to_global(local), null)

func use_node(node: Node3D):
    # Hidden: E gets out again, wherever the camera points
    if node is HideSpot and node.occupied:
        tap_use()
        return
    start_walk(aim_point(node), node)

func open_door(door: DoorAssembly):
    start_walk(aim_point(door), door)

# Faces the ghost where it stands and presses F, without moving
func flash_ghost():
    var ghost: Ghost = game.ghost
    if ghost.mode == Ghost.Mode.STUNNED or ghost.mode == Ghost.Mode.FLEE:
        return
    look_at_point(ghost.global_position + Vector3.UP * 1.2)
    var distance: float = game.player.global_position.distance_to(ghost.global_position)
    # A player wouldn't waste the flash on a wall with the demon behind it
    var in_view: bool = game.player.is_hidden() or not ghost.is_wall_between(game.player.camera_node.global_position, Ghost.HEAD_HEIGHT)
    if in_view and distance < 5.0 and game.player.flash_cd <= 0.0 and flash_frames == 0:
        Input.action_press("flash")
        flash_frames = 3
        say("  pressed F with the ghost %.1f m away" % distance)

# ---------------------------------------------------------------- keys

func tap_use():
    Input.action_press("use")
    use_frames = 3

func tap_jump():
    Input.action_press("ui_accept")
    jump_frames = 3

# Taps are held for a few frames so the game sees each one once
func release_taps():
    if use_frames > 0:
        use_frames -= 1
        if use_frames == 0:
            Input.action_release("use")
    if flash_frames > 0:
        flash_frames -= 1
        if flash_frames == 0:
            Input.action_release("flash")
    if jump_frames > 0:
        jump_frames -= 1
        if jump_frames == 0:
            Input.action_release("ui_accept")

func release_movement():
    Input.action_release("move_forward")
    Input.action_release("strafe_left")
    Input.action_release("strafe_right")

# ---------------------------------------------------------------- walking

func start_walk(target: Vector3, node: Node3D):
    goal = target
    goal_node = node
    walking = true
    walk_time = 0.0
    stuck_time = 0.0
    stuck_count = 0
    aim_time = 0.0
    escape_time = 0.0
    rebaked = false
    stuck_log = []
    last_position = game.player.global_position
    plan()

func stop_walk():
    walking = false
    release_movement()

# The game's navmesh is baked for the demon, who is much thinner than the player and
# walks through doors on links. This bakes one for the player's size from everything
# in the house except the doors, so every doorway is open.
func bake_human_map():
    var region: NavigationRegion3D = game.get_node("NavigationRegion3D")
    for child in region.get_node("House").get_children():
        if child is DoorAssembly or child.is_queued_for_deletion():
            child.remove_from_group("walking_bot_map")
        elif child.has_node("Scenery"):
            # Trees and weeds are only there to look at, and there are far too many of them
            for part in child.get_children():
                if part.name != "Scenery":
                    part.add_to_group("walking_bot_map")
        else:
            child.add_to_group("walking_bot_map")
    var mesh: NavigationMesh = region.navigation_mesh.duplicate()
    mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
    mesh.geometry_source_group_name = "walking_bot_map"
    mesh.cell_size = 0.1
    mesh.agent_radius = 0.3
    mesh.agent_height = 1.75
    var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
    NavigationServer3D.parse_source_geometry_data(mesh, source, region)
    NavigationServer3D.bake_from_source_geometry_data(mesh, source)
    bakes += 1

    if not human_map.is_valid():
        human_map = NavigationServer3D.map_create()
        NavigationServer3D.map_set_cell_size(human_map, mesh.cell_size)
        NavigationServer3D.map_set_cell_height(human_map, mesh.cell_height)
        NavigationServer3D.map_set_active(human_map, true)
        human_region = NavigationServer3D.region_create()
        NavigationServer3D.region_set_transform(human_region, region.global_transform)
        NavigationServer3D.region_set_map(human_region, human_map)
    NavigationServer3D.region_set_navigation_mesh(human_region, mesh)
    NavigationServer3D.map_force_update(human_map)
    if bakes == 1:
        say("  baked a player-sized map of the house: %d polygons (the demon's has %d)" % [mesh.get_polygon_count(),
            region.navigation_mesh.get_polygon_count()])

# The spot on the floor under a point (the house has floors at 0 and 2.5; the map floats a little above them)
func floor_under(point: Vector3) -> Vector3:
    var local: Vector3 = game.to_local(point)
    return game.to_global(Vector3(local.x, (2.5 if local.y > 2.2 else 0.0) + 0.25, local.z))

# Paths aim at the floor under the target, so they don't end on top of furniture
func human_path(target: Vector3) -> PackedVector3Array:
    return NavigationServer3D.map_get_path(human_map, game.player.global_position, floor_under(target), true)

# True if a path ends on the target's floor, close enough to touch it
func reaches(route: PackedVector3Array, target: Vector3) -> bool:
    if route.is_empty():
        return false
    var end: Vector3 = route[route.size() - 1]
    return flat_distance(end, target) < 1.5 and absf(end.y - floor_under(target).y) < 0.6

func plan():
    path = PackedVector3Array()
    path_index = 0
    planned_goal = goal
    replan_after_path = false
    # The placeholder attic has no navmesh
    if goal.y > 20.0:
        return
    if not human_map.is_valid():
        bake_human_map()
    path = human_path(goal)
    if reaches(path, goal):
        return
    # The nearest bit of floor may be on the other side of the wall it hangs on
    for side in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
        var around: PackedVector3Array = human_path(goal + side * 0.7)
        if reaches(around, goal):
            path = around
            return
    # Planks may have gone since the last bake. Once per walk is enough.
    if not rebaked:
        rebaked = true
        bake_human_map()
        path = human_path(goal)
        if reaches(path, goal):
            return

    # No route on the navmesh: head for the unlocked door nearest the goal, as a person would
    var best: PackedVector3Array = PackedVector3Array()
    var best_distance: float = 9999.0
    for name in StoryDirector.ALL_DOORS:
        var door: DoorAssembly = director.door(name)
        var point: Vector3 = aim_point(door)
        var to_door: PackedVector3Array = human_path(point)
        if door.locked or not reaches(to_door, point):
            continue
        if point.distance_to(goal) < best_distance:
            best_distance = point.distance_to(goal)
            best = to_door
            best.append(far_side(door, point))
    if not best.is_empty():
        path = best
        replan_after_path = true

# A couple of steps past a door, on the side away from the player
func far_side(door: DoorAssembly, point: Vector3) -> Vector3:
    var exclude: Array[RID] = [game.player.get_rid()]
    for body in door.find_children("*", "CollisionObject3D", true, false):
        exclude.append(body.get_rid())
    var best: Vector3 = point
    var best_distance: float = -1.0
    for direction in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
        var candidate: Vector3 = point + direction * 1.6
        var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point, candidate)
        query.exclude = exclude
        if not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
            continue
        var distance: float = flat_distance(candidate, game.player.global_position)
        if distance > best_distance:
            best = candidate
            best_distance = distance
    return best

func flat_distance(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

func walk(delta):
    walk_time += delta
    # Keeps the last 20 seconds of where the player and the ghost were
    trace_time -= delta
    if trace_time <= 0.0:
        trace_time = 1.0
        trace.append("%.0fs player %s ghost %s %s%s" % [total_time, game.player.position.snapped(Vector3.ONE * 0.1),
            Ghost.Mode.keys()[game.ghost.mode], game.ghost.position.snapped(Vector3.ONE * 0.1),
            ("; last block " + stuck_log[stuck_log.size() - 1]) if not stuck_log.is_empty() else ""])
        if trace.size() > 20:
            trace.pop_front()
    if goal_node != null and not is_instance_valid(goal_node):
        stop_walk()
        return
    if walk_time > GIVE_UP_TIME:
        give_up()
        return

    if goal_node != null:
        goal = aim_point(goal_node)
        if try_use(delta):
            return
    elif flat_distance(game.player.global_position, goal) < 0.4:
        stop_walk()
        return

    follow_path(delta)

# Within reach: stop, aim at the thing and press E once the game shows its prompt.
# Returns true while it is aiming.
func try_use(delta) -> bool:
    var player: Player = game.player
    if player.camera_node.global_position.distance_to(goal) > REACH:
        aim_time = 0.0
        return false

    # Aim for half a second, then walk on for a moment to find a better angle
    aim_time += delta
    if aim_time > 1.2:
        aim_time = 0.0
    if aim_time > 0.5:
        return false

    release_movement()
    look_at_point(goal)
    var wanted: InteractiveArea = interactive_area(goal_node)
    if wanted != null and player.hovered_area == wanted and aim_time > 0.1:
        tap_use()
        stop_walk()
        step_wait = 0.3
    return true

func follow_path(delta):
    var player: Player = game.player
    if goal.distance_to(planned_goal) > 0.5:
        plan()
    if escape_time > 0.0:
        escape_time -= delta
        look_at_point(player.camera_node.global_position + escape_direction)
        Input.action_press("move_forward")
        if escape_time <= 0.0:
            plan()
        return

    while path_index < path.size() and flat_distance(player.global_position, path[path_index]) < 0.3:
        path_index += 1
    if replan_after_path and path_index >= path.size():
        replan_after_path = false
        plan()
    var next_point: Vector3 = path[path_index] if path_index < path.size() else goal
    look_at_point(Vector3(next_point.x, player.camera_node.global_position.y, next_point.z))
    Input.action_press("move_forward")

    stuck_time = stuck_time + delta if player.global_position.distance_to(last_position) < 0.3 * delta else 0.0
    last_position = player.global_position
    if stuck_time < 0.4:
        return

    stuck_time = 0.0
    stuck_count += 1
    note_stuck(next_point)
    if try_door():
        return
    # The map may be out of date, for example from before the planks were broken
    if stuck_count == 4:
        bake_human_map()
        plan()
        return
    # What a person would do: back away from whatever he walked into and look for another way.
    # Every third time, hop instead.
    if stuck_count % 3 == 0:
        tap_jump()
        return
    escape_direction = Vector3.ZERO
    for i in range(player.get_slide_collision_count()):
        var normal: Vector3 = player.get_slide_collision(i).get_normal()
        if absf(normal.y) < 0.5:
            escape_direction += Vector3(normal.x, 0.0, normal.z)
    if escape_direction.length() < 0.1:
        escape_direction = player.global_transform.basis.x * (1.0 if stuck_count % 2 == 0 else -1.0)
    escape_direction = escape_direction.normalized()
    escape_time = 0.6

# Aims at the nearest closed door in reach and opens it
func try_door() -> bool:
    var player: Player = game.player
    for name in StoryDirector.ALL_DOORS:
        var door: DoorAssembly = director.door(name)
        if door.state == DoorAssembly.State.OPENED or door.locked:
            continue
        var point: Vector3 = aim_point(door)
        if player.camera_node.global_position.distance_to(point) < 2.0:
            look_at_point(point)
            tap_use()
            return true
    return false

# Remembers what the player was pressed against each time he stopped moving
func note_stuck(next_point: Vector3):
    var player: Player = game.player
    var note: String = "at %s heading for %s:" % [game.to_local(player.global_position).snapped(Vector3.ONE * 0.1),
        game.to_local(next_point).snapped(Vector3.ONE * 0.1)]
    for i in range(player.get_slide_collision_count()):
        var hit: KinematicCollision3D = player.get_slide_collision(i)
        if absf(hit.get_normal().y) < 0.7:
            note += " %s (normal %s, at height %.1f)" % [hit.get_collider().name, hit.get_normal().snapped(Vector3.ONE * 0.1),
                hit.get_position().y - player.global_position.y + 0.79]
    stuck_log.append(note)
    if stuck_log.size() > 4:
        stuck_log.pop_front()

func give_up():
    report_stuck()
    var node: Node3D = goal_node
    var target: Vector3 = goal
    stop_walk()
    # Do it the old bot's way and carry on, so one run finds every problem
    if node == null:
        super.teleport(game.to_local(target))
    elif node is DoorAssembly:
        super.open_door(node)
    else:
        super.use_node(node)

func report_stuck():
    problems += 1
    var player: Player = game.player
    var here: Vector3 = game.to_local(player.global_position)
    say("STUCK in '%s' going to %s: stopped at (%.1f, %.1f, %.1f), %.1f m away, waypoint %d of %d" % [beat,
        goal_node.name if goal_node else "a spot", here.x, here.y, here.z, player.global_position.distance_to(goal),
        path_index, path.size()])
    for note in stuck_log:
        say("    blocked %s" % note)
    var ghost: Ghost = game.ghost
    say("    ghost: active %s, mode %s, at %s" % [ghost.active, Ghost.Mode.keys()[ghost.mode], game.to_local(ghost.global_position).snapped(Vector3.ONE * 0.1)])
    if path_index < path.size():
        say("    next waypoint %s" % game.to_local(path[path_index]).snapped(Vector3.ONE * 0.1))
    for i in range(player.get_slide_collision_count()):
        var hit: KinematicCollision3D = player.get_slide_collision(i)
        say("    touching %s, normal %s" % [hit.get_collider().get_path(), hit.get_normal().snapped(Vector3.ONE * 0.1)])
    if goal_node != null:
        var wanted: InteractiveArea = interactive_area(goal_node)
        say("    prompt shown: '%s'; aiming at %s" % [player.gui.prompt_label.text, wanted.get_path() if wanted else "nothing: it has no interactive area"])
        var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(player.camera_node.global_position, goal, player.collision_mask)
        query.exclude = [player.get_rid()]
        var blocker: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
        if not blocker.is_empty():
            say("    in the way: %s" % blocker.collider.get_path())
    for name in StoryDirector.ALL_DOORS:
        var door: DoorAssembly = director.door(name)
        var distance: float = player.camera_node.global_position.distance_to(aim_point(door))
        if distance < 3.0:
            say("    near door %s: %.1f m, locked %s, %s" % [name, distance, door.locked, DoorAssembly.State.keys()[door.state]])

# ---------------------------------------------------------------- aiming

func interactive_area(node: Node) -> InteractiveArea:
    if node is DoorAssembly:
        for area in game.find_children("*", "InteractiveArea", true, false):
            if "door_assembly" in area and area.door_assembly == node:
                return area
    for area in node.find_children("*", "InteractiveArea", true, false):
        return area
    return null

func aim_point(node: Node3D) -> Vector3:
    var area: InteractiveArea = interactive_area(node)
    if area == null:
        return node.global_position
    for shape in area.find_children("*", "CollisionShape3D", true, false):
        return shape.global_position
    return area.global_position

func look_at_point(point: Vector3):
    var player: Player = game.player
    var flat: Vector3 = Vector3(point.x, player.global_position.y, point.z)
    if player.global_position.distance_to(flat) > 0.05:
        player.look_at(flat, Vector3.UP)
    var eye: Vector3 = player.camera_node.global_position
    player.camera_node.rotation.x = atan2(point.y - eye.y, flat_distance(point, eye))
