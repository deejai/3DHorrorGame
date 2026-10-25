# CLAUDE.md

Guidance for AI agents (and humans) working in this repo.

## What this is

A first-person 3D horror game built in **Godot 4.3** (GDScript, GL Compatibility renderer). Working title: *The Haunting on Burgundy Street*; internal project name `3DCornProject`. Richard searches a house for his daughter Madeline, uncovers what happened to his wife Christina through photo-triggered flashbacks, and hides from the demon (Gemory) that hunts him.

- **Story and planned flow:** [docs/STORY.md](docs/STORY.md) has the characters, the step-by-step sequence (steps 0–15), every flashback script, and how each maps to code. It's transcribed from `docs/THIS_IS_THE_FIGMA_EXPORT.jpg` (a 22k×26k image you can't usefully open directly).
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
- Parse check everything: `godot --headless --path . --editor --quit` and look for `SCRIPT ERROR` / `Parse Error`.
- `Main.debug` (exported on `Autoloads/Main.tscn`, defaults to `true`) skips the intro, sets player speed to 8, and enables debug keys: **N** jumps to the next story checkpoint (reloads the game there), **G** toggles the ghost, **V** toggles third person.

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

**Checkpoints:** the director saves the id of each beat as it starts (`GameStateTracker.set_checkpoint` → `user://savegame.json`). Getting caught reloads `Game.tscn`; the director runs `restore()` for every earlier beat and replays from the checkpoint. **If a beat changes the world, its `restore()` must reproduce that change**, or resuming later will break.

**Director primitives** (all positions are local to the `Game` node, see `Story/Locations.gd`):

| Need | Call |
|---|---|
| Wait | `await d.wait(seconds)`, `await d.wait_for_trigger(trigger)`, `await d.wait_for_item("camera")`, `await prop.interacted` |
| Text / audio | `d.objective(text)`, `await d.say(speaker, text, audio_path)`, `d.play_sound(path)`, `d.set_heartbeat(on)` |
| Flashback | `await d.flashback("A")` (data in `Story/Flashbacks.gd`) |
| Props | `d.spawn_prop(...)`, `d.spawn_polaroid(name, pos)`, `d.spawn_hide_spot(name, pos)`, `d.spawn_item(lookup, display, ...)`, `d.spawn_trigger(name, pos, size)`, `d.remove(node)`, `d.set_node_enabled(node, on)` |
| Doors | `d.door("CommonInsideDoorOffice").lock("office_key")` / `.unlock()` / `.set_open(bool)` / `.slam()`; names in `StoryDirector.ALL_DOORS` |
| Ghost | `d.ghost.spawn_at(pos)`, `await d.ghost_walk(pos)`, `d.ghost.linger(s, look)`, `await d.ghost_chase_until_gone(high)`, `d.ghost.despawn()` |
| Player | `d.player.teleport(pos, yaw)`, `d.player.frozen = true`, `d.give_item(item)` |
| First of several signals | `await SignalRace.first([sig_a, sig_b])` → index |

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
- `GlobalClasses/`: `InteractiveArea` (anything you press **E** on; has `prompt` and `enabled`), `HideSpot`, `Settings` (mouse sensitivity and volume, saved to `user://settings.cfg`, edited in the pause menu).
- `UtilityScripts/`: `Placeholder` (stand-in props), `SynthSounds` (placeholder sound effects generated in code: ghost footsteps, demon laugh, camera flash, door slam, glass smash, screech; replace with recordings when they exist), `ThreePieceParallax`.
- `Objects/Doors/`: `DoorAssembly` (open/close/lock, key check, story controls), `DoorNavLink` (makes the ghost open the door), `OpenDoorInteractiveArea`.
- `Objects/House/`, `Objects/HouseholdObjects/`: the house and its props. `Objects/InventoryItems/`: `InventoryItem` base class, keys, hatchet.
- `Triggers/`: `StoryTrigger` (the Hicks polaroid; the director takes it over in Act 2), the old `Cutscenes/Cutscene.gd`, `TraversalTrigger` (ambience intensity).
- `Views/`: main menu, intro (voicemail with subtitles), credits, inventory GUI, `Flashback/FlashbackPlayer.gd`.
- `tests/`: the headless playthrough.
- Assets: `Shaders/`, `Materials/`, `Textures/`, `Images/`, `Fonts/`, `Audio/`, `3D_Imports/` (raw source models).
- `Item.gd/.tscn` (a spinning sprite still placed in `Game.tscn`), and source art at the root: `wall.*`, `key.glb`, `horror_single_family_home_v2.blend`.

## Core mechanics

**Interaction.** `Player` casts `GrabRay` against layer 3. On an enabled `InteractiveArea`, it shows `[E] <prompt>`; **E** picks up an `InventoryItem` or calls `area.interact()`, which forwards to `get_parent().interact()`.

**Inventory.** `Player.inventory_items` is keyed by `InventoryItem.lookup_name`. `use_item(name)` consumes an item (locked doors call it with `required_key_name`); `has_item(name)` checks without consuming. Lookup names in use: `set_of_keys`, `hatchet`, `camera`, `office_key`, `mystery_key`.

**Hiding.** `HideSpot.interact()` toggles hiding. Hidden players can't move, have no collision, and are invisible to the ghost, unless it watched them climb in (within 0.75 s), in which case it walks over and catches them.

**Camera flash.** **F** or right mouse, needs the `camera` item, 3 s cooldown. Stuns the ghost if it's within 7 m and roughly in front of the camera; a stunned ghost flees to `flee_point_local` and despawns.

**Ghost.** Vision is a ~140° cone with a line-of-sight raycast; it loses the player after 5 s without sight, searches for 8 s, then emits `search_finished`. Catching emits `caught_player` → `StoryDirector.fail()`. Door traversal through `DoorNavLink` is unchanged.

**Flashbacks.** Most scenes were recorded one actor at a time, so `Story/Flashbacks.gd` assembles them line by line from slices of the takes (`[speaker, text, clip, from, to]`). Lines nobody has recorded yet (Christina, the Officer) are subtitle-only. The Hicks scenes are pre-mixed tracks with timed subtitles.

## Input actions

WASD move, **E** `use`, **I** `open_inventory`, **F** / right mouse `flash`, **Esc** `pause_or_cancel`, **Space** jump (and skips a flashback line). Debug only: **V** `DEBUG_toggle_perspective`, **G** `DEBUG_toggle_ghost`, **N** `DEBUG_next_checkpoint`.

## Conventions and gotchas

- **Indent `.gd` files with 4 spaces**, not tabs. `.gdshader` files use tabs. `.editorconfig` enforces both.
- Use `class_name` for anything referenced by type. Don't call script methods through a variable typed as a native class (`var gui: CanvasLayer` then `gui.set_prompt()` fails to compile); leave it untyped or use the script's class.
- **Signal connections live in the `.tscn` files.** Handlers named `_on_<node>_<signal>` are wired in the editor; renaming one means editing the scene's `[connection ...]` line.
- `@onready` node paths are coupled to scene trees. Check the `.tscn` before renaming or moving nodes.
- Prefer building new things in code (as the director does) over hand-editing large `.tscn` files. If you must edit a scene by hand, keep `ext_resource` ids and `uid://` values intact.
- Coroutines and freed nodes: awaiting a `SceneTreeTimer` can resume after `Game` is freed (on reload). Use `d.wait()`, which uses a child `Timer` that dies with the director.
- `.godot/` is the editor cache and is git-ignored. Never commit it.
- `Objects/HouseholdObjects/c1/scenes_from_glbs.gd` is an `EditorScript` that bulk-wraps `.glb` files into `.tscn` scenes.
