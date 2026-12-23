# CLAUDE.md

Guidance for AI agents (and humans) working in this repo.

## What this is

A first-person 3D horror game built in **Godot 4.3** (GDScript; Forward+ renderer with volumetric fog on desktop, GL Compatibility on mobile). Working title: *The Haunting on Burgundy Street*; internal project name `3DCornProject`. Richard searches a house for his daughter Madeline, uncovers what happened to his wife Christina through photo-triggered flashbacks, and hides from the demon (Gemory) that hunts him.

- **Story and planned flow:** [docs/STORY.md](docs/STORY.md) has the characters, the step-by-step sequence (steps 0–15), every flashback script, and how each maps to code. It's transcribed from the team's Figma board.
- **The board itself:** `docs/THIS_IS_THE_FIGMA_EXPORT.jpg` is 22k×26k, too big to open directly. Read the numbered sections in `docs/figma/` instead. `17_step_map_on_floor_plan.jpg` shows where each step happens in the house. If STORY.md and the board disagree, the board wins; tell Dave.
- **Recordings:** [docs/AUDIO.md](docs/AUDIO.md) lists what every voice file says and which story facts they fix. Recorded lines are canon; don't write anything that contradicts them.
- **Remaining work:** [docs/ROADMAP.md](docs/ROADMAP.md) has task IDs (F-1, SYS-2, A1-4…), status and dependencies. Reference IDs in commits.
- Names in code follow the scripts: the player is Richard, the daughter is Madeline/Maddy, the wife is Christina, the ghost is the demon (`Ghost` class in `Characters/Monster.gd`).

## Before you start: Git LFS

`.tscn`, `.glb`, `.gltf`, `.blend*`, `.wav`, `.mp3`, `.ogg` and `.aup3` files are stored in **Git LFS** (see `.gitattributes`). Without LFS, scene files are 3-line pointer stubs (`version https://git-lfs.github.com/spec/v1 ...`) and the project will not open.

```bash
sudo apt install git-lfs && git lfs install && git lfs pull
```

If a `.tscn` starts with `version https://git-lfs...`, LFS has not been pulled. Don't edit or "fix" pointer files, and never commit one over a real scene.

## Running / validating

- Open `project.godot` in the Godot 4.3 editor and press F5. The main scene is `res://Views/MainMenu/MainMenu.tscn`.
- **Automated playthrough:** `godot --headless --path . res://tests/StoryPlaythrough.tscn --fixed-fps 60`. A bot plays the whole story (interactions, hiding, flashing the ghost, triggers) and exits non-zero if a beat stalls or the player gets caught. It also prints a location report (floor height, navmesh distance, stuck-in-geometry) for every point in `Story/Locations.gd`. Run it after any story, ghost or level change. It calls interactions directly, so it doesn't test aiming, controls or visuals.
- **Use Godot 4.3.** `godot` on Dave's desktop is 4.8; the 4.3 binary is `~/.cache/godot43/Godot_v4.3-stable_linux.x86_64`.
- **Walking playthrough:** `godot --headless --path . res://tests/WalkingPlaythrough.tscn --fixed-fps 60`. The same bot, but it uses the real controls: it walks, opens doors, aims, presses E and F, and runs from the demon. It lists every place a player would get stuck (`STUCK` lines) and fails if there are any. `START_BEAT=<beat id>` works for both bots. Run both after any story, ghost, door or level change.
- **Careless player:** `START_BEAT=<beat id>@<seed> godot --headless --path . res://tests/WanderingPlaythrough.tscn --fixed-fps 60`. The walking bot, but it wanders off, tries things early, shuts doors, hides for no reason, presses menu keys and gets caught. Every seed is a different player. Run a few after changing a beat.
- Parse check everything: `godot --headless --path . --editor --quit` and look for `SCRIPT ERROR` / `Parse Error`.
- `Main.debug` (a checkbox on `Autoloads/Main.tscn`, off by default and always off in release builds) skips the intro, sets player speed to 8, and enables debug keys: **N** jumps to the next story checkpoint (reloads the game there), **G** toggles the ghost, **V** toggles third person.

## Scene flow

```
MainMenu ──(debug)────────────────────────────► Game.tscn ──► StoryDirector runs the beats
    │──(Enter)─► Intro (voicemail) ─► CarTransition (credits) ─┘        │
    └──(Continue, if a save exists) ─────────────────────────────► Game.tscn, resumes at the saved beat
                                                     caught by the ghost ─► reload Game.tscn at the checkpoint
                                                     last beat ─► MainMenu
```

All scene changes go through `Main.transition_node.transition_to(scene_or_node, time, free_current)`, a fade out → swap → fade in using three timers. When the new scene `is Game`, it gets assigned to `Main.game`. Flashbacks don't change scene: `FlashbackPlayer` is an overlay that pauses the tree.

## Story system (start here for gameplay work)

`Game._ready()` creates a `StoryDirector` (`Story/StoryDirector.gd`), which plays the story as an ordered list of **beats** defined in `Story/Act1.gd`, `Act2.gd`, `Act3.gd`. Each act has:

- `BEATS`: ordered beat ids, e.g. `"first_encounter"`.
- `run(id)`: the beat as a coroutine, written with director primitives. It should read like the step in STORY.md.
- `restore(id)`: rebuilds the world state the beat leaves behind *without playing it* (unlock doors, give items, remove props). Used when resuming from a checkpoint.
- `start_position(id)`: where to put the player when resuming at that beat.

`Story/Locations.gd` holds floor positions. Anything that moves the player there adds `Vector3.UP * 0.8`, or he ends up half inside the floor.

**Checkpoints:** the director saves the id of each beat as it starts (`GameStateTracker.set_checkpoint` → `user://savegame.json`). Getting caught reloads `Game.tscn`; the director runs `restore()` for every earlier beat and replays from the checkpoint. **If a beat changes the world, its `restore()` must reproduce that change**, or resuming later will break.

**Director primitives** (all positions are local to the `Game` node, see `Story/Locations.gd`):

| Need | Call |
|---|---|
| Wait | `await d.wait(seconds)`, `await d.wait_for_trigger(trigger)`, `await d.wait_for_item("camera")`, `await prop.interacted` |
| Text / audio | `d.objective(text)` (a second `true` makes it urgent), `d.objective_hide(text, hide_spot)`, `d.objective_after_flash(text)` (replaces the order once he has flashed her), `await d.say(speaker, text, audio_path)`, `d.play_sound(path)`, `await d.play_clip(path, from, to)`, `d.set_heartbeat(on)` |
| Flashback | `await d.flashback("A")` (data in `Story/Flashbacks.gd`) |
| Props | `d.spawn_prop(...)`, `d.spawn_polaroid(name, pos, picture)`, `await d.pick_up_photo(polaroid)`, `d.spawn_christina(pos)`, `d.spawn_hide_spot(name, pos, size)`, `d.spawn_hide_spot_in(name, furniture)`, `d.spawn_item(lookup, display, ...)`, `d.spawn_trigger(name, pos, size)`, `d.remove(node)`, `d.set_node_enabled(node, on)` |
| Doors | `d.door("CommonInsideDoorKidsRoom").lock("set_of_keys")` / `.unlock()` / `.set_open(bool)` / `.slam()`; names in `StoryDirector.ALL_DOORS` |
| Ghost | `d.ghost.spawn_at(pos)`, `await d.ghost_walk(pos)`, `d.ghost.linger(s, look)`, `await d.ghost_chase_until_gone(high)`, `d.ghost.despawn()` |
| Player | `d.player.teleport(pos, yaw)`, `d.player.frozen = true`, `d.give_item(item)` |
| Light | `d.put_out(["MasterLamp"])` / `d.put_out([...], false)` (names in `Lights.tscn`), `d.light_everything()`, `d.strike_lightning()`, `Lamp.rage = 0.75` (every lamp falters) |
| Scares | `await d.turn_ghost_to_player(0.6)`, `await d.face_the_demon()` (she screams in his face), `await d.step_and_look(to, look_at, seconds)`, `d.fade_in(seconds)` |
| First of several signals | `await SignalRace.first([sig_a, sig_b])` → index |

Real-looking props go in `Objects/StoryProps/*.tscn` (crib, bear, picture frame, mirrors, necklace, attic cord, attic ladder; simple shapes with textures from `Textures/`). Put one on a prop with `d.use_scene(prop, "Crib")`, or replace the scene with a real model and keep the file name.

Placeholders: anything without real art is built by `UtilityScripts/Placeholder.gd` (coloured primitive + floating `PLACEHOLDER: <name>` label). Props are dropped onto whatever surface is below their position (`d.on_surface`), so a location only needs the right floor height.

## Autoloads (global singletons, see `project.godot`)

| Name | File | Role |
|---|---|---|
| `AudioManager` | `Autoloads/AudioManager.tscn` | `AmbiencePlayer` (layered stems; `Mode` OFF/MIN/WITH_BASS/MAX) plus named one-shot players under `GlobalSoundClips/*` and `MiscSFX/*`, looked up by node path. |
| `Main` | `Autoloads/Main.tscn` | `debug` flag, `transition_node`, `in_cutscene`, and `game` (the live `Game` node). **Most cross-object access goes through `Main.game`** (`Main.game.player`, `Main.game.ghost`). |
| `GameStateTracker` | `Autoloads/GameStateTracker.gd` | Save data: `checkpoint` (beat id) and `flags` (photos found, flashbacks seen). Also the intro call-out events (`TriggeredEvent`). |
| `Globals` | `Autoloads/Globals.gd` | Collision layer helpers. Layer 3 = interactive (`COLLISION_MASK_INTERACTIVE`). |

## Directory map

- `Game.gd/.tscn`: gameplay root (`class_name Game`). Places the house, player, ghost, ambience and call-out triggers; creates the `StoryDirector`.
- `Story/`: the director, the three acts, flashback data, locations, `StoryProp`, `PlayerTrigger`, `Follower` (Madeline in the escape), `SignalRace`.
- `Characters/`: `Player` (FPS controller, interaction ray, inventory, hiding, camera flash), `Monster.gd` (`class_name Ghost`: vision, walk/linger/chase/search/stun/flee, catching, door traversal), `gui.gd` (HUD: prompt, objective, subtitles, flash/fade overlays, all built in code).
- `GlobalClasses/`: `InteractiveArea` (anything you press **E** on; has `prompt` and `enabled`), `HideSpot`, `Settings` (mouse sensitivity and volume, saved to `user://settings.cfg`, edited in `Views/GUI/SettingsPanel.gd`, which both the pause menu and the main menu show).
- `UtilityScripts/`: `Placeholder` (stand-in props), `SynthSounds` (placeholder sound effects generated in code: ghost footsteps, demon laugh, camera flash, door slam, glass smash, screech; replace with recordings when they exist), `FloorType` (what the floor is made of at a position, for footsteps), `ThreePieceParallax`.
- `Objects/Doors/`: `DoorAssembly` (open/close/lock, key check, story controls), `DoorNavLink` (makes the ghost open the door), `OpenDoorInteractiveArea`.
- `Objects/StoryProps/`: the props the story spawns. `Objects/Attic/`: the attic. All of them were first built by the scripts in `tools/prop_builders/`; running those again overwrites edits made in the editor.
- `Shaders/Demon.gdshader`, `Textures/Demon/`: the demon's skin, hair and dress, made from the original texture by `tools/demon_texture/build.py`. Only her eyes and outline glow.
- `tools/flashback_art/`: how the flashback pictures are made, with the portraits that keep the six faces the same. Read its README before making or changing one.
- `Objects/House/Lights.tscn`: the moon and every lamp in the house, written by `tools/prop_builders/makelights.py`. `Objects/Lamps/`: the lamps (`Lamp.gd` flickers them, and makes them falter when the demon is near), built by `tools/prop_builders/makelamps.gd`.
- `Objects/House/Trim.tscn`: window and door casings, skirting, balusters, and the boards that hide the joints of the house model, built by `tools/prop_builders/maketrim.gd`.
- `Objects/House/Yard.tscn`: everything outside (ground, street, fence, oaks, neighbours, fog), built by `tools/prop_builders/makeyard.gd`; its meshes are in `Objects/House/Yard/`. What is only there to look at goes under its `Scenery` node, which the walking bot skips. Leaves that sway must not cast shadows (each tree has a still, invisible twin for that).
- `Shaders/House/`: `Walls` (one material for every inside wall; it works out which room it faces, see below), `Worn` (floors and ceilings), `Door` (sunk panels on the flat door models). Their settings are in `Materials/House/*.tres`, their scans in `Textures/House/` (made by `tools/house_textures/`, all CC0).
- `Objects/House/`, `Objects/HouseholdObjects/`: the house and its props. The furniture's worn materials are surface overrides in each `X.tscn`, set by `tools/prop_builders/wear.gd` (shared ones in `Materials/Worn/`); meshes that came broken are replaced by a small `.res` beside the object (`mend.gd`). `Objects/InventoryItems/`: `InventoryItem` base class, keys, hatchet.
- `Triggers/`: `StoryTrigger` (the polaroid; the director spawns one for each photo), the old `Cutscenes/Cutscene.gd`, `TraversalTrigger` (ambience intensity).
- `Views/`: main menu, intro (voicemail with subtitles), credits, inventory GUI, `Flashback/FlashbackPlayer.gd`.
- `tests/`: the headless playthrough.
- Assets: `Shaders/`, `Materials/`, `Textures/`, `Images/`, `Fonts/`, `Audio/`, `3D_Imports/` (raw source models).
- `Item.gd/.tscn` (a spinning sprite still placed in `Game.tscn`), and source art at the root: `wall.*`, `key.glb`, `horror_single_family_home_v2.blend`.

## Core mechanics

**Interaction.** `Player` casts `GrabRay` against layer 3. On an enabled `InteractiveArea` that isn't behind a wall, floor or closed door (`Player.can_reach`), it shows `[E] <prompt>`; **E** picks up an `InventoryItem` or calls `area.interact()`, which forwards to `get_parent().interact()`.

**Inventory.** `Player.inventory_items` is keyed by `InventoryItem.lookup_name`. `use_item(name)` consumes an item (locked doors call it with `required_key_name`); `has_item(name)` checks without consuming. Lookup names in use: `set_of_keys`, `hatchet`, `camera`, `necklace`, `mystery_key`.

**Hiding.** `HideSpot.interact()` toggles hiding. Hidden players can't move, have no collision, and are invisible to the ghost, unless it watched them climb in (within 0.75 s), in which case it walks over and catches them.

**Camera flash.** **F** or right mouse, needs the `camera` item, 3 s cooldown. Stuns the ghost if it's within 7 m and roughly in front of the camera; a stunned ghost flees to `flee_point_local` and despawns. The flash also lights up the room for a moment. `HeldCamera` shows the camera in Richard's hand; its light is red during the cooldown and green when it's ready.

**Ghost.** Vision is a ~140° cone with a line-of-sight raycast; it loses the player after 5 s without sight, searches for 8 s, then emits `search_finished`. Catching needs a clear line to the player, so it can't happen through a wall or a closed door, and emits `caught_player` → `StoryDirector.fail()`, which turns him to her face before it goes dark. `despawn()` moves the node underground and switches its collision shape off; without that the physics body stays behind as an invisible obstacle. Door traversal through `DoorNavLink` is unchanged.

**Flashbacks.** Most scenes were recorded one actor at a time, so `Story/Flashbacks.gd` assembles them line by line from slices of the takes (`[speaker, text, clip, from, to]`). Lines nobody has recorded yet (Christina, the Officer) are subtitle-only. The Hicks scenes are pre-mixed tracks with timed subtitles.

**Light.** The rooms are lit by lamps you can see, plus one moon that comes in through the windows. `Moon.gd` also makes the distant lightning (every 35 to 95 s) and its thunder. Every light that reaches a wall needs `shadow_enabled`, or it shines straight through into the next room. The night itself is the environment in `Game.tscn` (fill light, corner shading, fog, glow). `Settings.detailed_light` is off by default on built-in graphics: no shadows, corner shading, glow or reflections, only lamps close by, and the moon then lights only what is outside (`OUTDOOR_PARTS` in `Moon.gd`; add new outdoor things there), because without shadows it would shine through the walls. Lamps on the other storey go out too (unless `over_the_stairs` is on), and table lamps lose their `light_projector`, which only works with shadows. Check both versions after a change to the light. `Lights.tscn` also has a reflection probe per room, for mirrors and metal; without one they turn black (at most 16 fit, set in `project.godot`). A new lamp belongs in `Lights.tscn` with a visible source. Lamp shadows are only cheap because nothing near them moves and because all of them fit in the shadow map (equal slots, set in `project.godot`; with the engine's defaults the lamps push each other out and redraw every frame, which is six times slower). So: nothing that moves all the time may cast a shadow, and leave `light_size` at 0.

**Walls.** `Walls.gdshader` picks paper, paint, tiles or panelling per room from the position of the wall (`room_at()`), in the house's own coordinates. Change a room's colour in `Materials/House/Walls.tres`. If a wall moves, update the room limits in `room_at()`; if the house moves in `Game.tscn`, update `house_origin`.

## Input actions

WASD move, **E** `use`, **I** `open_inventory`, **F** / right mouse `flash`, **Esc** `pause_or_cancel`, **Space** jump (and skips a flashback line). Debug only: **V** `DEBUG_toggle_perspective`, **G** `DEBUG_toggle_ghost`, **N** `DEBUG_next_checkpoint`.

## Coding style

Match Dave's hand-written code. Good files to copy from: `Objects/Doors/DoorAssembly.gd`, `Autoloads/TransitionNode.gd`, `UtilityScripts/ThreePieceParallax.gd`. The scripts added in October 2026 (`Story/`, `Views/Flashback/`, `tests/`, `UtilityScripts/Placeholder.gd`, `SynthSounds.gd`) were agent-written and drift from this style, so **don't use them as style examples**. Do use their APIs.

```gdscript
extends Node3D

class_name ExampleLamp

@export var flicker_speed: float = 2.0

@onready var light: OmniLight3D = $OmniLight3D

enum State {OFF, ON}
var state: State = State.OFF

const FLICKER_CD: float = 0.5
var flicker_cd: float = 0.0

func _process(delta):
    flicker_cd = max(0.0, flicker_cd - delta)

    if state == State.OFF:
        return

    light.light_energy = lerp(light.light_energy, 1.0, 1 - exp(-flicker_speed * delta))

func toggle():
    if flicker_cd > 0.0:
        return

    flicker_cd = FLICKER_CD
    state = State.ON if state == State.OFF else State.OFF
```

- **Indent with 4 spaces**, not tabs (`.gdshader` files use tabs). `.editorconfig` enforces both.
- **File header:** `extends`, blank line, `class_name` (if the type is referenced elsewhere), blank line, then members.
- **Write types out:** `var speed: float = 2.5`, not `var speed := 2.5`. Type `@onready` and `@export` variables too. Leave a type off only when the value really varies.
- **Functions:** type the parameters (except `delta` and engine or signal callbacks), and don't add `-> Type` return annotations.
- **Names:** `snake_case` for variables and functions, `PascalCase` for classes, enums and script files, `UPPER_CASE` for constants and enum values. Use plain descriptive names with no leading underscore; `_` is only for engine callbacks and `_on_<node>_<signal>` handlers.
- **Floats** keep the decimal: `1.0`, not `1`. Strings use double quotes.
- **Logic:** `not`, `and`, `or`. `!` is fine for flipping a bool (`visible = !visible`). Return early instead of nesting. Use one-line `x if cond else y` for simple choices, and an `enum` with `match` for state.
- **Change over time** goes in `_process(delta)` with a plain variable (`time_elapsed`, `open_progress`, a cooldown), or a `Timer` node in the scene. Don't introduce tweens. `await` belongs in story beats, not ordinary objects.
- **Nodes:** get children with `@onready var x: Type = $Path`. Check with `is_instance_valid()` before using something that may have been freed. Report setup mistakes with `printerr()`.
- **Spacing:** one blank line between functions, and blank lines between logical steps inside them.
- **Comments:** few, short, `#` only, saying why or marking a step. No `##` doc blocks, banner dividers or comments that repeat the code.
- **Keep it simple:** one small script per thing, direct calls through `Main.game`, no extra layers, managers or base classes for something used once.

**Text on screen:** Richard's lines have his name. `d.say("", text)` is only for sounds the player can hear but not see; it shows them in brackets. Don't describe what is on screen.

**When editing:** change only what the task needs. Don't reformat, retype or rename surrounding code, and don't restyle the October scripts unless Dave asks. In those files, write new code in the style above.

Don't copy these leftovers from the older code: empty `_ready()`/`_process()` stubs, "Called when the node enters the scene tree" template comments, debug `print()` calls, commented-out code, or the `camelCase` names in old versions of `GameStateTracker.gd`.

## Gotchas

- Use `class_name` for anything referenced by type. Don't call script methods through a variable typed as a native class (`var gui: CanvasLayer` then `gui.set_prompt()` fails to compile); leave it untyped or use the script's class.
- **Most signal connections live in the `.tscn` files.** Use `.connect()` only for nodes created in code. Handlers named `_on_<node>_<signal>` are wired in the editor; renaming one means editing the scene's `[connection ...]` line.
- `@onready` node paths are coupled to scene trees. Check the `.tscn` before renaming or moving nodes.
- Prefer building new things in code (as the director does) over hand-editing large `.tscn` files. If you must edit a scene by hand, keep `ext_resource` ids and `uid://` values intact.
- Coroutines and freed nodes: awaiting a `SceneTreeTimer` can resume after `Game` is freed (on reload). Use `d.wait()`, which uses a child `Timer` that dies with the director.
- To move something frame by frame inside a beat, wait `ONE_FRAME` (`Act3.gd`) and add `d.get_process_delta_time()`. A longer wait skips frames on fast monitors, and everything runs at half speed. The bots run at 60 fps, so also try `--fixed-fps 144` after a change like that.
- **Never save big meshes into a `.tscn`.** Text scenes with embedded meshes made the game take two minutes to load. The furniture in `Objects/HouseholdObjects/` is a small `X.tscn` that inherits a binary `X.scn` holding the meshes. Open the `.scn` to edit the model itself.
- **Limit new furniture textures to 1024 px**: set `process/size_limit=1024` in the texture's import settings. Up close it looks the same as 4K, and it saves a lot of video memory.
- **Don't delete art sources because nothing uses them yet.** Two `.blend1` files are the only Blender source left: `3D_Imports/Yard/ladymonstermodel.blend1` (the demon and her rig) and `3D_Imports/Windows/lower_window.blend1`. `Images/stable_diffusion/` holds sources for the flashback pictures.
- `.godot/` is the editor cache and is git-ignored. Never commit it.
- `Objects/HouseholdObjects/c1/scenes_from_glbs.gd` is an `EditorScript` that bulk-wraps `.glb` files into `.tscn` scenes.
