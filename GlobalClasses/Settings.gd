extends RefCounted

class_name Settings

## Player settings, saved to user://settings.cfg. Loaded by Main at startup;
## edited from the pause menu.

const PATH := "user://settings.cfg"

static var mouse_sensitivity: float = 1.0
static var master_volume: float = 1.0   # 0..1

static func load_and_apply():
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        mouse_sensitivity = cfg.get_value("controls", "mouse_sensitivity", 1.0)
        master_volume = cfg.get_value("audio", "master_volume", 1.0)
    apply()

static func apply():
    var bus := AudioServer.get_bus_index("Master")
    AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
    AudioServer.set_bus_mute(bus, master_volume <= 0.001)

static func save():
    var cfg := ConfigFile.new()
    cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
    cfg.set_value("audio", "master_volume", master_volume)
    cfg.save(PATH)
