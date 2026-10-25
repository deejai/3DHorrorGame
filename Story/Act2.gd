extends RefCounted

class_name Act2

## Act 2, steps 7-12 in docs/STORY.md: the polaroids.
## Three photos (master bedroom, dining room, fridge) can be found in any order,
## but their memories always play in the same sequence. After the second one
## every door slams and the upstairs bathroom mirror gives up the office key.
## The office photo ends with Richard thrown out of the window into the
## backyard, where he has to hide. Then the backyard and laundry photos.

const BEATS := ["free_explore", "two_photos", "mirror", "office", "backyard", "laundry_photo"]

## Memories for the any-order set, in the order they play
const SET_SEQUENCE := ["HAPPY", "H", "ACCIDENT"]
const SET_SPOTS := {
    "master bedroom": Locations.MASTER_POLAROID,
    "dining room": Locations.DINING_TABLE,
    "fridge": Locations.FRIDGE_FRONT,
}

var d: StoryDirector
var set_props: Dictionary = {}
signal set_photo_found

func _init(director: StoryDirector):
    d = director

func start_position(id: String):
    match id:
        "free_explore", "two_photos": return [Locations.KIDS_ROOM, 0.0]
        "mirror", "office": return [Locations.UPSTAIRS_HALL, 0.0]
        "backyard": return [Locations.BELOW_OFFICE_WINDOW, 180.0]
        "laundry_photo": return [Locations.PLAYGROUND, 0.0]
    return null

func run(id: String) -> void:
    match id:
        "free_explore": await free_explore()
        "two_photos": await two_photos()
        "mirror": await mirror()
        "office": await office()
        "backyard": await backyard()
        "laundry_photo": await laundry_photo()

func restore(id: String):
    match id:
        "free_explore":
            unlock_house()
            spawn_set_photos()
            enable_hicks_photo()
        "two_photos":
            pass
        "mirror":
            d.give_placeholder_item("office_key", "Office Key", Color(0.8, 0.65, 0.2))
        "office":
            d.door("GlassWindowDoor").unlock()
        "backyard", "laundry_photo":
            pass

# ---------------------------------------------------------------- helpers

func unlock_house():
    # Board: everything opens except the outside side door and the office
    for name in StoryDirector.ALL_DOORS:
        if name not in ["GlassWindowDoor", "CommonInsideDoorOffice", "FrontDoor"]:
            d.door(name).unlock()

func set_found_count() -> int:
    return GameStateTracker.flags.get("set_found", []).size()

func spawn_set_photos():
    var found: Array = GameStateTracker.flags.get("set_found", [])
    for spot in SET_SPOTS:
        if spot in found:
            continue
        var prop := d.spawn_polaroid(spot, SET_SPOTS[spot])
        set_props[spot] = prop
        prop.interacted.connect(_on_set_photo.bind(spot))

func _on_set_photo(spot: String):
    var found: Array = GameStateTracker.flags.get("set_found", [])
    if spot in found:
        return
    d.remove(set_props.get(spot))
    var memory: String = SET_SEQUENCE[found.size()]
    found.append(spot)
    GameStateTracker.flags["set_found"] = found
    await d.flashback(memory)
    set_photo_found.emit()

## The existing Hicks polaroid in the living room (House/StoryTriggers) becomes
## an optional photo that plays flashback G.
func enable_hicks_photo():
    var hicks = d.house_node("StoryTriggers/P_HicksDevise")
    if hicks == null or GameStateTracker.flags.get("seen_G", false):
        d.remove(hicks)
        return
    d.set_node_enabled(hicks, true)
    hicks.use_director = true
    hicks.interacted.connect(func():
        d.remove(hicks)
        d.flashback("G"))

func hide_hicks_photo():
    d.set_node_enabled(d.house_node("StoryTriggers/P_HicksDevise"), false)

# ---------------------------------------------------------------- beats

func free_explore() -> void:
    unlock_house()
    spawn_set_photos()
    enable_hicks_photo()
    await d.say("Richard", "Maddy's pictures... Christy's... Why are they all over the house?")

func two_photos() -> void:
    d.objective("Look for photographs")
    while set_found_count() < 2:
        await set_photo_found

func mirror() -> void:
    # Step 9: every door slams; the upstairs bathroom mirror jumpscare.
    for name in StoryDirector.ALL_DOORS:
        d.door(name).set_open(false)
    d.play_stream(SynthSounds.slam(), 4.0)
    await d.say("", "Every door in the house slams shut at once.")
    d.objective("Something is wrong upstairs")
    var mirror_prop := d.spawn_prop("bathroom mirror", "box", Vector3(0.7, 0.9, 0.05), Color(0.7, 0.8, 0.85),
        "Look in the mirror", Locations.BATHROOM_MIRROR + Vector3(0, 1.1, 0))
    await mirror_prop.interacted
    # Jumpscare: the demon's face in the glass, a flash, the mirror breaks
    d.ghost.spawn_at(Locations.BATHROOM_MIRROR + Vector3(0.0, 0.3, 0.6))
    d.ghost.linger(0.0)
    d.player.gui.flash_screen()
    d.play_stream(SynthSounds.glass_smash(), 2.0)
    d.play_stream(SynthSounds.screech(), -6.0)
    d.play_sound("res://Audio/Voice/Richard/scared/quick_scream.mp3")
    await d.wait(0.7)
    d.ghost.despawn()
    d.remove(mirror_prop)
    d.spawn_prop("broken mirror", "box", Vector3(0.7, 0.9, 0.05), Color(0.3, 0.33, 0.35), "",
        Locations.BATHROOM_MIRROR + Vector3(0, 1.1, 0)).interactive_area.enabled = false
    d.spawn_item("office_key", "Office Key", Vector3(0.1, 0.02, 0.04), Color(0.8, 0.65, 0.2),
        Locations.BATHROOM_MIRROR + Vector3(0, 0.0, 0.5))
    d.objective("Pick up the key")
    await d.wait_for_item("office_key")

func office() -> void:
    # Step 10: the office photo, then Richard is thrown out of the window.
    d.objective("Open the office")
    var photo := d.spawn_polaroid("office desk", Locations.OFFICE_DESK)
    await photo.interacted
    d.remove(photo)
    await d.flashback("PHONE")

    await d.player.gui.fade_to_black(0.3).finished
    d.play_sound("res://Audio/Voice/Richard/scared/uagh.mp3")
    d.player.teleport(Locations.BELOW_OFFICE_WINDOW + Vector3.UP * 0.8, 180.0)
    await d.say("", "Something throws Richard through the office window.")
    var fade := d.player.gui.create_tween()
    fade.tween_property(d.player.gui.fade_rect, "color:a", 0.0, 0.8)

    # Hide in the playground until it gives up
    var hide := d.spawn_hide_spot("playground tube", Locations.PLAYGROUND_HIDE, 0.0)
    d.door("GlassWindowDoor").unlock()
    d.set_heartbeat(true)
    d.objective("Hide in the playground!")
    # A few seconds to get out of sight, then it comes out of the kitchen door
    # and searches the playground. It only chases if it actually sees Richard.
    await d.wait(5.0)
    d.ghost.flee_point_local = Locations.KITCHEN_DOOR_OUTSIDE
    d.ghost.spawn_at(Locations.KITCHEN_DOOR_OUTSIDE + Vector3.UP * 0.3)
    await d.ghost_walk(Locations.PLAYGROUND)
    d.ghost.linger(5.0, true)
    await d.wait(5.0)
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
    var photo := d.spawn_polaroid("playground", Locations.PLAYGROUND)
    await photo.interacted
    d.remove(photo)
    await d.flashback("WATCHED")

func laundry_photo() -> void:
    # Step 12
    d.objective("Go back inside through the kitchen")
    var photo := d.spawn_polaroid("laundry room", Locations.LAUNDRY_ROOM)
    await photo.interacted
    d.remove(photo)
    await d.flashback("I")
    while set_found_count() < SET_SPOTS.size():
        d.objective("There's still a photograph somewhere downstairs")
        await set_photo_found
