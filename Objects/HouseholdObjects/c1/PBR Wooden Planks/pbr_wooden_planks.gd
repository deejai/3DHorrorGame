extends Node3D

@export var blocked_door: DoorAssembly = null

func _ready():
    for area in find_children("*", "InteractiveArea", true, false):
        area.prompt = "Pry off the boards"

func _process(delta):
    pass

func interact():
    if Main.game.player.use_item("hatchet"):
        Main.game.player.gui.generate_feedback("The boards come off")
        if blocked_door:
            blocked_door.locked = false

        # Placeholder for the boards breaking
        var crack: AudioStreamPlayer = AudioStreamPlayer.new()
        crack.stream = SynthSounds.slam()
        crack.pitch_scale = 1.8
        Main.game.add_child(crack)
        crack.play()
        crack.finished.connect(crack.queue_free)
        queue_free()
    else:
        Main.game.player.gui.generate_feedback("Boarded up. I need something to pry these off.")
