extends CharacterBody3D

class_name Player

signal item_picked_up(lookup_name: String)
signal flashed

@onready var camera_node: Node3D = $CameraNode/Camera3D
@onready var grab_ray: RayCast3D = $CameraNode/Camera3D/GrabRay
var camera_dist_first: float = 0.0
var camera_dist_third: float = 1.0
var camera_dist: float = camera_dist_first

@onready var pause_menu: PauseMenu = $PauseMenu
@onready var gui = $GUI
@onready var inventory_canvas_node: CanvasLayer = $GUI/Inventory
@onready var inventory_control_node: SubViewportContainer = $GUI/Inventory/SubViewportContainer
@onready var inventory_display_node: Node3D = $GUI/Inventory/SubViewportContainer/SubViewport/InventoryDisplay

const DEFAULT_SPEED: float = 2.5
var speed = 2.5
const JUMP_VELOCITY = 4.5

# Camera flash (needs the "camera" inventory item)
const FLASH_COOLDOWN: float = 3.0
const FLASH_RANGE: float = 7.0
var flash_cd: float = 0.0

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var direction: Vector3 = Vector3.ZERO

var prev_position: Vector3

@onready var delay_input_timer: Timer = $DelayInputTimer

var hovered_object: Node3D = null
var hovered_area: InteractiveArea = null

var inventory_items: Dictionary = {}

const STEP_LENGTH: float = 1.1
const CREAK_CHANCE: float = 0.08
var step_distance: float = 0.0
var steps_taken: int = 0
var steps: AudioStreamPlayer
var creak: AudioStreamPlayer

# Story control: frozen players can look around but not move or interact
var frozen: bool = false

# Hiding: while hidden the player can't move and the ghost can't see them
var hide_spot: HideSpot = null
var pre_hide_transform: Transform3D
var pre_hide_layer: int
var pre_hide_mask: int

func _ready():
#	get_viewport().warp_mouse(Vector2(ProjectSettings.get("display/window/size/viewport_width")/2, ProjectSettings.get("display/window/size/viewport_height")))
    prev_position = position
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

    # Placeholder footsteps (see UtilityScripts/SynthSounds.gd)
    steps = AudioStreamPlayer.new()
    steps.volume_db = -14.0
    add_child(steps)
    creak = AudioStreamPlayer.new()
    creak.stream = SynthSounds.floor_creak()
    creak.volume_db = -12.0
    add_child(creak)

    gui.show_hint("walk", "[WASD] Walk        [Mouse] Look around")

func _process(delta):
    flash_cd = max(0.0, flash_cd - delta)

    if !delay_input_timer.is_stopped():
        return

    if Input.is_action_just_pressed("DEBUG_toggle_perspective"):
        camera_dist = camera_dist_third if camera_dist == camera_dist_first else camera_dist_first

    var collider = grab_ray.get_collider()
    if collider is InteractiveArea and collider.enabled and can_reach(collider):
        hovered_area = collider
        hovered_object = hovered_area.get_parent()
    else:
        hovered_object = null
        hovered_area = null

    gui.set_prompt(get_prompt_text())

    if not inventory_canvas_node.visible and not frozen:
        if Input.is_action_just_pressed("use"):
            if is_hidden():
                hide_spot.interact()
            elif hovered_object:
                if hovered_object is InventoryItem:
                    pickup_item(hovered_object)
                else:
                    hovered_area.interact()

        if Input.is_action_just_pressed("flash"):
            try_flash()

        if Main.debug and Input.is_action_just_pressed("DEBUG_toggle_ghost"):
            if Main.game.ghost.active:
                Main.game.ghost.despawn()
            else:
                Main.game.ghost.spawn()

func _physics_process(delta):
    if is_hidden():
        return

    # Add the gravity.
    if not is_on_floor():
        velocity.y -= gravity * delta

    if not inventory_canvas_node.visible and not frozen:
        # Handle Jump.
        if Input.is_action_just_pressed("ui_accept") and is_on_floor():
            velocity.y = JUMP_VELOCITY

        var input_dir = Input.get_vector("strafe_left", "strafe_right", "move_forward", "move_backward")
        direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    else:
        direction = Vector3.ZERO

    if direction:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0, speed)
        velocity.z = move_toward(velocity.z, 0, speed)

    move_and_slide()
    update_footsteps(delta)

func update_footsteps(delta):
    var real_velocity: Vector3 = get_real_velocity()
    step_distance += Vector2(real_velocity.x, real_velocity.z).length() * delta
    if not is_on_floor() or step_distance < STEP_LENGTH:
        return

    step_distance = 0.0
    steps_taken += 1
    if steps_taken == 3:
        gui.hint_used("walk")
    steps.stream = SynthSounds.footstep(FloorType.at(position))
    steps.pitch_scale = randf_range(1.2, 1.5)
    steps.play()

    # Only the upstairs creaks
    if position.y > 2.0 and randf() < CREAK_CHANCE:
        creak.pitch_scale = randf_range(0.8, 1.2)
        creak.play()

func _input(event):
    if !delay_input_timer.is_stopped():
        return

    if not inventory_canvas_node.visible:
        if event is InputEventMouseMotion:
            # up and down camera rotation
            camera_node.rotation.x = clampf(camera_node.rotation.x - (event.screen_relative.y * Settings.mouse_sensitivity * PI/1000), -PI/2, PI/2)

            # left right body rotation
            rotation.y = rotation.y - (event.screen_relative.x * Settings.mouse_sensitivity * PI/1000)

# False when a wall, floor or closed door is between the camera and the thing
func can_reach(area: InteractiveArea):
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        camera_node.global_position, grab_ray.get_collision_point(), collision_mask)
    query.exclude = [get_rid()]
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return true

    # The thing's own collider doesn't block it
    var thing: Node = area.owner if area.owner else area.get_parent()
    return thing == hit.collider or thing.is_ancestor_of(hit.collider)

func get_prompt_text() -> String:
    if frozen or inventory_canvas_node.visible:
        return ""
    if is_hidden():
        return "[E] Come out"
    if hovered_object is InventoryItem:
        return "[E] Take " + name_in_a_sentence(hovered_object)
    if hovered_area:
        return "[E] " + hovered_area.prompt
    return ""

# "the hatchet", but not "the Christina's necklace"
func name_in_a_sentence(item: InventoryItem):
    if "'s " in item.display_name:
        return item.display_name
    return "the " + item.display_name.to_lower()

func has_item(name: String) -> bool:
    return inventory_items.has(name)

func use_item(name: String):
    var item_to_use = inventory_items.get(name)
    if item_to_use:
        if item_to_use.custom_use_message != "":
            gui.generate_feedback(item_to_use.custom_use_message)
        inventory_items.erase(name)
        item_to_use.queue_free()
        position_items_in_inventory()
        inventory_control_node.go_to_first_item()
        return true
    else:
        return false

func pickup_item(item: InventoryItem):
    inventory_items[item.lookup_name] = item
    item.reparent(inventory_display_node, false)
    # The floating placeholder name would fill the inventory screen
    for label in item.find_children("*", "Label3D", true, false):
        label.visible = false
    position_items_in_inventory()
    inventory_control_node.go_to_first_item()
    gui.generate_feedback("Picked up " + name_in_a_sentence(item))
    # Getting items back at a checkpoint isn't the first time he sees them
    if Main.game.director.current_beat != "":
        Main.game.director.play_stream(SynthSounds.clatter(), -12.0)
        if item.lookup_name == "camera":
            gui.show_hint("flash", "[F] or [Right mouse] Camera flash")
        gui.show_hint("inventory", "[I] Look at what you're carrying")
    item_picked_up.emit(item.lookup_name)

func position_items_in_inventory():
    var keys = inventory_items.keys()
    for i in range(len(keys)):
        var item: InventoryItem = inventory_items[keys[i]]
        # Far enough apart to see only one at a time
        item.position = Vector3(1.5 * i, 0.0, 0.0)
        item.rotation = item.rotation_offset

func try_flash():
    if not has_item("camera") or flash_cd > 0.0:
        return
    flash_cd = FLASH_COOLDOWN
    gui.flash_screen()
    gui.hint_used("flash")
    var click := AudioStreamPlayer.new()
    click.stream = SynthSounds.camera_flash()
    add_child(click)
    click.play()
    click.finished.connect(click.queue_free)
    flashed.emit()

    var ghost = Main.game.ghost
    # Not through walls or floors. A hiding place is a solid box around the camera, so it doesn't count.
    var blocked: bool = not is_hidden() and ghost.is_wall_between(camera_node.global_position, Ghost.HEAD_HEIGHT)
    if ghost.active and not blocked and ghost.global_position.distance_to(global_position) < FLASH_RANGE:
        var to_ghost: Vector3 = ghost.global_position - camera_node.global_position
        var facing: Vector3 = -camera_node.global_transform.basis.z
        # Only the direction along the floor counts: the demon's origin is at its feet
        to_ghost.y = 0.0
        facing.y = 0.0
        if facing.normalized().dot(to_ghost.normalized()) > 0.6:
            ghost.stun()

func is_hidden() -> bool:
    return hide_spot != null

func enter_hiding(spot: HideSpot):
    hide_spot = spot
    pre_hide_transform = global_transform
    pre_hide_layer = collision_layer
    pre_hide_mask = collision_mask
    collision_layer = 0
    collision_mask = 0
    velocity = Vector3.ZERO
    global_position = spot.get_view_position()
    # He climbed in facing it, so turn him round to look out at the room
    var way_out: Vector3 = spot.get_way_out(pre_hide_transform.origin)
    rotation.y = atan2(-way_out.x, -way_out.z)
    camera_node.rotation.x = 0.0
    gui.set_hiding(true)

func exit_hiding():
    if hide_spot == null:
        return
    # Back to where he stood, still facing the way he was looking
    global_position = pre_hide_transform.origin
    collision_layer = pre_hide_layer
    collision_mask = pre_hide_mask
    hide_spot = null
    gui.set_hiding(false)

func teleport(local_position: Vector3, yaw_degrees: float):
    exit_hiding()
    velocity = Vector3.ZERO
    position = local_position
    rotation.y = deg_to_rad(yaw_degrees)
    camera_node.rotation.x = 0.0
