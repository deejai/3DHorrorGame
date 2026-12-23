extends Node

class_name StoryDirector

## Runs the story as a list of beats (see Act1.gd, Act2.gd, Act3.gd and
## docs/STORY.md). Each beat is a coroutine built from the primitives below.
##
## Checkpoints: the id of the beat being played is saved when it starts.
## Getting caught reloads Game.tscn; the director then calls `restore()` for
## every earlier beat (which rebuilds the world state that beat leaves behind,
## without playing it) and starts again from the checkpoint beat.

signal beat_started(id: String)

const FIRST_ENCOUNTER_CUES: String = "res://Audio/Placeholders/firstencountercues.mp3"
const CHRISTINA: String = "res://Images/flashbacks/christina_figure.png"
const CHRISTINA_EYES: String = "res://Images/flashbacks/christina_figure_eyes.png"
const POLAROID_SCENE: PackedScene = preload("res://Triggers/StoryTrigger/StoryTrigger.tscn")

var game: Game
var player: Player
var ghost: Ghost
var acts: Array = []
var bathroom_cabinet: Node3D
var current_beat: String = ""
var failing: bool = false
## Story-created nodes live here so they're easy to find in the remote tree
var objects: Node3D
var heartbeat: AudioStreamPlayer
var music: AudioStreamPlayer = null
var mirror: StoryProp

# How close she comes when she catches him, and where her eyes are
const FACE_DISTANCE: float = 0.75
const FACE_HEIGHT: float = 1.32

func _init(game_node: Game):
    game = game_node
    name = "StoryDirector"

func _ready():
    player = game.player
    ghost = game.ghost
    objects = Node3D.new()
    objects.name = "StoryObjects"
    game.add_child(objects)
    acts = [Act1.new(self), Act2.new(self), Act3.new(self)]
    ghost.caught_player.connect(fail)

    heartbeat = AudioStreamPlayer.new()
    heartbeat.stream = SynthSounds.heartbeat()
    heartbeat.volume_db = -5.0
    add_child(heartbeat)

func all_beats() -> Array:
    var list := []
    for act in acts:
        for id in act.BEATS:
            list.append({"id": id, "act": act})
    return list

func start():
    Lamp.rage = 0.0
    # Let physics register the house before props are dropped onto it
    await get_tree().physics_frame
    await get_tree().physics_frame

    var resume_id: String = GameStateTracker.checkpoint
    # Saves from before a beat was renamed or removed start the story over
    if resume_id != "" and not all_beats().any(func(beat): return beat.id == resume_id):
        printerr("Unknown checkpoint, starting over: ", resume_id)
        GameStateTracker.reset_game_state()
        resume_id = ""
    var resuming := resume_id != ""
    var reached := not resuming
    # Whatever was playing where the last game stopped
    AudioManager.ambience_player.set_mode(AmbiencePlayer.Mode.MIN)
    for beat in all_beats():
        if not reached and beat.id == resume_id:
            reached = true
            var start_at = beat.act.start_position(beat.id)
            if start_at:
                # Locations are on the floor; the player's centre is 0.8 m above his feet
                player.teleport(start_at[0] + Vector3.UP * 0.8, start_at[1])
                if start_at[0].y > 2.0:
                    AudioManager.ambience_player.set_mode(AmbiencePlayer.Mode.WITH_BASS)
        if not reached:
            if Main.debug or OS.has_feature("headless"):
                printerr("[story] restore: ", beat.id)
            beat.act.restore(beat.id)
            # Getting items back isn't news to the player
            player.gui.feedback_label.visible = false
            continue
        current_beat = beat.id
        GameStateTracker.set_checkpoint(beat.id)
        beat_started.emit(beat.id)
        if Main.debug or OS.has_feature("headless"):
            printerr("[story] beat: ", beat.id)
        await beat.act.run(beat.id)
        # Caught as the beat ended: don't start or save the next one
        if failing or not is_inside_tree():
            return

func _unhandled_input(event):
    if Main.debug and event.is_action_pressed("DEBUG_next_checkpoint"):
        skip_to_next_checkpoint()

func skip_to_next_checkpoint():
    var beats := all_beats()
    for i in range(beats.size() - 1):
        if beats[i].id == current_beat:
            GameStateTracker.set_checkpoint(beats[i + 1].id)
            reload()
            return

# ---------------------------------------------------------------- failing

func fail():
    if failing:
        return
    failing = true
    player.frozen = true
    objective("")
    player.gui.show_subtitle("", 0.0)
    await face_the_demon()
    play_sound("res://Audio/Voice/Richard/scared/agony.mp3", 6.0)
    await player.gui.fade_to_black(0.12).finished
    await wait(0.9)
    player.gui.fade_to_black(0.1, "You were caught")
    await wait(2.0)
    reload()

# Wherever she came from, the last thing he sees is her face
func face_the_demon():
    var away: Vector3 = ghost.global_position - player.global_position
    away.y = 0.0
    if away.length() < 0.1:
        away = -player.global_basis.z
    away = away.normalized()
    ghost.linger(10.0)
    ghost.global_position = Vector3(player.global_position.x, ghost.global_position.y, player.global_position.z) + away * FACE_DISTANCE
    ghost.get_node("ladymonstermodel").global_rotation.y = atan2(-away.x, -away.z)
    ghost.scream(1.0)
    play_stream(SynthSounds.screech(), 0.0)

    var yaw: float = player.global_rotation.y
    var pitch: float = player.camera_node.rotation.x
    var turned: float = 0.0
    while turned < 1.0:
        await wait(0.001)
        turned = min(1.0, turned + get_process_delta_time() / 0.15)
        var look: Vector3 = ghost.global_position + Vector3.UP * FACE_HEIGHT - player.camera_node.global_position
        player.global_rotation.y = lerp_angle(yaw, atan2(-look.x, -look.z), turned)
        player.camera_node.rotation.x = lerp(pitch, atan2(look.y, Vector2(look.x, look.z).length()), turned)
    await wait(0.6)

func reload():
    get_tree().paused = false
    Main.in_cutscene = false
    Main.transition_node.transition_to(load("res://Game.tscn"), 1.5)

# ---------------------------------------------------------------- timing

func wait(seconds: float) -> void:
    var timer := Timer.new()
    timer.one_shot = true
    add_child(timer)
    timer.start(seconds)
    await timer.timeout
    timer.queue_free()

func wait_for_item(lookup_name: String) -> void:
    while not player.has_item(lookup_name):
        await player.item_picked_up

func wait_for_trigger(trigger: PlayerTrigger) -> void:
    await get_tree().physics_frame
    if trigger.contains_player():
        return
    await trigger.player_entered

# ---------------------------------------------------------------- ghost

## Walks the ghost to a point. If it spots the player on the way it chases;
## if it then loses them it searches, and afterwards carries on to the point.
func ghost_walk(local_position: Vector3, look_for_player: bool = true) -> void:
    while true:
        ghost.walk_to(local_position, look_for_player)
        var result := await SignalRace.first([ghost.arrived, ghost.search_finished, ghost.fled])
        # Arrived, or flashed away. After a search it carries on to the point.
        if result != 1 or not is_inside_tree():
            return

## Chases until the player flashes it away (returns true) or it gives up (false).
func ghost_chase_until_gone(high: bool) -> bool:
    ghost.chase(high)
    var result := await SignalRace.first([ghost.fled, ghost.search_finished])
    if result == 1:
        ghost.flee()
        await ghost.fled
        return false
    return true

# ---------------------------------------------------------------- text & sound

func objective(text: String, urgent: bool = false):
    player.gui.set_objective("" if failing else text, urgent)

# The order to flash her is done as soon as he has
func objective_after_flash(text: String):
    var order: String = player.gui.objective_label.text
    await ghost.stunned
    if player.gui.objective_label.text == order:
        objective(text, text != "")

# Tells him to hide, and once he's inside, to stay there
func objective_hide(text: String, hide: HideSpot):
    if player.hide_spot == hide:
        objective("Stay hidden until it's gone")
    else:
        objective(text, true)
    hide.player_entered.connect(objective.bind("Stay hidden until it's gone"))
    hide.player_exited.connect(objective.bind(text, true))

# The danger is over, so climbing out no longer brings the hint back
func objective_hide_over(hide: HideSpot):
    hide.player_exited.disconnect(objective)
    hide.player_exited.connect(objective.bind(""))
    if player.hide_spot != hide:
        objective("")

## Shows a subtitle. With `audio`, plays that clip and keeps the line up while it plays.
func say(speaker: String, text: String, audio: String = "", volume_db: float = 0.0) -> void:
    # Without a speaker it's a sound
    var line := "(" + text + ")" if speaker == "" else speaker + ": " + text
    var duration: float = max(2.0, text.length() * 0.065)
    if audio != "":
        var sound := play_sound(audio, volume_db)
        duration = max(duration, sound.stream.get_length())
    # The scene around him runs on for a moment after he is caught, but nobody hears it any more
    if not failing:
        player.gui.show_subtitle(line, duration)
    await wait(duration)

func play_sound(path: String, volume_db: float = 0.0) -> AudioStreamPlayer:
    return play_stream(load(path), volume_db)

func play_stream(stream: AudioStream, volume_db: float = 0.0) -> AudioStreamPlayer:
    var sound := AudioStreamPlayer.new()
    sound.stream = stream
    sound.volume_db = volume_db
    add_child(sound)
    sound.play()
    sound.finished.connect(sound.queue_free)
    return sound

# Background music for a beat. Replaces whatever was playing.
func play_music(path: String, volume_db: float = -10.0):
    remove(music)
    music = AudioStreamPlayer.new()
    music.stream = load(path)
    music.volume_db = volume_db
    music.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(music)
    music.play()

const MUSIC_FADE_SPEED: float = 9.0

func fade_out_music():
    while is_instance_valid(music) and music.volume_db > -70.0:
        await wait(0.001)
        music.volume_db -= MUSIC_FADE_SPEED * get_process_delta_time()

# Plays part of a recording and waits for it to finish
func play_clip(path: String, from: float, to: float, volume_db: float = 0.0):
    var sound: AudioStreamPlayer = play_sound(path, volume_db)
    sound.seek(from)
    await wait(to - from)
    if is_instance_valid(sound):
        sound.queue_free()

func set_heartbeat(on: bool):
    if on and not heartbeat.playing:
        heartbeat.play()
    elif not on:
        heartbeat.stop()

func flashback(id: String) -> void:
    var was_frozen := player.frozen
    player.frozen = true
    var fb := FlashbackPlayer.new()
    game.add_child(fb)
    await fb.play(Flashbacks.get_data(id))
    player.frozen = was_frozen

# ---------------------------------------------------------------- world

func door(node_name: String) -> DoorAssembly:
    return game.get_node("NavigationRegion3D/House/" + node_name)

const ALL_DOORS := ["FrontDoor", "CommonInsideDoorBathroomFirstFloor", "CommonInsideDoorMasterBedroom",
    "CommonInsideDoorSecondFloorBathroom", "CommonInsideDoorKidsRoom", "CommonInsideDoorOffice",
    "GlassWindowDoor", "HarryPotterClosetDoor", "LaundryRoomDoor"]

func house_node(path: String) -> Node:
    return game.get_node_or_null("NavigationRegion3D/House/" + path)

# A lamp in Objects/House/Lights.tscn
func lamp(node_name: String) -> Lamp:
    return game.get_node("Lights/" + node_name)

func put_out(node_names: Array, out: bool = true):
    for node_name in node_names:
        lamp(node_name).out = out
    dim_reflections()

func light_everything():
    for node in get_tree().get_nodes_in_group("lamps"):
        node.out = false
    dim_reflections()

const REFLECTION: float = 0.8
const DARK_REFLECTION: float = 0.1

# The reflections in a room were recorded with its lamps on, and would go on shining without them
func dim_reflections():
    for probe in game.get_node("Lights/Reflections").get_children():
        var room: AABB = AABB(probe.global_position - probe.size / 2.0, probe.size)
        var lamps: Array = get_tree().get_nodes_in_group("lamps").filter(func(node): return room.has_point(node.global_position))
        if lamps.is_empty():
            continue

        var burning: int = lamps.filter(func(node): return not node.out).size()
        probe.intensity = max(DARK_REFLECTION, REFLECTION * burning / lamps.size())

func strike_lightning():
    game.get_node("Lights/Moon").strike()

# The demon looks straight at him, all at once or slowly
func turn_ghost_to_player(seconds: float = 0.0):
    var model: Node3D = ghost.get_node("ladymonstermodel")
    var to_player: Vector3 = player.camera_node.global_position - ghost.global_position
    var from: float = model.global_rotation.y
    var to: float = atan2(to_player.x, to_player.z)
    var turned: float = 0.0
    while turned < 1.0 and seconds > 0.0:
        await wait(0.001)
        turned = min(1.0, turned + get_process_delta_time() / seconds)
        model.global_rotation.y = lerp_angle(from, to, smoothstep(0.0, 1.0, turned))
    model.global_rotation.y = to

# Walks Richard a few steps and turns his head to something, while he's frozen.
# Only sideways, so gravity keeps him on the floor.
func step_and_look(to: Vector3, look_at: Vector3, seconds: float):
    var from: Vector3 = player.position
    var yaw: float = player.rotation.y
    var pitch: float = player.camera_node.rotation.x
    var look: Vector3 = look_at - to - Vector3.UP * 1.6
    var moved: float = 0.0
    while moved < 1.0:
        await wait(0.001)
        moved = min(1.0, moved + get_process_delta_time() / seconds)
        var progress: float = smoothstep(0.0, 1.0, moved)
        player.position.x = lerp(from.x, to.x, progress)
        player.position.z = lerp(from.z, to.z, progress)
        player.rotation.y = lerp_angle(yaw, atan2(-look.x, -look.z), progress)
        player.camera_node.rotation.x = lerp(pitch, atan2(look.y, Vector2(look.x, look.z).length()), progress)

func fade_in(seconds: float):
    var fade: Tween = player.gui.create_tween()
    fade.tween_property(player.gui.fade_rect, "color:a", 0.0, seconds)

## Drops a local position onto the first surface below it (floor, table, bed).
func on_surface(local_position: Vector3) -> Vector3:
    var from := game.to_global(local_position + Vector3.UP * 1.2)
    var to := game.to_global(local_position + Vector3.DOWN * 0.6)
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [player.get_rid(), ghost.get_rid()]
    var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return local_position
    return game.to_local(hit.position)

# The ceiling above a local position on the floor
func ceiling_above(local_position: Vector3):
    var from: Vector3 = game.to_global(local_position + Vector3.UP * 1.0)
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 4.0)
    query.exclude = [player.get_rid(), ghost.get_rid()]
    var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return local_position + Vector3.UP * 2.4
    return game.to_local(hit.position)

func place(node: Node3D, local_position: Vector3, yaw_degrees: float = 0.0, snap: bool = true) -> Node3D:
    objects.add_child(node)
    node.position = on_surface(local_position) if snap else local_position
    node.rotation.y = deg_to_rad(yaw_degrees)
    return node

func spawn_prop(name_text: String, shape: String, size: Vector3, color: Color, prompt: String,
        local_position: Vector3, yaw_degrees: float = 0.0) -> StoryProp:
    var prop := StoryProp.create(name_text, shape, size, color, prompt)
    place(prop, local_position, yaw_degrees)
    return prop

# picture is a file in Images/polaroids. Without one it stays a dark, unreadable photo.
func spawn_polaroid(name_text: String, local_position: Vector3, picture: String = "") -> StoryTrigger:
    var polaroid: StoryTrigger = POLAROID_SCENE.instantiate()
    polaroid.name = "Polaroid_" + name_text.replace(" ", "_")
    polaroid.use_director = true
    polaroid.get_node("InteractiveArea").prompt = "Look at the photo"
    var picture_path: String = "res://Images/polaroids/%s.png" % picture
    if ResourceLoader.exists(picture_path):
        var material: StandardMaterial3D = StandardMaterial3D.new()
        material.albedo_texture = load(picture_path)
        polaroid.get_node("MeshInstance3DFront").material_override = material
    place(polaroid, local_position)
    polaroid.position.y += 0.01
    return polaroid

# Richard picks up a photo and looks at it for a moment before the memory starts
func pick_up_photo(photo: StoryTrigger, seconds: float = 2.5):
    var material: StandardMaterial3D = photo.get_node("MeshInstance3DFront").material_override
    remove(photo)
    if material == null:
        return

    var was_frozen: bool = player.frozen
    player.frozen = true
    player.gui.show_photo(material.albedo_texture)
    await wait(seconds)
    player.gui.show_photo(null)
    player.frozen = was_frozen

# The demon wearing Christina's shape: a flat glowing drawing, like the flashbacks
# It hangs over the sink from the start, and only answers when the story gets there
func hang_mirror():
    mirror = spawn_prop("bathroom mirror", "box", Vector3(0.7, 0.9, 0.05), Color(0.7, 0.8, 0.85), "Look in the mirror",
        Locations.BATHROOM_MIRROR + Vector3(0.0, 1.1, 0.0), 90.0)
    mirror.interactive_area.enabled = false
    use_scene(mirror, "Mirror")

func make_christina(height: float):
    var figure: Sprite3D = Placeholder.make_cutout(CHRISTINA, height, true)
    figure.name = "Christina"
    return figure

# A life-size one that always faces the player. It can't catch them.
func spawn_christina(local_position: Vector3):
    var holder: Node3D = Node3D.new()
    var figure: Sprite3D = make_christina(1.8)
    # Cold as moonlight, against the yellow walls
    figure.modulate = Color(0.2, 0.3, 0.42)
    figure.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    holder.add_child(figure)
    place(holder, local_position)
    return holder

# Inside something that's part of the scenery
func spawn_hide_spot(name_text: String, local_position: Vector3, size: Vector3):
    var spot: HideSpot = HideSpot.create_in(name_text, size)
    place(spot, local_position, 0.0, false)
    return spot

# Furniture that stays in the house
func spawn_furniture(path: String, local_position: Vector3, yaw_degrees: float):
    var furniture: Node3D = load(path).instantiate()
    place(furniture, local_position, yaw_degrees)
    return furniture

func spawn_hide_spot_in(name_text: String, furniture: Node3D):
    var spot: HideSpot = HideSpot.create_in(name_text, Vector3(1.22, 2.01, 0.62), furniture)
    objects.add_child(spot)
    spot.global_transform = furniture.global_transform
    return spot

func spawn_trigger(name_text: String, local_position: Vector3, size: Vector3) -> PlayerTrigger:
    var trigger := PlayerTrigger.create(name_text, size)
    place(trigger, local_position, 0.0, false)
    return trigger

## A placeholder inventory item the player can pick up (camera, necklace).
func spawn_item(lookup_name: String, display_name: String, size: Vector3, color: Color,
        local_position: Vector3) -> InventoryItem:
    var item := InventoryItem.new()
    item.name = "Item_" + lookup_name
    item.lookup_name = lookup_name
    item.display_name = display_name
    item.camera_offset = Vector3(0, 0, 0.4)
    Placeholder.dress(item, display_name, "box", size, color)
    Placeholder.add_interactive_area(item, size, "Pick up")
    place(item, local_position)
    return item

# Swaps a prop's placeholder box for one of the scenes in Objects/StoryProps
func use_scene(prop: Node3D, scene_name: String):
    use_model(prop, load("res://Objects/StoryProps/%s.tscn" % scene_name).instantiate())

# Swaps a placeholder box for a real model, which may already be standing in the house
func use_model(item: Node3D, model: Node3D):
    if not is_instance_valid(model):
        return
    for child in item.get_children():
        if child is MeshInstance3D or child is Label3D:
            child.queue_free()
    if model.get_parent():
        model.reparent(item, false)
    else:
        item.add_child(model)
    model.position = Vector3.ZERO

func give_item(item: InventoryItem):
    if item.get_parent() == null:
        objects.add_child(item)
    player.pickup_item(item)

func give_placeholder_item(lookup_name: String, display_name: String, color: Color):
    if player.has_item(lookup_name):
        return
    var item := spawn_item(lookup_name, display_name, Vector3(0.15, 0.1, 0.1), color, Vector3.ZERO)
    give_item(item)

func remove(node: Node):
    if is_instance_valid(node):
        # Never delete a hiding place with the player still inside
        if node == player.hide_spot:
            player.exit_hiding()
        node.queue_free()

func set_node_enabled(node: Node3D, enabled: bool):
    if not is_instance_valid(node):
        return
    node.visible = enabled
    for child in node.find_children("*", "InteractiveArea", true, false):
        child.enabled = enabled
