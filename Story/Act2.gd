extends RefCounted

class_name Act2

## Act 2, steps 7-12 in docs/STORY.md: the six polaroids from Christina's car.
## The first three (master bedroom, dining room, fridge) can be found in any
## order, but their memories always play in the same sequence. After the third
## one every door slams, the bathroom mirror breaks and the office opens.
## The office photo ends with Richard thrown out of the window into the
## backyard, where he has to hide. Then the backyard and laundry photos, and
## Christina's necklace.

const BEATS := ["free_explore", "family_photos", "mirror", "office", "backyard", "laundry_photo"]

## Memories for the any-order set, in the order they play
const SET_SEQUENCE := ["D", "E", "F"]
const SET_SPOTS := {
    "master bedroom": Locations.MASTER_POLAROID,
    "dining room": Locations.DINING_TABLE,
    "fridge": Locations.FRIDGE_FRONT,
}

# These three are family photos. Which memory plays depends on the order, not on the photo.
const SET_PICTURES: Dictionary = {
    "master bedroom": "dance",
    "dining room": "birthday",
    "fridge": "maddy",
}

var d: StoryDirector
var set_props: Dictionary = {}
var offering_box: StoryProp = null
signal set_photo_found

func _init(director: StoryDirector):
    d = director

func start_position(id: String):
    match id:
        "free_explore", "family_photos": return [Locations.KIDS_ROOM, 0.0]
        "mirror", "office": return [Locations.UPSTAIRS_HALL, 0.0]
        "backyard": return [Locations.BELOW_OFFICE_WINDOW, 0.0]
        "laundry_photo": return [Locations.PLAYGROUND, 0.0]
    return null

func run(id: String) -> void:
    match id:
        "free_explore": await free_explore()
        "family_photos": await family_photos()
        "mirror": await mirror()
        "office": await office()
        "backyard": await backyard()
        "laundry_photo": await laundry_photo()

func restore(id: String):
    match id:
        "free_explore":
            unlock_house()
            spawn_set_photos()
        "family_photos":
            pass
        "mirror":
            open_office()
            spawn_broken_mirror()
        "office":
            d.door("GlassWindowDoor").unlock()
        "backyard":
            pass
        "laundry_photo":
            d.give_placeholder_item("necklace", "Christina's Necklace", Color(0.75, 0.77, 0.8))
            d.use_scene(d.player.inventory_items["necklace"], "Necklace")
            d.player.use_item("mystery_key")
            spawn_offering_box()
            offering_box.interactive_area.enabled = false
            offering_box.get_node("OfferingBox/Lid").rotation.x = -1.9

# ---------------------------------------------------------------- helpers

func unlock_house():
    # Board: everything opens except the outside side door and the office
    for name in StoryDirector.ALL_DOORS:
        if name not in ["GlassWindowDoor", "CommonInsideDoorOffice", "FrontDoor"]:
            d.door(name).unlock()

func spawn_offering_box():
    offering_box = d.spawn_prop("offering box", "box", Vector3(0.34, 0.14, 0.22), Color(0.13, 0.07, 0.05), "Open the box",
        Locations.OFFERING_BOX, Locations.OFFERING_BOX_YAW)
    d.use_scene(offering_box, "OfferingBox")

# The Hicks locked away what they took from Christina for the ritual
func open_offering_box():
    offering_box.interactive_area.enabled = true
    d.objective("Open the box")
    await offering_box.interacted
    while not d.player.use_item("mystery_key"):
        d.objective("Find the heart-shaped key on the dining table")
        await d.say("", "It's locked. The keyhole is shaped like a heart.")
        if not d.player.has_item("mystery_key"):
            await d.wait_for_item("mystery_key")
            d.objective("Open the box in the laundry room")
        await offering_box.interacted

    offering_box.interactive_area.enabled = false
    d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 20.3, 21.3)
    var lid: Node3D = offering_box.get_node("OfferingBox/Lid")
    while lid.rotation.x > -1.9:
        lid.rotation.x -= 0.08
        await d.wait(0.02)

func spawn_broken_mirror():
    var mirror_prop: StoryProp = d.spawn_prop("broken mirror", "box", Vector3(0.7, 0.9, 0.05), Color(0.3, 0.33, 0.35), "",
        Locations.BATHROOM_MIRROR + Vector3(0.0, 1.1, 0.0), 90.0)
    mirror_prop.interactive_area.enabled = false
    d.use_scene(mirror_prop, "BrokenMirror")

func open_office():
    d.door("CommonInsideDoorOffice").unlock()
    d.door("CommonInsideDoorOffice").set_open(true)

func set_found_count() -> int:
    return GameStateTracker.flags.get("set_found", []).size()

func spawn_set_photos():
    var found: Array = GameStateTracker.flags.get("set_found", [])
    for spot in SET_SPOTS:
        if spot in found:
            continue
        var prop: StoryTrigger = d.spawn_polaroid(spot, SET_SPOTS[spot], SET_PICTURES[spot])
        set_props[spot] = prop
        prop.interacted.connect(_on_set_photo.bind(spot))

func _on_set_photo(spot: String):
    var found: Array = GameStateTracker.flags.get("set_found", [])
    if spot in found:
        return
    var memory: String = SET_SEQUENCE[found.size()]
    found.append(spot)
    GameStateTracker.flags["set_found"] = found
    d.player.frozen = true
    if found.size() == 1:
        d.say("Richard", "This is ours. It was in Christy's car.")
    await d.pick_up_photo(set_props.get(spot), 3.5 if found.size() == 1 else 2.5)
    await d.flashback(memory)
    # The next checkpoint is only after the third photo
    GameStateTracker.save_game_state()
    d.player.frozen = false
    set_photo_found.emit()

# She stands in the upstairs hall until Richard gets close
func glimpse_christina():
    var figure: Node3D = d.spawn_christina(Locations.UPSTAIRS_HALL)
    var trigger: PlayerTrigger = d.spawn_trigger("christina", Locations.UPSTAIRS_HALL, Vector3(3.5, 2.0, 3.5))
    await d.wait_for_trigger(trigger)
    await d.say("Richard", "Christy?")
    d.remove(figure)
    d.remove(trigger)

# ---------------------------------------------------------------- beats

func free_explore() -> void:
    unlock_house()
    spawn_set_photos()
    await d.say("Richard", "Where the hell is this girl?", "res://Audio/Voice/Richard/calling_out/where_the_hell_is_this_girl.mp3", 16.0) # a very quiet take

func family_photos() -> void:
    d.objective("Look for photographs")
    while set_found_count() < SET_SPOTS.size():
        if set_found_count() == 2:
            glimpse_christina()
        await set_photo_found

func mirror() -> void:
    # Step 9: every door slams. Christina looks out of the bathroom mirror, then
    # it's the demon, the glass breaks and the office opens across the hall.
    for name in StoryDirector.ALL_DOORS:
        d.door(name).set_open(name == "CommonInsideDoorSecondFloorBathroom")
    d.play_stream(SynthSounds.slam(), 4.0)
    await d.say("", "Every door in the house slams shut but one.")
    d.objective("Check the upstairs bathroom")
    var mirror_position: Vector3 = Locations.BATHROOM_MIRROR + Vector3(0.0, 1.1, 0.0)
    var mirror_prop: StoryProp = d.spawn_prop("bathroom mirror", "box", Vector3(0.7, 0.9, 0.05), Color(0.7, 0.8, 0.85),
        "Look in the mirror", mirror_position, 90.0)
    d.use_scene(mirror_prop, "Mirror")
    await mirror_prop.interacted
    d.objective("")
    mirror_prop.interactive_area.enabled = false
    # She stands behind Richard in the glass, then her eyes light up
    var christina: Sprite3D = d.make_christina(0.8)
    christina.position.z = 0.04
    mirror_prop.add_child(christina)
    await d.say("Richard", "Christy...")
    christina.texture = load(StoryDirector.CHRISTINA_EYES)
    await d.wait(0.6)

    # Jumpscare: the demon's face in the glass, a flash, the mirror breaks
    d.player.gui.flash_screen()
    # Back a step if he's right up against the glass, or it would appear behind him. The flash hides it.
    if d.player.position.x < -3.2:
        d.player.teleport(Locations.UPSTAIRS_BATHROOM + Vector3(0.7, 0.8, -0.2), 90.0)
        # Until the next physics step it would still bump into where he stood
        await d.get_tree().physics_frame
        await d.get_tree().physics_frame
    d.ghost.spawn_at(Locations.BATHROOM_MIRROR + Vector3(0.9, 0.3, 0.0))
    d.ghost.can_catch = false
    d.ghost.linger(0.0)
    var to_player: Vector3 = d.player.global_position - d.ghost.global_position
    d.ghost.get_node("ladymonstermodel").rotation.y = atan2(to_player.x, to_player.z)
    d.ghost.scream(1.0)
    d.play_stream(SynthSounds.glass_smash(), 2.0)
    d.play_stream(SynthSounds.screech(), -6.0)
    d.play_sound("res://Audio/Voice/Richard/scared/quick_scream.mp3")
    await d.wait(1.0)
    d.ghost.scream(0.0)
    d.ghost.despawn()
    d.remove(mirror_prop)
    spawn_broken_mirror()

    await d.wait(1.5)
    open_office()
    d.say("", "Across the hall, the office door creaks open.")
    await d.play_clip(StoryDirector.FIRST_ENCOUNTER_CUES, 0.0, 1.4)

func office() -> void:
    # Step 10: the office photo, then Richard is thrown out of the window.
    d.objective("Look in the office")
    var photo: StoryTrigger = d.spawn_polaroid("office desk", Locations.OFFICE_DESK, "plan")
    await photo.interacted
    await d.pick_up_photo(photo)
    await d.flashback("G")

    await d.player.gui.fade_to_black(0.3).finished
    d.play_sound("res://Audio/Voice/Richard/scared/uagh.mp3")
    d.player.teleport(Locations.BELOW_OFFICE_WINDOW + Vector3.UP * 0.8, 0.0) # facing the playground
    await d.say("", "Something throws Richard through the office window.")
    var fade := d.player.gui.create_tween()
    fade.tween_property(d.player.gui.fade_rect, "color:a", 0.0, 0.8)

    # Hide in the playground until it gives up
    var hide: HideSpot = d.spawn_hide_spot("playground house", Locations.PLAYGROUND_HIDE, Vector3(2.6, 1.8, 0.8))
    # Crouching behind the top of the slide, where he can see out
    hide.view_offset = Vector3(-0.25, 0.33, 0.0)
    d.set_heartbeat(true)
    d.objective_hide("Hide in the playground!", hide)
    # A few seconds to get out of sight, then it comes out of the kitchen door
    # and searches the playground. It only chases if it actually sees Richard.
    await d.wait(5.0)
    d.ghost.flee_point_local = Locations.KITCHEN_DOOR_OUTSIDE
    d.door("GlassWindowDoor").unlock()
    d.ghost.spawn_at(Locations.KITCHEN_DOOR_INSIDE + Vector3.UP * 0.3)
    await d.ghost_walk(Locations.PLAYGROUND)
    # A camera flash sends it away early
    if d.ghost.active:
        d.ghost.linger(5.0, true)
        await d.wait(5.0)
    if d.ghost.active:
        d.ghost.flee()
        await d.ghost.fled
    d.set_heartbeat(false)
    if d.player.is_hidden():
        d.objective("Leave the hiding spot")
        await hide.player_exited
    d.remove(hide)

func backyard() -> void:
    # Step 11
    d.objective("Search the backyard")
    var photo: StoryTrigger = d.spawn_polaroid("playground", Locations.PLAYGROUND, "crash")
    await photo.interacted
    await d.pick_up_photo(photo)
    await d.flashback("H")

func laundry_photo() -> void:
    # Step 12, then the turning point: Richard takes back the necklace the Hicks
    # stole from the car, and the demon loses its temper.
    d.objective("Go in through the kitchen and check the laundry room")
    spawn_offering_box()
    offering_box.interactive_area.enabled = false
    var photo: StoryTrigger = d.spawn_polaroid("laundry room", Locations.LAUNDRY_ROOM, "summoning")
    await photo.interacted
    await d.pick_up_photo(photo)
    await d.flashback("I")
    await open_offering_box()
    var necklace: InventoryItem = d.spawn_item("necklace", "Christina's Necklace", Vector3(0.12, 0.02, 0.12), Color(0.75, 0.77, 0.8),
        Locations.LAUNDRY_ROOM)
    d.use_scene(necklace, "Necklace")
    necklace.position = offering_box.position + Vector3.UP * 0.07
    d.objective("Take Christina's necklace")
    await d.wait_for_item("necklace")
    await d.say("Richard", "She never took this off.")
