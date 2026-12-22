extends "res://tests/WalkingPlaythrough.gd"

# The walking bot as a careless player. It finishes the story, but in between it wanders off,
# opens and shuts doors, tries things it doesn't need yet, hides for no reason, waits around,
# presses F, jumps, opens the inventory and pauses. Getting caught is allowed: it plays on from
# the checkpoint. It fails if the story can't be finished or the game ends up in a broken state.
#
#   START_BEAT=<beat id>@<seed> godot --headless --path . res://tests/WanderingPlaythrough.tscn --fixed-fps 60

const MAX_CATCHES_PER_BEAT: int = 6

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var next_detour: float = 5.0
var next_fidget: float = 3.0
var detour: String = ""
var catches: Dictionary = {}
var reloading: bool = false
var reload_time: float = 0.0
var menu_frames: int = 0
var tapped: Dictionary = {}
var outside_direction: Vector3 = Vector3.ZERO
var outside_time: float = 0.0
var no_objective_time: float = 0.0
var frozen_time: float = 0.0
var paused_time: float = 0.0
var complaints: Dictionary = {}

func _ready():
    var parts: PackedStringArray = OS.get_environment("START_BEAT").split("@")
    rng.seed = int(parts[1]) if parts.size() > 1 else 1
    OS.set_environment("START_BEAT", parts[0])
    beat_timeout = 900.0
    await super()

func _physics_process(delta):
    release_menu_taps()
    if reloading:
        wait_for_reload(delta)
        return
    if director == null or not is_instance_valid(director):
        super(delta)
        return
    if director.failing:
        start_reload()
        return

    close_menus()
    paused_time = paused_time + delta if get_tree().paused else 0.0
    if paused_time > 150.0:
        finish(false, "the game stayed paused in '%s': flashback on screen %s, pause menu %s, inventory %s, transition running %s" % [beat,
            Main.in_cutscene, game.player.pause_menu.visible, game.player.inventory_canvas_node.visible, Main.transition_node.mouse_screen.visible])
        set_physics_process(false)
        return
    if not get_tree().paused:
        check_state(delta)
        fidget()
        if outside_time > 0.0:
            total_time += delta
            beat_time += delta
            walk_away(delta)
            return
    super(delta)

func _on_beat_started(id: String):
    super(id)
    # Don't stroll through the ending and miss it
    outside_time = 0.0

# ---------------------------------------------------------------- getting caught

func start_reload():
    catches[beat] = catches.get(beat, 0) + 1
    say("  caught in '%s' (%d)%s" % [beat, catches[beat], ", during: " + detour if detour != "" else ""])
    stop_walk()
    outside_time = 0.0
    detour = ""
    if catches[beat] > MAX_CATCHES_PER_BEAT:
        finish(false, "caught %d times in '%s'" % [catches[beat], beat])
        return
    reloading = true
    reload_time = 0.0

# The director reloads Game.tscn at the checkpoint
func wait_for_reload(delta):
    reload_time += delta
    if reload_time > 30.0:
        finish(false, "the game never came back after being caught in '%s'" % beat)
        reloading = false
        set_physics_process(false)
        return
    if not is_instance_valid(Main.game) or Main.game == game or Main.game.director == null or Main.game.director.current_beat == "":
        return
    game = Main.game
    director = game.director
    beat = ""
    human_map = RID()
    reloading = false
    next_detour = total_time + rng.randf_range(4.0, 15.0)

# ---------------------------------------------------------------- things a careless player does

func act():
    # He hid for no reason: get out again before doing anything else
    if game.player.is_hidden() and not beat in ["first_encounter", "office"]:
        tap_use()
        step_wait = 0.5
        return

    if total_time < next_detour or beat in ["attic", "ending"]:
        detour = ""
        super()
        return

    next_detour = total_time + rng.randf_range(6.0, 25.0)
    if game.player.is_hidden():
        # Out of the hiding place too early. The story bot climbs back in at step 0.
        if rng.randf() < 0.3:
            detour = "left the hiding place early"
            say("  " + detour)
            tap_use()
            step = 0 if beat == "first_encounter" else 2
            step_wait = rng.randf_range(0.5, 6.0)
        return

    match rng.randi_range(0, 7):
        0, 1:
            wander()
        2, 3:
            use_something()
        4:
            shut_door()
        5:
            detour = "waited around"
            step_wait = rng.randf_range(3.0, 20.0)
        6:
            hide_for_no_reason()
        7:
            detour = "walked off in a straight line"
            outside_direction = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
            outside_time = rng.randf_range(3.0, 14.0)

func wander():
    var spots: Array = [Locations.LIVING_ROOM, Locations.FRONT_YARD, Locations.UPSTAIRS_HALL, Locations.MASTER_BEDROOM, Locations.FRONT_DOOR_INSIDE,
        Locations.UPSTAIRS_BATHROOM, Vector3(3.2, 0.0, -2.6), Vector3(-2.0, 0.0, -2.9)]
    var spot: Vector3 = spots[rng.randi_range(0, spots.size() - 1)]
    detour = "wandered to %s" % spot.snapped(Vector3.ONE * 0.1)
    start_walk(game.to_global(spot), null)

# Anything with a prompt, needed or not. Doors and hiding places have their own detours.
func use_something():
    var things: Array = []
    for area in game.find_children("*", "InteractiveArea", true, false):
        var thing: Node = area.get_parent()
        if area.enabled and area.is_visible_in_tree() and thing is Node3D and not thing is HideSpot and not "door_assembly" in area and interactive_area(thing) == area \
                and not thing in game.player.inventory_items.values():
            things.append(thing)
    if things.is_empty():
        return
    var pick: Node3D = things[rng.randi_range(0, things.size() - 1)]
    detour = "went for %s" % pick.name
    start_walk(aim_point(pick), pick)

func shut_door():
    var names: Array = StoryDirector.ALL_DOORS
    var name_text: String = names[rng.randi_range(0, names.size() - 1)]
    detour = "opened or shut %s" % name_text
    start_walk(aim_point(director.door(name_text)), director.door(name_text))

func hide_for_no_reason():
    var spot: Node = prop("HideSpot_")
    if spot == null:
        return
    detour = "hid for no reason"
    start_walk(aim_point(spot), spot)

func walk_away(delta):
    outside_time -= delta
    look_at_point(game.player.camera_node.global_position + outside_direction)
    Input.action_press("move_forward")
    if outside_time <= 0.0:
        release_movement()

# Taps in the middle of whatever else is going on
func fidget():
    if total_time < next_fidget:
        return
    next_fidget = total_time + rng.randf_range(2.0, 9.0)
    var action: String = ["ui_accept", "flash", "open_inventory", "pause_or_cancel"][rng.randi_range(0, 3)]
    tap(action)

func tap(action: String):
    Input.action_press(action)
    tapped[action] = 3

func release_menu_taps():
    for action in tapped.keys():
        tapped[action] -= 1
        if tapped[action] <= 0:
            Input.action_release(action)
            tapped.erase(action)

# Shuts the inventory and the pause menu again after half a second
func close_menus():
    var player: Player = game.player
    if not player.pause_menu.visible and not player.inventory_canvas_node.visible:
        menu_frames = 0
        return
    menu_frames += 1
    if menu_frames % 30 == 0:
        tap("pause_or_cancel" if player.pause_menu.visible else "open_inventory")
    if menu_frames == 600:
        complain("a menu won't close: pause %s, inventory %s" % [player.pause_menu.visible, player.inventory_canvas_node.visible])

# ---------------------------------------------------------------- broken states

func check_state(delta):
    var player: Player = game.player
    if player.position.y < -2.0:
        complain("fell out of the world at %s after: %s" % [player.position.snapped(Vector3.ONE * 0.1), detour])
        player.teleport(Locations.LIVING_ROOM + Vector3.UP * 0.8, 0.0)
    if not player.is_hidden() and player.collision_mask == 0:
        complain("walks through walls: collision is still off after hiding")
    if player.is_hidden() and not is_instance_valid(player.hide_spot):
        complain("hidden in a place that no longer exists")

    frozen_time = frozen_time + delta if player.frozen else 0.0
    if frozen_time > 45.0:
        complain("can't move for 45 seconds")
    no_objective_time = no_objective_time + delta if player.gui.objective_label.text == "" else 0.0
    if no_objective_time > 40.0:
        complain("no objective for 40 seconds")
    if beat != "" and beat != "arrival" and player.speed < player.DEFAULT_SPEED:
        complain("still walks at %.2f m/s" % player.speed)

func complain(text: String):
    var key: String = beat + text.left(24)
    if complaints.has(key):
        return
    complaints[key] = true
    problems += 1
    say("STUCK in '%s': %s" % [beat, text])

# A detour that can't be finished is the bot's own fault: a locked room, a prop that's gone
func give_up():
    if detour != "":
        say("  gave up: " + detour)
        stop_walk()
        return
    super()

func finish(ok: bool, reason: String):
    super(ok, reason + (", caught %s" % catches if not catches.is_empty() else ""))
