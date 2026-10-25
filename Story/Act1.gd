extends RefCounted

class_name Act1

## Act 1, steps 0-6 in docs/STORY.md: arrival, the master bedroom photo,
## hiding from the demon, keys/laundry/camera, the monologue walk, and
## defeating the demon with the camera flash in Madeline's room.

const BEATS := ["arrival", "explore", "first_encounter", "keys_and_camera", "monologue", "kids_room"]

var d: StoryDirector

func _init(director: StoryDirector):
    d = director

## Where to put the player when a checkpoint resumes at this beat: [position, yaw]
func start_position(id: String):
    match id:
        "explore": return [Locations.FRONT_DOOR_INSIDE, 180.0]
        "first_encounter": return [Locations.MASTER_BEDROOM, 0.0]
        "keys_and_camera", "monologue": return [Locations.UPSTAIRS_HALL, 180.0]
        "kids_room": return [Locations.FRONT_DOOR_INSIDE, 180.0]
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
        "explore":
            set_initial_locks()
        "first_encounter":
            pass
        "keys_and_camera":
            d.remove(d.house_node("PBR Wooden Planks"))
            d.door("LaundryRoomDoor").unlock()
            d.remove(d.house_node("Black and Yellow Axe Hatchet"))
            d.give_placeholder_item("camera", "Polaroid Camera", Color(0.2, 0.2, 0.22))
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

func set_initial_locks():
    # Board, step 2: office and kid's room locked, both bathrooms open,
    # side (kitchen) door locked, front door open, laundry boarded up.
    d.door("CommonInsideDoorOffice").lock("office_key")
    d.door("CommonInsideDoorKidsRoom").lock("set_of_keys")
    d.door("CommonInsideDoorBathroomFirstFloor").unlock()
    d.door("CommonInsideDoorSecondFloorBathroom").unlock()
    d.door("GlassWindowDoor").lock()
    # The keys only show up after the demon drops them in the first encounter
    if not d.player.has_item("set_of_keys"):
        d.set_node_enabled(keys_node(), false)
    # The Hicks polaroid belongs to Act 2
    d.set_node_enabled(d.house_node("StoryTriggers/P_HicksDevise"), false)
    # The old test trigger is replaced by the first_encounter beat
    d.remove(d.game.get_node_or_null("FirstEncounterTrigger"))

# ---------------------------------------------------------------- beats

func arrival() -> void:
    # Step 0 (voicemail) and 1 (drive over) happen in Intro/CarTransition.
    # Richard's call-outs fire from the CalloutTrigger areas in Game.tscn.
    d.objective("Find Madeline")
    set_initial_locks()
    var door_trigger := d.spawn_trigger("front door", Locations.FRONT_DOOR_INSIDE, Vector3(3.0, 2.0, 1.5))
    await d.wait_for_trigger(door_trigger)
    d.remove(door_trigger)

func explore() -> void:
    # Step 2: nothing downstairs; the picture of Christina in the master bedroom.
    d.objective("Search the house for Madeline")
    var picture := d.spawn_prop("framed photo of Christina", "box", Vector3(0.3, 0.4, 0.05),
        Color(0.55, 0.42, 0.3), "Look at the photo", Locations.MASTER_PICTURE, 200.0)
    await picture.interacted
    d.remove(picture)
    await d.flashback("A")

func first_encounter() -> void:
    # Step 2, continued: someone comes in the front door. Hide or start over.
    d.objective("")
    var hide := d.spawn_hide_spot("wardrobe", Locations.MASTER_HIDE, 180.0)
    d.door("FrontDoor").set_open(true)
    await d.wait(1.0)
    await d.say("", "Downstairs, the front door opens. Keys hit the table.")
    d.set_node_enabled(keys_node(), true)
    d.set_heartbeat(true)
    d.objective("Hide!")
    d.ghost.spawn_at(Locations.FRONT_DOOR_INSIDE + Vector3.UP * 0.3)
    await d.ghost_walk(Locations.UPSTAIRS_HALL)
    await d.ghost_walk(Locations.MASTER_BEDROOM)
    d.ghost.linger(6.0, true)
    d.ghost.play_voice(SynthSounds.demon_laugh())
    d.say("", "The demon laughs softly.")
    await d.wait(6.0)
    await d.ghost_walk(Locations.FRONT_DOOR_INSIDE, false)
    d.ghost.despawn()
    d.door("FrontDoor").set_open(false)
    d.set_heartbeat(false)
    await d.say("", "Downstairs, the washer and dryer shut off.")
    if d.player.is_hidden():
        d.objective("Leave the wardrobe")
        await hide.player_exited
    d.remove(hide)

func keys_and_camera() -> void:
    # Steps 3/4: keys on the living room table, the hatchet (crowbar on the
    # board) opens the boarded-up laundry room, the camera is inside.
    d.objective("Get into the laundry room")
    var camera := d.spawn_item("camera", "Polaroid Camera", Vector3(0.16, 0.12, 0.1),
        Color(0.2, 0.2, 0.22), Locations.LAUNDRY_SHELF)
    await d.wait_for_item("camera")
    d.say("", "A photo is tucked into the camera strap.")
    await d.wait(1.5)
    await d.flashback("B")

func monologue() -> void:
    # Step 5: Richard talks to himself on the way to the front door, which slams.
    d.objective("Go back downstairs")
    var door_trigger := d.spawn_trigger("front door slam", Locations.FRONT_DOOR_INSIDE, Vector3(3.0, 2.0, 2.0))
    var lines := [
        "[PLACEHOLDER monologue - not written yet]",
        "Christy... I let it all go to hell after you.",
        "Maddy deserved better than me. She still does.",
        "Just let her be okay. Please.",
    ]
    for line in lines:
        await d.say("Richard", line)
        if door_trigger.contains_player():
            break
    await d.wait_for_trigger(door_trigger)
    d.remove(door_trigger)
    d.door("FrontDoor").slam()
    d.door("FrontDoor").lock()
    await d.say("Richard", "What the hell?", "res://Audio/Voice/Richard/scared/oh_shit.mp3")

func kids_room() -> void:
    # Step 6: the keys open Madeline's room. Crib + bear -> flashback C, then
    # the demon corners Richard and the camera flash drives it off.
    d.objective("Get into Madeline's room")
    var crib := d.spawn_prop("crib", "box", Vector3(0.7, 0.9, 1.2), Color(0.85, 0.82, 0.75), "Look in the crib",
        Locations.KIDS_CRIB)
    crib.interactive_area.enabled = false
    var bear := d.spawn_prop("teddy bear", "sphere", Vector3(0.25, 0.3, 0.25), Color(0.55, 0.35, 0.2), "Pick up the bear",
        Locations.KIDS_CRIB + Vector3(0.0, 1.0, 0.0))
    var hide := d.spawn_hide_spot("closet", Locations.KIDS_HIDE, 90.0)
    await bear.interacted
    d.remove(bear)
    await d.flashback("C")

    d.set_heartbeat(true)
    d.ghost.flee_point_local = Locations.FRONT_DOOR_INSIDE
    d.ghost.spawn_at(Locations.OUTSIDE_KIDS_DOOR + Vector3.UP * 0.3)
    d.objective("Use the camera! [F] to flash")
    await d.ghost_chase_until_gone(true)
    d.set_heartbeat(false)
    d.objective("")
    await d.say("Richard", "Okay. Okay. Get it together.", "res://Audio/Voice/Richard/sighs_oks_etc/ok.mp3")
    d.remove(hide)
    d.remove(crib)
