extends RefCounted

class_name Act3

## Act 3, steps 13-15 in docs/STORY.md: the house turns violent, Richard
## barricades himself in the bathroom, Madeline's dinner with the demon, the attic,
## and the escape with Madeline.

const BEATS := ["rage", "fake_family", "attic", "escape", "ending"]

var d: StoryDirector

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
        "fake_family", "attic":
            pass
        "escape":
            pass

# ---------------------------------------------------------------- beats

func rage() -> void:
    # Richard has the necklace: things fly, a screech, run and barricade the bathroom.
    d.objective("")
    d.play_stream(SynthSounds.screech(), 2.0)
    throw_junk(Locations.LAUNDRY_ROOM, 10)
    await d.say("", "The whole house screams. Things fly off the shelves.")
    d.objective("Get upstairs to the bathroom! Barricade the door!")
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
    d.objective("")
    await d.say("", "Richard drags the cabinet across the door.")
    for i in range(10):
        d.play_stream(SynthSounds.slam(), randf_range(-6.0, 0.0))
        await d.wait(0.5 + randf() * 0.4)
    await d.wait(3.0)
    d.set_heartbeat(false)
    await d.say("", "It goes quiet.")
    bathroom_door.unlock()
    d.objective("Leave the bathroom")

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
    d.play_sound("res://Audio/sfx/unlock_door.ogg")
    d.objective("Something creaks above the hallway")
    # The cord hangs from the hall ceiling down to eye level
    var cord: StoryProp = StoryProp.create("attic cord", "cylinder", Vector3(0.03, 0.9, 0.03), Color(0.8, 0.75, 0.6),
        "Pull the attic cord")
    d.use_scene(cord, "AtticCord")
    d.place(cord, d.ceiling_above(Locations.ATTIC_CORD) + Vector3.DOWN * 1.2, 0.0, false)
    await cord.interacted
    # The ladder creaks down (a door creak from the cue track) and hits the floor
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 20.3, 21.3)
    d.play_stream(SynthSounds.slam(), -6.0)
    await d.player.gui.fade_to_black(0.6).finished
    var madeline_trigger := build_attic()
    d.play_music("res://Audio/Music/ambient-horror-vibe.mp3")
    d.player.teleport(Locations.ATTIC_ORIGIN + Vector3(0, 0.9, 3.0), 0.0)
    var fade := d.player.gui.create_tween()
    fade.tween_property(d.player.gui.fade_rect, "color:a", 0.0, 1.0)
    d.objective("")
    await d.say("Richard", "Oh, fuck.", "res://Audio/Voice/Richard/scared/oh_fuck.mp3")
    await d.wait_for_trigger(madeline_trigger)
    await d.flashback("ATTIC")

func escape() -> void:
    # Step 15: run out of the house with Madeline.
    d.player.teleport(Locations.UPSTAIRS_HALL + Vector3.UP * 0.8, 180.0)
    var madeline := Follower.create()
    d.place(madeline, Locations.UPSTAIRS_HALL + Vector3(0.6, 0.0, 0.6))
    d.door("FrontDoor").unlock()
    d.door("FrontDoor").set_open(true)
    # The fenced backyard is a dead end
    d.door("GlassWindowDoor").set_open(false)
    d.door("GlassWindowDoor").lock()
    d.objective("Get Madeline out of the house!")
    d.play_music("res://Audio/Music/halloweenish-theme.mp3")
    d.set_heartbeat(true)
    d.ghost.flee_point_local = Locations.UPSTAIRS_HALL
    d.ghost.spawn_at(Locations.MASTER_BEDROOM + Vector3.UP * 0.3)
    d.ghost.chase(true)
    var yard := d.spawn_trigger("front yard escape", Locations.FRONT_YARD, Vector3(10.0, 3.0, 2.0))
    await d.wait_for_trigger(yard)
    d.play_music("res://Audio/Music/life-is-strange-ish-theme.mp3")
    d.ghost.despawn()
    d.set_heartbeat(false)

func ending() -> void:
    d.objective("")
    await d.flashback("ENDING")
    GameStateTracker.clear_save()
    AudioManager.ambience_player.stop()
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
        thud.stream = SynthSounds.slam()
        thud.volume_db = -10.0
        thud.pitch_scale = randf_range(1.4, 2.2)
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

## Builds a placeholder attic far above the house. Returns the trigger next to Madeline.
func build_attic() -> PlayerTrigger:
    var attic := Node3D.new()
    attic.name = "PlaceholderAttic"
    d.objects.add_child(attic)
    attic.position = Locations.ATTIC_ORIGIN

    var room := CSGBox3D.new()
    room.size = Vector3(8, 2.6, 8)
    room.flip_faces = true
    room.use_collision = true
    room.position.y = 1.3
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.28, 0.22, 0.17)
    room.material = material
    attic.add_child(room)

    var light := OmniLight3D.new()
    light.light_color = Color(1.0, 0.75, 0.45)
    light.light_energy = 6.0
    light.omni_range = 9.0
    light.position = Vector3(0, 2.2, -1)
    attic.add_child(light)

    attic.add_child(Placeholder.make_label("attic (real attic not built yet)", 2.2))

    # The Hicks, dead on the floor
    for i in range(3):
        var body := Node3D.new()
        attic.add_child(body)
        body.position = Vector3(-2.5 + i * 1.6, 0.0, 0.5 + (i % 2) * 0.8)
        body.rotation.y = randf() * TAU
        # Seen from above, flat on the boards
        var sheet: Sprite3D = Placeholder.make_cutout("res://Images/flashbacks/hick_body.png", 1.97 - i * 0.08)
        sheet.axis = Vector3.AXIS_Y
        sheet.position.y = 0.03
        sheet.flip_h = i == 1
        body.add_child(sheet)

    # Madeline tied to a chair, bag over her head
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
