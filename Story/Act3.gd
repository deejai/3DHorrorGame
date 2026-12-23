extends RefCounted

class_name Act3

## Act 3, steps 13-15 in docs/STORY.md: the house turns violent, Richard
## barricades himself in the bathroom, Madeline's dinner with the demon, the attic,
## and the escape with Madeline.

const BEATS := ["rage", "fake_family", "attic", "escape", "ending"]

var d: StoryDirector
var cabinet_layer: int = 1
var ladder: AtticLadder = null

# Short enough that d.wait() always comes back on the very next frame
const ONE_FRAME: float = 0.001

func _init(director: StoryDirector):
    d = director

func start_position(id: String):
    match id:
        "rage": return [Locations.LAUNDRY_ROOM, -60.0]
        "fake_family", "attic": return [Locations.UPSTAIRS_BATHROOM, -90.0]
        "escape", "ending": return [Locations.UPSTAIRS_HALL, 180.0]
    return null

func run(id: String) -> void:
    match id:
        "rage": await rage()
        "fake_family": await fake_family()
        "attic": await attic()
        "escape": await escape()
        "ending": await ending()

func restore(id: String):
    match id:
        "rage":
            d.door("CommonInsideDoorSecondFloorBathroom").unlock()
        "attic":
            ladder = spawn_ladder()

# ---------------------------------------------------------------- beats

func rage() -> void:
    # Richard has the necklace: things fly, a screech, run and barricade the bathroom.
    d.objective("")
    d.play_stream(SynthSounds.screech(), 2.0)
    throw_junk(Locations.LAUNDRY_ROOM, 10)
    d.put_out(["LaundryCandles"])
    haunt_the_way()
    await d.wait(2.5)
    d.objective("Get upstairs to the bathroom! Barricade the door!", true)
    d.set_heartbeat(true)
    # Small and away from the doorway, so the door never slams with Richard outside
    var bathroom := d.spawn_trigger("bathroom barricade", Locations.UPSTAIRS_BATHROOM, Vector3(0.6, 2.0, 0.8))
    chase_from_behind(bathroom)
    await d.wait_for_trigger(bathroom)
    d.remove(bathroom)

    var bathroom_door := d.door("CommonInsideDoorSecondFloorBathroom")
    d.ghost.despawn()
    bathroom_door.slam()
    bathroom_door.lock()
    bathroom_door.blocked = true
    d.objective("")
    d.player.frozen = true
    # Clear of where the cabinet ends up, and watching it
    d.step_and_look(Locations.UPSTAIRS_BATHROOM, Locations.BATHROOM_BARRICADE + Vector3.UP * 1.05, 0.7)
    await push_cabinet(Locations.BATHROOM_BARRICADE, -90.0)
    d.player.frozen = false
    # It knocks, then it pounds, then nothing, then once more
    for i in range(3):
        bathroom_door.bang(-18.0)
        await d.wait(1.0)
    for i in range(9):
        bathroom_door.bang(randf_range(-15.0, -11.0))
        await d.wait(randf_range(0.25, 0.5))
    await d.wait(2.5)
    # The last blow puts the candles out. When they burn again, she has gone.
    bathroom_door.bang(-6.0)
    d.put_out(["UpstairsBathroomCandle"])
    await d.wait(3.0)
    d.set_heartbeat(false)
    Lamp.rage = 0.0
    d.light_everything()
    await d.wait(2.0)
    await push_cabinet(Locations.BATHROOM_CABINET, 0.0)
    bathroom_door.unlock()
    bathroom_door.blocked = false
    d.objective("Leave the bathroom")

# Not solid while it moves, or as long as the player stands where it ends up
func push_cabinet(to: Vector3, yaw_degrees: float):
    var cabinet: Node3D = d.bathroom_cabinet
    var body: StaticBody3D = cabinet.find_children("*", "StaticBody3D", true, false)[0]
    if body.collision_layer > 0:
        cabinet_layer = body.collision_layer
    var from: Vector3 = cabinet.position
    var from_yaw: float = cabinet.rotation.y
    to.y = from.y
    body.collision_layer = 0
    d.play_stream(SynthSounds.scrape(), -6.0)

    var moved: float = 0.0
    while moved < 1.0:
        await d.wait(ONE_FRAME)
        moved = min(1.0, moved + d.get_process_delta_time() / 1.8)
        cabinet.position = from.lerp(to, smoothstep(0.0, 1.0, moved))
        cabinet.rotation.y = lerp_angle(from_yaw, deg_to_rad(yaw_degrees), smoothstep(0.0, 1.0, moved))
    make_solid_again(body, to)

func make_solid_again(body: StaticBody3D, place: Vector3):
    while d.player.position.distance_to(place + Vector3.UP * 0.8) < 0.8:
        await d.wait(0.2)
    # It may have been pushed on in the meantime
    if d.bathroom_cabinet.position.distance_to(place) < 0.1:
        body.collision_layer = cabinet_layer

# The demon comes out of the laundry room once Richard has run from it, so a player
# who keeps moving stays ahead. If he doesn't run, it comes for him anyway.
func chase_from_behind(bathroom: PlayerTrigger):
    var waited: float = 0.0
    while d.player.position.distance_to(Locations.LAUNDRY_ROOM) < 5.0 and waited < 8.0:
        await d.wait(0.2)
        waited += 0.2
    if not is_instance_valid(bathroom):
        return

    var behind: bool = d.player.position.distance_to(Locations.LAUNDRY_ROOM) >= 5.0
    d.ghost.spawn_at((Locations.LAUNDRY_ROOM if behind else Locations.LIVING_ROOM) + Vector3.UP * 0.3)
    d.ghost.chase(true)

func fake_family() -> void:
    # Madeline's own words from the voicemail, over what she was really looking at
    d.objective("Look for Madeline in the bedrooms")
    var photo: StoryTrigger = d.spawn_polaroid("kids' room bed", Locations.KIDS_BED_POLAROID, "dinner")
    await photo.interacted
    await d.pick_up_photo(photo)
    await d.flashback("DINNER")

func attic() -> void:
    # Step 14: the attic cord, the murdered Hicks, Madeline tied to a chair.
    d.say("", "Something creaks above the hallway")
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 20.3, 21.3)
    d.objective("Find what creaked above the hallway")
    # The cord hangs from the hall ceiling down to eye level
    var cord: StoryProp = StoryProp.create("attic cord", "cylinder", Vector3(0.03, 0.9, 0.03), Color(0.8, 0.75, 0.6),
        "Pull the attic cord")
    d.use_scene(cord, "AtticCord")
    d.place(cord, d.ceiling_above(Locations.ATTIC_CORD) + Vector3.DOWN * 1.2, 0.0, false)
    ladder = spawn_ladder()
    await cord.interacted
    d.objective("")
    d.remove(cord)
    # The ladder creaks down (a door creak from the cue track) and hits the floor
    d.player.frozen = true
    # Out of the way of the ladder, and looking up at the hatch
    await d.step_and_look(Locations.ATTIC_CORD + Vector3(-0.35, 0.0, -1.5), Locations.ATTIC_CORD + Vector3(0.0, 1.5, 0.4), 0.9)
    d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 20.3, 21.3)
    ladder.open()
    await ladder.landed
    d.play_stream(SynthSounds.slam(), -6.0)
    await d.wait(1.2)
    d.player.gui.fade_to_black(1.0)
    for i in range(4):
        d.play_stream(SynthSounds.footstep(), -8.0)
        await d.wait(0.3)
    d.player.frozen = false
    var madeline_trigger := build_attic()
    d.play_music("res://Audio/Music/ambient-horror-vibe.mp3")
    d.player.teleport(Locations.ATTIC_ORIGIN + Vector3(0, 0.9, 3.0), 0.0)
    var fade := d.player.gui.create_tween()
    fade.tween_property(d.player.gui.fade_rect, "color:a", 0.0, 1.0)
    await d.say("Richard", "Oh, fuck.", "res://Audio/Voice/Richard/scared/oh_fuck.mp3", 7.0)
    await d.wait_for_trigger(madeline_trigger)
    # Every flame goes out. She is a shape against the window.
    var attic: Node3D = madeline_trigger.get_parent()
    for node in attic.find_children("Flame*", "", true, false) + [attic.get_node("CandleLight"), attic.get_node("CandleLight2"), attic.get_node("Bulb"), attic.get_node("BulbGlass")]:
        node.visible = false
    await d.wait(1.4)
    await d.flashback("ATTIC")

func escape() -> void:
    # Step 15: run out of the house with Madeline.
    # He has pushed the ladder up again, so nothing follows them down
    ladder.close()
    d.play_stream(SynthSounds.slam(), -8.0)
    # He looks at her first, or nobody would know that she's with him
    d.player.teleport(Locations.UPSTAIRS_HALL + Vector3.UP * 0.8, 0.0)
    d.player.frozen = true
    var madeline := Follower.create()
    d.place(madeline, Locations.UPSTAIRS_HALL + Vector3(0.0, 0.0, -2.1))
    d.door("FrontDoor").unlock()
    d.door("FrontDoor").set_open(true)
    # Nobody wants to shut it now
    d.door("FrontDoor").blocked = true
    # The fenced backyard is a dead end
    d.door("GlassWindowDoor").set_open(false)
    d.door("GlassWindowDoor").lock()
    # The house is dark, except for the porch lamp behind the open front door. She is waiting there.
    d.put_out(["StairsBulb", "LandingCandles", "LivingRoomLamp", "DiningBulb", "KitchenTube", "MasterLamp", "WardrobeCandles"])
    d.play_music("res://Audio/Music/halloweenish-theme.mp3")
    d.set_heartbeat(true)
    d.ghost.flee_point_local = Locations.KITCHEN_DOOR_INSIDE
    d.ghost.spawn_at(Vector3(0.1, 0.3, 5.7))
    d.ghost.linger(600.0)
    d.turn_ghost_to_player()
    var yard := d.spawn_trigger("front yard escape", Locations.FRONT_YARD, Vector3(10.0, 3.0, 2.0))
    # He may get past her sooner than she expects
    wait_in_the_doorway(yard)
    await d.say("Richard", "Stay right behind me.")
    await d.step_and_look(Locations.UPSTAIRS_HALL, Vector3(-0.9, 1.6, 2.6), 0.8)
    d.player.frozen = false
    d.objective("Get Madeline out of the house!", true)
    await d.wait_for_trigger(yard)
    d.remove(yard)
    d.play_music("res://Audio/Music/life-is-strange-ish-theme.mp3")
    d.ghost.despawn()
    d.set_heartbeat(false)

func wait_in_the_doorway(yard: PlayerTrigger):
    var halfway: PlayerTrigger = d.spawn_trigger("halfway down", Vector3(-0.9, 0.0, 1.7), Vector3(1.6, 3.5, 1.0))
    await d.wait_for_trigger(halfway)
    d.remove(halfway)
    d.strike_lightning()
    # He may have flashed her from the stairs already
    if d.ghost.mode in [Ghost.Mode.STUNNED, Ghost.Mode.FLEE]:
        await d.ghost.fled
    elif d.ghost.active:
        d.play_stream(SynthSounds.screech(), 0.0)
        d.objective("Flash it with the camera [F] and run!", true)
        d.objective_after_flash("Run!")
        await d.ghost_chase_until_gone(true)
    if not is_instance_valid(yard):
        return

    # One last time, right behind them
    d.objective("Run!", true)
    d.ghost.spawn_at(Locations.LIVING_ROOM + Vector3(1.0, 0.3, -1.0))
    d.ghost.chase(true)

func ending() -> void:
    d.objective("")
    d.player.frozen = true
    # Black, so the house doesn't come back for a moment after the last picture
    await d.player.gui.fade_to_black(0.6).finished
    AudioManager.ambience_player.stop()
    await d.flashback("ENDING")
    d.player.gui.fade_to_black(0.1, "The Haunting on Burgundy Street")
    await d.wait(4.0)
    GameStateTracker.clear_save()
    d.fade_out_music()
    # If the game was resumed at this beat, the fade from loading may still be running
    while Main.transition_node.mouse_screen.visible:
        await d.wait(0.2)
    Main.transition_node.transition_to(load("res://Views/MainMenu/MainMenu.tscn"), 3.0)

# ---------------------------------------------------------------- set dressing

# What flies off the shelves, and its size
const JUNK: Dictionary = {
    "Soup Jar": Vector3(0.08, 0.12, 0.08),
    "Stack of folded towels (fixed bottom)": Vector3(0.29, 0.17, 0.26),
    "Trash can": Vector3(0.31, 0.61, 0.31),
}

# The whole house rages while he runs: lamps falter everywhere, and things fly at him along the way
func haunt_the_way():
    Lamp.rage = 0.75
    # The dark comes after him: every room goes out as he runs through it, and the next one still burns
    haunt(Vector3(0.5, 0.0, -3.3), ["KitchenTube", "DiningBulb"])
    haunt(Vector3(1.5, 0.0, 0.5), ["LivingRoomLamp"])
    haunt(Vector3(-0.8, Locations.UP, -1.5), ["StairsBulb", "LandingCandles"])

func haunt(place: Vector3, lamps: Array):
    var trigger: PlayerTrigger = d.spawn_trigger("haunting", place, Vector3(3.0, 2.0, 2.5))
    await d.wait_for_trigger(trigger)
    d.remove(trigger)
    if Lamp.rage == 0.0:
        return

    d.put_out(lamps)
    d.strike_lightning()
    throw_junk(place, 5)
    d.play_stream(SynthSounds.slam(), -6.0)

## Spawns loose things near `local_position` and hurls them around.
func throw_junk(local_position: Vector3, count: int):
    for i in range(count):
        var body := RigidBody3D.new()
        # On its own layer, so junk in a doorway can't trap Richard
        body.collision_layer = 2
        var thing: String = JUNK.keys()[i % JUNK.size()]
        var size: Vector3 = JUNK[thing]
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        shape.shape = box
        body.add_child(shape)
        var model: Node3D = load("res://Objects/HouseholdObjects/c1/%s/%s.tscn" % [thing, thing]).instantiate()
        # The tumbling body has its own shape
        for part in model.find_children("*", "StaticBody3D", true, false):
            part.queue_free()
        model.position.y = -size.y / 2.0
        body.add_child(model)

        var thud: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
        thud.stream = SynthSounds.clatter()
        thud.volume_db = -4.0
        thud.pitch_scale = randf_range(0.7, 1.5)
        body.add_child(thud)
        body.contact_monitor = true
        body.max_contacts_reported = 1
        body.body_entered.connect(_on_junk_hit.bind(thud))

        d.objects.add_child(body)
        body.position = local_position + Vector3(randf_range(-1, 1), 1.2, randf_range(-1, 1))
        body.apply_impulse(Vector3(randf_range(-3, 3), randf_range(1, 3), randf_range(-3, 3)))

func _on_junk_hit(_body, thud: AudioStreamPlayer3D):
    if not thud.playing:
        thud.play()

# The hatch is hinged so that its free end, and later the ladder's foot, is where the cord hangs
func spawn_ladder():
    var ladder: AtticLadder = load("res://Objects/StoryProps/AtticLadder.tscn").instantiate()
    d.place(ladder, d.ceiling_above(Locations.ATTIC_CORD) + Vector3(0.0, 0.0, 1.1), 180.0, false)
    return ladder

# The attic is far above the house, out of sight. Returns the trigger next to Madeline.
func build_attic() -> PlayerTrigger:
    var attic: Node3D = load("res://Objects/Attic/Attic.tscn").instantiate()
    d.objects.add_child(attic)
    attic.position = Locations.ATTIC_ORIGIN

    # Madeline on a chair in the circle, bag over her head
    var madeline := Node3D.new()
    attic.add_child(madeline)
    madeline.position = Vector3(0, 0, -2.5)
    var figure: Sprite3D = Placeholder.make_cutout("res://Images/flashbacks/madeline_chair.png", 1.33)
    figure.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    madeline.add_child(figure)

    var trigger := PlayerTrigger.create("madeline", Vector3(2.0, 2.0, 2.0))
    attic.add_child(trigger)
    trigger.position = Vector3(0, 0, -1.8)
    return trigger
