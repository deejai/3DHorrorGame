extends RefCounted

class_name Settings

## Player settings, saved to user://settings.cfg. Loaded by Main at startup;
## edited from the pause menu and the main menu.

const PATH := "user://settings.cfg"

static var mouse_sensitivity: float = 1.0
static var master_volume: float = 1.0   # 0..1
static var brightness: float = 1.0      # multiplies the scene's own brightness
static var render_scale: float = 1.0
static var fog: bool = true
static var detailed_light: bool = true # shadows, shading in the corners, glow and reflections
static var fullscreen: bool = false

static func load_and_apply():
    # Built-in graphics are too slow for full quality in fullscreen
    if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
        render_scale = 0.75
        detailed_light = false
        fog = false

    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        mouse_sensitivity = cfg.get_value("controls", "mouse_sensitivity", 1.0)
        master_volume = cfg.get_value("audio", "master_volume", 1.0)
        brightness = cfg.get_value("graphics", "brightness", 1.0)
        render_scale = cfg.get_value("graphics", "render_scale", render_scale)
        fog = cfg.get_value("graphics", "fog", fog)
        detailed_light = cfg.get_value("graphics", "detailed_light", detailed_light)
        fullscreen = cfg.get_value("graphics", "fullscreen", false)
        if fullscreen:
            apply_fullscreen()
    apply()

static func apply():
    var bus := AudioServer.get_bus_index("Master")
    AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
    AudioServer.set_bus_mute(bus, master_volume <= 0.001)

static func apply_fullscreen():
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

static func save():
    var cfg := ConfigFile.new()
    cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
    cfg.set_value("audio", "master_volume", master_volume)
    cfg.set_value("graphics", "brightness", brightness)
    cfg.set_value("graphics", "render_scale", render_scale)
    cfg.set_value("graphics", "fog", fog)
    cfg.set_value("graphics", "detailed_light", detailed_light)
    cfg.set_value("graphics", "fullscreen", fullscreen)
    cfg.save(PATH)
