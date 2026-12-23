extends RefCounted

class_name Act1

## Act 1, steps 0-6 in docs/STORY.md: arrival, the master bedroom photo,
## hiding from the demon, keys/laundry/camera, the monologue walk, and
## defeating the demon with the camera flash in Peggy's room.

const BEATS := ["arrival", "explore", "first_encounter", "keys_and_camera", "monologue", "kids_room"]

var d: StoryDirector
var washer_dryer: AudioStreamPlayer3D = null
var wardrobe: HideSpot = null
var kids_wardrobe: Node3D = null
var crib: Node3D = null

func _init(director: StoryDirector):
    d = director

## Where to put the player when a checkpoint resumes at this beat: [position, yaw]
func start_position(id: String):
    match id:
        "explore": return [Locations.FRONT_DOOR_INSIDE, 0.0]
        "first_encounter": return [Locations.MASTER_BEDROOM, 0.0]
        "keys_and_camera", "monologue": return [Locations.UPSTAIRS_HALL, 180.0]
        "kids_room": return [Locations.FRONT_DOOR_INSIDE, 0.0]
    return null

func run(id: String) -> void:
    match id:
        "arrival": await arrival()
        "explore": await explore()
        "first_encounter": await first_encounter()
        "keys_and_camera": await keys_and_camera()
        "monologue": await monologue()
        "kids_room": await kids_room()

func restore(id: String):
    match id:
        "arrival":
            for n in ["CalloutTrigger1", "CalloutTrigger2", "CalloutTrigger3", "CalloutTrigger4"]:
                d.remove(d.game.get_node_or_null(n))
            d.player.speed = d.player.DEFAULT_SPEED if not Main.debug else d.player.speed
            set_initial_locks()
            start_washer_dryer()
        "explore":
            spawn_wardrobe()
        "first_encounter":
            d.set_node_enabled(keys_node(), true)
            d.remove(washer_dryer)
            d.remove(wardrobe)
        "keys_and_camera":
            d.remove(d.house_node("PBR Wooden Planks"))
            d.door("LaundryRoomDoor").unlock()
            d.remove(d.house_node("Black and Yellow Axe Hatchet"))
            d.give_placeholder_item("camera", "Polaroid Camera", Color(0.2, 0.2, 0.22))
            d.use_model(d.player.inventory_items["camera"], d.house_node("Polaroid Camera"))
            var keys := keys_node()
            if keys:
                d.give_item(keys)
        "monologue":
            d.door("FrontDoor").set_open(false)
            d.door("FrontDoor").lock()
        "kids_room":
            d.door("CommonInsideDoorKidsRoom").unlock()
            if d.player.has_item("set_of_keys"):
                d.player.use_item("set_of_keys")

# ---------------------------------------------------------------- helpers

func keys_node() -> InventoryItem:
    return d.house_node("HouseSkeleton/SetOfKeys") as InventoryItem

func start_washer_dryer():
    washer_dryer = AudioStreamPlayer3D.new()
    washer_dryer.stream = SynthSounds.washer_dryer()
    # Only a murmur upstairs, or it would cover her footsteps
    washer_dryer.unit_size = 1.5
    d.place(washer_dryer, Locations.LAUNDRY_ROOM)
    washer_dryer.play()

# The old closet in the corner of the master bedroom
func spawn_wardrobe():
    if wardrobe == null:
        wardrobe = d.spawn_hide_spot_in("wardrobe", d.house_node("Old closet"))

# It lies on the dining table from the start and opens the offering box in Act 2.
# In Game.tscn it belongs to the planks, and would disappear with them.
func place_heart_key():
    var key: InventoryItem = d.house_node("PBR Wooden Planks/Key2")
    key.reparent(d.objects)
    if GameStateTracker.flags.get("heart_key", false):
        d.give_item(key)
        return

    await d.wait_for_item("mystery_key")
    GameStateTracker.flags["heart_key"] = true
    GameStateTracker.save_game_state()

# Once he's in the room, how to get in no longer matters
func objective_inside(place: Vector3, size: Vector3, old_word: String, text: String):
    var beat: String = d.current_beat
    var inside: PlayerTrigger = d.spawn_trigger("inside", place, size)
    await d.wait_for_trigger(inside)
    d.remove(inside)
    if d.current_beat == beat and old_word in d.player.gui.objective_label.text:
        d.objective(text)

# It waits until she comes through the door
func shout_at_the_demon():
    await d.ghost.saw_player
    if d.current_beat != "kids_room":
        return

    d.say("Richard", "Get the fuck away from me!")
    d.play_clip("res://Audio/Voice/Richard/__raw/screams_and_exclamations_1.mp3", 46.1, 48.0, -4.0)

func set_initial_locks():
    d.hang_mirror()
    place_heart_key()
    kids_wardrobe = d.spawn_furniture("res://Objects/HouseholdObjects/c1/Old closet/Old closet.tscn", Locations.KIDS_HIDE, 90.0)
    crib = d.spawn_furniture("res://Objects/StoryProps/Crib.tscn", Locations.KIDS_CRIB, 0.0)
    # Richard barricades himself with this one in Act 3
    d.bathroom_cabinet = d.spawn_furniture("res://Objects/HouseholdObjects/c1/Commode/Commode.tscn", Locations.BATHROOM_CABINET, 0.0)
    # Board, step 2: office and kid's room locked, both bathrooms open,
    # side (kitchen) door locked, front door open, laundry boarded up.
    d.door("CommonInsideDoorOffice").lock()
    d.door("CommonInsideDoorKidsRoom").lock("set_of_keys")
    d.door("CommonInsideDoorBathroomFirstFloor").unlock()
    d.door("CommonInsideDoorSecondFloorBathroom").unlock()
    d.door("GlassWindowDoor").lock()
    # The keys only show up after the demon drops them in the first encounter
    if not d.player.has_item("set_of_keys"):
        d.set_node_enabled(keys_node(), false)
    # The old Hicks polaroid is replaced by the office one in Act 2
    d.set_node_enabled(d.house_node("StoryTriggers/P_HicksDevise"), false)
    # The old test trigger is replaced by the first_encounter beat
    d.remove(d.game.get_node_or_null("FirstEncounterTrigger"))

# ---------------------------------------------------------------- beats

func arrival() -> void:
    # Step 0 (voicemail) and 1 (drive over) happen in Intro/CarTransition.
    # Richard's call-outs fire from the CalloutTrigger areas in Game.tscn.
    d.objective("Find Madeline")
    set_initial_locks()
    start_washer_dryer()
    var door_trigger := d.spawn_trigger("front door", Locations.FRONT_DOOR_INSIDE, Vector3(3.0, 2.0, 1.5))
    await d.wait_for_trigger(door_trigger)
    d.remove(door_trigger)

func explore() -> void:
    # Step 2: nothing downstairs; the picture of Christina in the master bedroom.
    d.objective("Search the house for Madeline")
    spawn_wardrobe()
    var picture := d.spawn_prop("framed photo of Christina", "box", Vector3(0.3, 0.4, 0.05),
        Color(0.55, 0.42, 0.3), "Look at the photo", Locations.MASTER_PICTURE, 200.0)
    d.use_scene(picture, "PictureFrame")
    await picture.interacted
    picture.interactive_area.enabled = false
    await d.say("Richard", "Christy? What's your picture doing in this house?")
    d.remove(picture)
    await d.flashback("A")

func first_encounter() -> void:
    # Step 2, continued: someone comes in the front door. Hide or start over.
    d.objective("")
    spawn_wardrobe()
    var hide: HideSpot = wardrobe
    # The cue track opens with the front door, three steps and the keys
    d.door("FrontDoor").set_open(true)
    d.set_heartbeat(true)
    d.objective_hide("Hide in the wardrobe!", hide)
    d.say("", "A door opens downstairs")
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 0.0, 5.0)
    d.set_node_enabled(keys_node(), true)
    d.say("", "Keys drop on a table")
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 5.0, 7.5)
    d.ghost.spawn_at(Locations.FRONT_DOOR_INSIDE + Vector3.UP * 0.3)
    await d.ghost_walk(Locations.UPSTAIRS_HALL)
    await d.ghost_walk(Locations.MASTER_BEDROOM)
    # Right up to the wardrobe
    await d.ghost_walk(Locations.MASTER_WARDROBE_FRONT)
    d.ghost.linger(8.0, true)
    d.ghost.play_voice(SynthSounds.demon_laugh())
    d.say("", "Soft laughter")
    await d.wait(1.8)
    # The light goes out, and in the dark she turns and looks straight at him
    d.put_out(["MasterLamp", "WardrobeCandles"])
    await d.wait(0.9)
    await d.turn_ghost_to_player(0.6)
    await d.wait(1.1)
    d.strike_lightning()
    await d.wait(1.7)
    # Nobody sees her on the stairs, so she only walks as far as the hall
    await d.ghost_walk(Locations.UPSTAIRS_HALL, false)
    d.put_out(["MasterLamp", "WardrobeCandles"], false)
    d.ghost.despawn()
    d.objective_hide_over(hide)
    d.door("FrontDoor").set_open(false)
    d.set_heartbeat(false)
    # The cue track ends with the demon leaving and the door slamming
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 50.0, 55.2)
    d.remove(washer_dryer)
    d.say("", "The washing machine stops")
    if d.player.is_hidden():
        d.objective("Leave the wardrobe")
        await hide.player_exited
    d.remove(hide)

func keys_and_camera() -> void:
    # Steps 3/4: keys on the living room table, the hatchet (crowbar on the
    # board) opens the boarded-up laundry room, the camera is inside.
    d.objective("Get into the laundry room")
    objective_inside(Locations.LAUNDRY_ROOM, Vector3(2.0, 2.0, 1.2), "Get into", "Search the laundry room")
    var camera := d.spawn_item("camera", "Polaroid Camera", Vector3(0.16, 0.12, 0.1),
        Color(0.2, 0.2, 0.22), Locations.LAUNDRY_SHELF)
    d.use_model(camera, d.house_node("Polaroid Camera"))
    await d.wait_for_item("camera")
    await d.say("Richard", "There's a photo tucked into the strap.")
    await d.flashback("B")

func monologue() -> void:
    # Step 5: Richard talks to himself on the way to the front door. The ambience
    # builds with him, the door opens on the last line, then slams in his face.
    d.objective("Keep looking for Madeline")
    var ambience: AmbiencePlayer = AudioManager.ambience_player
    ambience.set_mode(AmbiencePlayer.Mode.MIN)
    await d.say("Richard", "\"Just give me some time.\" That's what I told her.")
    await d.say("Richard", "Maddy needed a father. She got... whatever I was.")
    ambience.set_mode(AmbiencePlayer.Mode.WITH_BASS)
    await d.say("Richard", "It's your birthday tomorrow, Christy. She wanted to do something special.")
    ambience.set_mode(AmbiencePlayer.Mode.MAX)
    await d.say("Richard", "I'm gonna find her. And we're going home.")

    d.door("FrontDoor").set_open(true)
    d.objective("Check the front door")
    d.say("", "The front door creaks open")
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 0.0, 1.4)
    # Well inside the doorway, so the door can't shut the player out
    var door_trigger: PlayerTrigger = d.spawn_trigger("front door slam", Vector3(0.6, 0.0, 3.3), Vector3(4.0, 2.0, 1.6))
    await d.wait_for_trigger(door_trigger)
    d.remove(door_trigger)
    d.door("FrontDoor").slam()
    d.door("FrontDoor").lock()
    d.objective("")
    ambience.set_mode(AmbiencePlayer.Mode.MIN)
    await d.say("Richard", "I gotta get the fuck outta here!", "res://Audio/Voice/Richard/scared/i_gotta_get_the_fuck_outta_here.mp3", 4.0)

func kids_room() -> void:
    # Step 6: the keys open Peggy's room. Maddy's bear, taken from Christina's
    # car, is in the crib. It plays flashback C, then
    # the demon corners Richard and the camera flash drives it off.
    # He may already have used the keys on this door
    if d.door("CommonInsideDoorKidsRoom").locked and not d.player.has_item("set_of_keys"):
        d.objective("Find the keys in the living room")
        await d.wait_for_item("set_of_keys")
    if d.door("CommonInsideDoorKidsRoom").locked:
        d.objective("Use the keys on the locked bedroom upstairs")
    else:
        d.objective("Search the child's bedroom upstairs")
    # Well inside the walls, because the stairs are right behind one of them
    objective_inside(Locations.KIDS_ROOM + Vector3.LEFT * 0.9, Vector3(2.6, 2.0, 6.0), "upstairs", "Look around the room")
    var bear := d.spawn_prop("teddy bear", "sphere", Vector3(0.25, 0.3, 0.25), Color(0.55, 0.35, 0.2), "Pick up the bear",
        Locations.KIDS_CRIB)
    d.use_scene(bear, "TeddyBear")
    # Sitting on the mattress, facing the room
    bear.position = crib.position + Vector3(0.0, 0.45, 0.0)
    bear.rotation.y = -PI / 2.0
    var hide: HideSpot = d.spawn_hide_spot_in("wardrobe", kids_wardrobe)
    await bear.interacted
    d.objective("")
    d.remove(bear)
    # Frozen so the player can't wander to where the demon is about to appear
    d.player.frozen = true
    await d.say("Richard", "This is Maddy's bear. It was in Christy's car.")
    await d.flashback("C")
    d.player.frozen = false

    d.set_heartbeat(true)
    d.ghost.flee_point_local = Locations.FRONT_DOOR_INSIDE
    # It comes up the stairs, so there's time to hear it, turn round and raise the camera
    d.ghost.spawn_at(Locations.FRONT_DOOR_INSIDE + Vector3.UP * 0.3)
    d.objective("It's coming up the stairs! Flash it with the camera [F] when you see it", true)
    d.objective_after_flash("")
    shout_at_the_demon()
    await d.ghost_chase_until_gone(true)
    d.set_heartbeat(false)
    d.objective("")
    await d.say("Richard", "Okay.", "res://Audio/Voice/Richard/sighs_oks_etc/ok.mp3")
    d.remove(hide)
