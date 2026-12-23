extends SubViewportContainer

@export var sensitivity = 0.01
@export var max_tilt = 80.0

var dragging = false
@onready var object: Node3D

var transitioning: bool = false

@onready var canvas: CanvasLayer = get_parent()
@onready var inventory_display: Node3D = $SubViewport/InventoryDisplay
var inventory: Dictionary = {}

@onready var camera: Camera3D = $SubViewport/Camera3D

@onready var button_prev: Button = $"../ButtonPrev"
@onready var button_next: Button = $"../ButtonNext"
@onready var item_label: Label = $"../ItemLabel"
@onready var next_hint: Label = $"../Hints/Next"
@onready var turn_hint: Label = $"../Hints/Turn"

var item_index = 0

func _ready():
    update_item_label()
    set_nextprev_buttons()

func _process(delta):
    if Input.is_action_just_pressed("open_inventory"):
        if canvas.visible:
            close()
        elif can_open():
            open()

    if not canvas.visible:
        return

    if Input.is_action_just_pressed("strafe_left") or Input.is_action_just_pressed("ui_left"):
        go_to_item_relative(-1)
    if Input.is_action_just_pressed("strafe_right") or Input.is_action_just_pressed("ui_right"):
        go_to_item_relative(1)

    if not is_instance_valid(object):
        return

    camera.position = lerp(camera.position, object.position + object.camera_offset, 1 - exp(-5 * delta))

# Paused already means the pause menu or a flashback
func can_open():
    var player: Player = Main.game.player
    return not get_tree().paused and not player.frozen and player.delay_input_timer.is_stopped()

# The game is paused while it's open, so this scene's process mode is Always
func open():
    canvas.visible = true
    get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    draw_at_window_size()
    Main.game.player.gui.show_text(false)
    Main.game.player.gui.hint_used("inventory")

func close():
    canvas.visible = false
    get_tree().paused = false
    dragging = false
    Main.game.player.gui.show_text(true)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# Otherwise it's drawn at 1152x648 and blown up
func draw_at_window_size():
    var screen: Vector2 = get_viewport_rect().size
    var enlarged: float = get_viewport().get_final_transform().get_scale().x
    size = screen * enlarged
    scale = Vector2.ONE / enlarged

func _gui_input(event):
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        dragging = event.pressed
    
    if event is InputEventMouseMotion and dragging:
        rotate_object(event.relative)

func rotate_object(relative_movement: Vector2):
    if is_instance_valid(object) and not transitioning:
        if absf(relative_movement.x) > absf(relative_movement.y):
            object.rotate_y(-relative_movement.x * sensitivity)
        else:
            object.rotate_x(relative_movement.y * sensitivity)

func go_to_first_item():
    item_index = 0

    if is_instance_valid(object):
        object.rotation = object.rotation_offset

    if Main.game.player.inventory_items.is_empty():
        object = null;
    else:
        object = Main.game.player.inventory_items.values()[0]

    update_item_label()
    set_nextprev_buttons()

func go_to_item_relative(offset: int):
    if Main.game.player.inventory_items.is_empty():
        return

    if is_instance_valid(object):
        object.rotation = object.rotation_offset
    var current_slot = Main.game.player.inventory_items.values().find(object)
    item_index = posmod(current_slot + offset, len(Main.game.player.inventory_items))
    object = Main.game.player.inventory_items.values()[item_index]
    update_item_label()
    set_nextprev_buttons()

func update_item_label():
    if is_instance_valid(object):
        item_label.text = object.display_name
    else:
        item_label.text = "You aren't carrying anything."

func set_nextprev_buttons():
    var item_count: int = len(Main.game.player.inventory_items) if is_instance_valid(object) else 0
    button_prev.visible = item_count > 1
    button_next.visible = item_count > 1
    next_hint.visible = item_count > 1
    turn_hint.visible = item_count > 0

func _on_button_prev_pressed():
    go_to_item_relative(-1)

func _on_button_next_pressed():
    go_to_item_relative(1)
