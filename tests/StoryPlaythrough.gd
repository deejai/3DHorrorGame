extends Node

## Headless playthrough of the whole story. A bot does what each beat needs
## (interact with props, hide, flash the ghost, walk into triggers) and the
## run fails if any beat doesn't finish in time.
##
##   godot --headless --path . res://tests/StoryPlaythrough.tscn --fixed-fps 60
##   START_BEAT=office godot ...   (start from a checkpoint; uses the beats' restore())
##
## Also prints a location report: floor height under each story point, distance
## to the navmesh, and whether the point is stuck inside geometry.
## Interactions are called directly (no aiming), so this checks story logic,
## navigation and placement, not controls or visuals.

var beat_timeout: float = 300.0   # simulated seconds

var game: Game
var game_scene: PackedScene # kept so the menu at the end doesn't load it again
var director: StoryDirector
var beat: String = ""
var beat_time: float = 0.0
var step: int = 0
var step_wait: float = 0.0
var total_time: float = 0.0
var log_lines: Array = []

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    Main.debug = false
    GameStateTracker.reset_game_state()
    # START_BEAT=<beat id> resumes from that checkpoint instead of the beginning
    GameStateTracker.checkpoint = OS.get_environment("START_BEAT")
    # A real save from this far in has all three family photos found
    if GameStateTracker.checkpoint in ["mirror", "office", "backyard", "laundry_photo", "rage", "fake_family", "attic", "escape", "ending"]:
        GameStateTracker.flags["set_found"] = ["master bedroom", "dining room", "fridge"]
    FlashbackPlayer.test_speed = 60.0
    game_scene = load("res://Game.tscn")
    game = game_scene.instantiate()
    get_tree().root.add_child.call_deferred(game)
    await get_tree().process_frame
    await get_tree().process_frame
    Main.game = game
    get_tree().current_scene = game
    director = game.director
    await get_tree().physics_frame
    await get_tree().physics_frame
    await get_tree().physics_frame
    probe_locations()

func say(text: String):
    var line := "[%6.1fs sim, %4ds real] %s" % [total_time, Time.get_ticks_msec() / 1000, text]
    printerr(line)  # stderr is unbuffered, so the log survives a hang
    log_lines.append(line)

func _on_beat_started(id: String):
    if beat != "":
        say("PASS beat '%s' in %.1fs" % [beat, beat_time])
    beat = id
    beat_time = 0.0
    step = 0
    step_wait = 0.0
    say("start beat '%s'" % id)

func finish(ok: bool, reason: String):
    say(("RESULT: PASS " if ok else "RESULT: FAIL ") + reason)
    get_tree().quit(0 if ok else 1)

# ---------------------------------------------------------------- location report

func probe_locations():
    var space := game.get_world_3d().direct_space_state
    var map := game.get_world_3d().navigation_map
    var consts: Dictionary = load("res://Story/Locations.gd").get_script_constant_map()
    say("location report (local x y z | floor y | navmesh distance | inside geometry)")
    for key in consts:
        var value = consts[key]
        if typeof(value) != TYPE_VECTOR3 or key == "ATTIC_ORIGIN":
            continue
        var local: Vector3 = value
        var floor_y = "none"
        var ray := PhysicsRayQueryParameters3D.create(
            game.to_global(local + Vector3.UP * 1.2), game.to_global(local + Vector3.DOWN * 0.8))
        ray.exclude = [game.player.get_rid()]
        var hit := space.intersect_ray(ray)
        if not hit.is_empty():
            floor_y = "%.2f" % game.to_local(hit.position).y
        var nav_point := NavigationServer3D.map_get_closest_point(map, game.to_global(local))
        var nav_dist := nav_point.distance_to(game.to_global(local))
        var sphere := SphereShape3D.new()
        sphere.radius = 0.2
        var params := PhysicsShapeQueryParameters3D.new()
        params.shape = sphere
        params.transform = Transform3D(Basis(), game.to_global(local + Vector3.UP * 1.0))
        params.exclude = [game.player.get_rid()]
        var inside := not space.intersect_shape(params, 1).is_empty()
        say("  %-22s (%5.2f %5.2f %5.2f) floor %-5s nav %.2f %s" % [key, local.x, local.y, local.z,
            floor_y, nav_dist, "INSIDE GEOMETRY" if inside else ""])
        if inside:
            var better = find_clear_spot(local)
            if better != null:
                say("      nearest clear floor spot: Vector3(%.2f, %.2f, %.2f)" % [better.x, better.y, better.z])

func is_clear(local: Vector3) -> bool:
    var space := game.get_world_3d().direct_space_state
    var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
        game.to_global(local + Vector3.UP * 1.2), game.to_global(local + Vector3.DOWN * 0.8)))
    if hit.is_empty() or absf(game.to_local(hit.position).y - local.y) > 0.15:
        return false  # no floor, or standing on furniture
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.3
    capsule.height = 1.5
    var params := PhysicsShapeQueryParameters3D.new()
    params.shape = capsule
    params.transform = Transform3D(Basis(), game.to_global(local + Vector3.UP * 1.0))
    params.exclude = [game.player.get_rid()]
    if not space.intersect_shape(params, 1).is_empty():
        return false
    var map := game.get_world_3d().navigation_map
    var nav_point := NavigationServer3D.map_get_closest_point(map, game.to_global(local))
    return nav_point.distance_to(game.to_global(local)) < 0.6

## Searches outward in 0.25 m steps (up to 2 m) for a player-sized clear spot.
func find_clear_spot(local: Vector3):
    for ring in range(1, 9):
        var r := ring * 0.25
        for i in range(ring * 8):
            var angle := TAU * i / (ring * 8)
            var candidate := local + Vector3(cos(angle) * r, 0, sin(angle) * r)
            if is_clear(candidate):
                return candidate
    return null

# ---------------------------------------------------------------- bot

func _physics_process(delta):
    if director == null:
        return
    if not is_instance_valid(director):
        # The ending beat returns to the main menu, which frees Game
        if beat == "ending":
            say("PASS beat 'ending'")
            finish(true, "story completed in %.0f simulated seconds" % total_time)
        else:
            finish(false, "Game was freed during '%s'" % beat)
        set_physics_process(false)
        return
    total_time += delta
    beat_time += delta
    if director.current_beat != beat:
        _on_beat_started(director.current_beat)
    if beat != "" and beat_time > beat_timeout:
        finish(false, "beat '%s' timed out at step %d (objective: '%s')" % [beat, step, game.player.gui.objective_label.text])
        return
    if director.failing:
        finish(false, "player was caught during '%s'" % beat)
        return
    # The ending fades back to the main menu. Reloading the menu (which preloads
    # Game.tscn) is slow headless, so pass as soon as that transition starts.
    if beat == "ending" and Main.transition_node.mouse_screen.visible and not get_tree().paused:
        say("PASS beat 'ending'")
        finish(true, "story completed in %.0f simulated seconds" % total_time)
        set_physics_process(false)
        return
    if get_tree().paused:
        return  # flashback playing
    if step_wait > 0.0:
        step_wait -= delta
        return
    act()

func prop(name_part: String) -> Node:
    for child in director.objects.get_children():
        if name_part in String(child.name) and not child.is_queued_for_deletion():
            return child
    return null

func teleport(local: Vector3):
    game.player.teleport(local + Vector3.UP * 0.8, 0.0)

func use_prop(name_part: String) -> bool:
    var p = prop(name_part)
    # Some things hang there long before they matter
    if p == null or (p is StoryProp and not p.interactive_area.enabled):
        return false
    use_node(p)
    return true

func use_node(node: Node3D):
    if node is InventoryItem:
        game.player.pickup_item(node)
    else:
        node.interact()

func open_door(door: DoorAssembly):
    door.openclose()

func next(wait: float = 0.5):
    step += 1
    step_wait = wait

func act():
    var player := game.player
    var ghost := game.ghost
    match beat:
        "arrival":
            if step == 0:
                teleport(Locations.FRONT_DOOR_INSIDE)
                next()
        "explore":
            if step == 0 and use_prop("framed_photo"):
                next()
        "first_encounter":
            if step == 0 and use_prop("HideSpot_wardrobe"):
                say("  hid in wardrobe; ghost spawned=%s" % ghost.active)
                next()
            elif step == 1 and player.is_hidden() and "Leave" in player.gui.objective_label.text:
                use_node(prop("HideSpot_wardrobe"))
                next()
        "keys_and_camera":
            if step == 0:
                var hatchet = director.house_node("Black and Yellow Axe Hatchet")
                if hatchet:
                    use_node(hatchet)
                next()
            elif step == 1:
                var keys = director.house_node("HouseSkeleton/SetOfKeys")
                if keys and keys.visible:
                    use_node(keys)
                next()
            elif step == 2:
                var planks = director.house_node("PBR Wooden Planks")
                if planks:
                    use_node(planks)
                next()
            elif step == 3 and director.house_node("PBR Wooden Planks"):
                step = 0 # an E didn't register, for example with the inventory open
            elif step == 3 and use_prop("Item_camera"):
                next()
        "monologue":
            if step == 0:
                next(3.0)
            elif step == 1 and "front door" in player.gui.objective_label.text:
                teleport(Vector3(0.6, 0.0, 3.6))
                next()
        "kids_room":
            if step == 0:
                if not player.has_item("set_of_keys"):
                    finish(false, "the player never got the keys")
                    return
                open_door(director.door("CommonInsideDoorKidsRoom"))
                next()
            elif step == 1 and director.door("CommonInsideDoorKidsRoom").locked:
                step = 0 # E didn't register, for example with the inventory open
            elif step == 1 and use_prop("teddy_bear"):
                next()
            elif step == 2 and ghost.active:
                flash_ghost()
        "free_explore":
            pass
        "family_photos":
            if use_prop("Polaroid_"):
                next(1.0)
        "mirror":
            if step == 0 and use_prop("bathroom_mirror"):
                next(1.0)
        "office":
            if step == 0:
                var office_door: DoorAssembly = director.door("CommonInsideDoorOffice")
                if office_door.locked or office_door.state != DoorAssembly.State.OPENED:
                    finish(false, "the office didn't open by itself")
                    return
                next()
            elif step == 1 and use_prop("Polaroid_office"):
                next(2.0)
            elif step == 2 and use_prop("HideSpot_playground"):
                say("  hid in playground; ghost active=%s" % ghost.active)
                next()
            elif step == 3 and player.is_hidden() and "Leave" in player.gui.objective_label.text:
                use_node(prop("HideSpot_playground"))
                next()
        "backyard":
            if step == 0 and use_prop("Polaroid_playground"):
                next()
        "laundry_photo":
            if use_prop("Polaroid_") or use_prop("Item_necklace"):
                next(1.0)
            elif prop("Prop_offering_box") and prop("Prop_offering_box").interactive_area.enabled:
                if player.has_item("mystery_key") or not use_prop("Key2"):
                    use_prop("Prop_offering_box")
                next(1.0)
        "rage":
            if step == 0:
                next(2.0)
            elif step == 1:
                teleport(Locations.UPSTAIRS_BATHROOM)
                next()
        "fake_family":
            if use_prop("Polaroid_"):
                next(1.0)
        "attic":
            if step == 0 and use_prop("attic_cord"):
                next(2.0)
            elif step == 1 and player.position.y < 20.0 and beat_time > 40.0:
                step = 0 # E didn't register, for example with the inventory open
                beat_time = 0.0
            elif step == 1 and player.position.y > 20.0:
                teleport(Locations.ATTIC_ORIGIN + Vector3(0, 0, -1.8))
                next()
        "escape":
            if step == 0:
                next(2.0)
            elif step == 1:
                teleport(Vector3(-0.9, 0.0, 3.1)) # the foot of the stairs
                next(0.5)
            elif step == 2 and game.ghost.mode == Ghost.Mode.LINGER:
                teleport(Vector3(-0.9, 1.0, 1.7)) # on the stairs, which this bot skips
            elif step == 2 and game.ghost.mode == Ghost.Mode.CHASE and "Run!" != game.player.gui.objective_label.text:
                flash_ghost()
            elif step == 2 and "Run!" == game.player.gui.objective_label.text:
                teleport(Locations.FRONT_YARD)
                next()
        "ending":
            pass  # see the transition check in _physics_process

## Stands 2m from the ghost with nothing in between, faces it and fires the camera flash.
func flash_ghost():
    var player := game.player
    var ghost := game.ghost
    if ghost.mode == Ghost.Mode.STUNNED or ghost.mode == Ghost.Mode.FLEE:
        return
    var ghost_local := game.to_local(ghost.global_position)
    var spot := ghost_local + Vector3(0, 0, 2.0)
    for direction in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
        if not ghost.is_wall_between(game.to_global(ghost_local + direction * 2.0 + Vector3.UP * 1.4), Ghost.HEAD_HEIGHT):
            spot = ghost_local + direction * 2.0
            break
    player.teleport(spot + Vector3.UP * 0.6, 0.0)
    player.look_at(ghost.global_position, Vector3.UP)
    player.rotation.x = 0
    player.rotation.z = 0
    player.flash_cd = 0.0
    player.try_flash()
    say("  flashed: ghost mode=%s" % Ghost.Mode.keys()[ghost.mode])
    next(1.0)
    step = 2
