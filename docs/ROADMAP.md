# Roadmap

Work remaining to take the game from its current state to a shippable build. Story references (steps 0–15, flashbacks A–I) point to [STORY.md](STORY.md).

Size: **S** ≈ under a day, **M** ≈ a few days, **L** ≈ a week or more (part-time estimates, rough). IDs are stable so tasks can be referenced in commits and issues.

## Status (2026-10-24)

**Done:** F-1 to F-6, SYS-1 to SYS-8, and every story step (ACT1, ACT2, ACT3) playable end to end with placeholder art. The headless playthrough (`tests/StoryPlaythrough.tscn`) completes the whole story. Also fixed: Mark's credit; added voicemail subtitles and a Continue button.

**What "done" means here:** the logic, ghost behaviour, doors, items, checkpoints and flashbacks work. Everything that needs art, writing or recording is a labelled placeholder, so the open work is now mostly the WRITE, ART and AUDIO tracks plus a real playtest (SHIP-3). Nobody has played it with a mouse and keyboard yet; tuning (ghost speed, vision, timings, prop positions) needs a human pass in the editor.

**Next:** F-7 to F-9, the WRITE decisions, then replacing placeholders. `Story/Locations.gd` should become Marker3D nodes placed in the editor.

**2026-12-21:** the approved story plan in STORY.md is built: six polaroids, the office opening by itself, the necklace, the monologue and Christina's appearances. It replaces the older A2 and A3 rows below where they differ.

**2026-12-22:** a second bot (`tests/WalkingPlaythrough.tscn`) plays with the real controls and finishes the story from the start and from every checkpoint. It exposed and we fixed: using things through walls and floors, respawning half inside the floor at checkpoints, the attic cord hidden in the ceiling, the demon catching through walls, the demon's invisible body left behind wherever it vanished, flying junk trapping the player in the laundry room, and a rage chase that couldn't be outrun.

**2026-12-22, whole-project review:** about 35 issues found and fixed (see the commits of that day). Nobody has played these changes by hand yet.

**2026-12-22, second round:** a careless-player bot (`tests/WanderingPlaythrough.tscn`) and another review found nine more, now fixed: fences without collision, the mirror scare appearing behind the player, a hiding prompt that vanished up close, the crib disappearing, pausing making the demon give up, found photos not saved.

**2026-12-23, third round of the critics:** Madeline can be seen at the start of the escape (Richard has pushed the attic ladder up), the front door no longer cuts through the demon, flashing her early in the escape counts, and orders disappear once they are carried out. The broken mirror and the yard's shards look like glass. Richard's car from the last picture is parked at the gate (`car()` in `makeyard.gd`).

**2026-12-23, fourth round of the critics:** Richard's car stands at the gate. Puddles look like water, the kitchen ceiling is calm, the stairwell and the window openings have clean edges, and the mirror scare holds her face for a second. Sound: every voice in the flashbacks is about equally loud (`Flashbacks.VOLUME`), doors, hiding places, picked-up things and Madeline's steps can be heard, the heartbeat has overtones for small speakers, and the ambience and music fade instead of switching. The levels were measured and calculated; nobody has listened to the result yet. Still silent: the baby in flashback B.

**2026-12-23, fifth round of the critics (films with sound):** a dead lamp no longer leaves its glow on the furniture (`StoryDirector.dim_reflections`), the camera flash covers the whole view up close, the player can get past the stunned demon in a doorway, she is out of sight before she vanishes at the playground, Christina's photo stays on the desk while he asks about it, and the order goes away once the attic cord is pulled. Flashbacks: a quiet old-film sound instead of dead silence, no captions for what the picture already shows, no jump when the picture changes.

**2026-12-23, sixth round (a careless player, and the low quality setting):** getting caught, wandering off, the menus and the inventory hold up. With "Shadows and glow" off, table lamps light their rooms again (the pattern of the lampshade, `light_projector`, only works with shadows, so they gave almost no light), and the lamps of the other storey go out, because their light came through the floor (`Lamp.gd`; a lamp seen from both storeys needs `over_the_stairs`).

**2026-12-23, builds to share:** the exports leave out 260 MB of source models nothing in the game uses (`exclude_filter` in `export_presets.cfg`). If a scene starts using something from one of those folders in `3D_Imports/`, take it off that list, or it will be missing from the build only.

## Critical path

```
F (fixes) ─► SYS-1 sequencer ─┬─► SYS-2 ghost AI ─┬─► SYS-3 hiding ──┐
                              │                   └─► SYS-4 camera ──┤
                              └─► SYS-5 flashbacks ──────────────────┼─► ACT1 ─► ACT2 ─► ACT3 ─► SHIP
                                  SYS-6 checkpoints ─────────────────┘
WRITE (decisions) ── needed before ACT2/ACT3 content
ART / AUDIO ── run in parallel; each ACT task lists what it consumes
```

Build the systems first. Every story step is a combination of the same handful of primitives, so after SYS-1…6 the act work is mostly scripting and placing things in levels.

## F — Fixes and repo hygiene (do first)

| ID | Task | Size |
|---|---|---|
| F-1 | Fix item pickup: `Player._process` uses `grab_ray.get_parent()` instead of `hovered_area.get_parent()` | S |
| F-2 | `Player.use_item` reads `custom_message`; should be `custom_use_message` | S |
| F-3 | `GameStateTracker`: unify on one dict (`eventDict`) and one key type; `is_triggered` currently never returns true | S |
| F-4 | Gate the Space-toggles-ghost hack behind `Main.debug` | S |
| F-5 | Add `$Credits/CreditMark` to `credits_array` in `CarTransition.gd` (Mark's credit never shows) | S |
| F-6 | `AmbiencePlayer`: make `_ready` call `update_intensity()` instead of duplicating volumes | S |
| F-7 | ✅ Removed the duplicate voice zips (byte-identical to the WAVs in LFS, ~85 MB); the Figma export is in `docs/`, tracked by LFS | S |
| F-8 | ✅ Removed `test.tscn` (physics sandbox). Kept `Item.tscn` (used in `Game.tscn`) and the root `.blend`/`.dae`/`key.glb` (source art; move into `3D_Imports/` when someone has the editor open) | S |
| F-9 | Consider moving `*.tscn` out of LFS so scene changes can be diffed and reviewed | M |

## SYS — Core systems

### SYS-1 Sequencer / story-state system — L
Replace the hand-written `match` in `GameStateTracker.trigger_event` with data-driven steps. Provide the primitives the board lists:
- spawn / despawn the ghost; give it a command (see SYS-2)
- spawn / remove an object; enable / disable an interactable (flashback, speech, pickup)
- lock / unlock / slam a door
- play a scene, then return to the player, optionally moving the player or changing their state
- play audio (voice line, sting, ambience mode)
- wait for: trigger volume, interaction, item picked up, N-of-M flags, timer, ghost lost the player

Story flags must be serializable (feeds SYS-6). Done when steps 0–2 are expressed in the new system with no special-case code in `Game.gd`.

### SYS-2 Ghost AI — L
- Vision: field-of-view cone plus line-of-sight raycast; "lost player" after 5 s without vision
- Action queue: `move_to` (interrupted on sight; avoid recently used destinations), `chase_high` (resets recent moves), `chase_low`, `idle` (picks a `move_to`)
- Spawn points, uptime/downtime, despawn when the player escapes
- Search behaviour around hiding spots (pairs with SYS-3)
- Footstep and floor-creak audio tied to movement; heartbeat intensity by distance
- Keep the existing door traversal (`DoorNavLink`)

### SYS-3 Hiding — M
Hide spots (closets, under the bed, etc.) with enter/exit interaction and a camera change; the ghost can search them. Being caught → fail → restart from the beat's checkpoint (step 2 explicitly requires "restarts with the front door opening").

### SYS-4 Camera item — M
Equip from the inventory, flash with a cooldown, stun the ghost and make it flee. The held view is `Characters/HeldCamera.tscn`. The tutorial moment is step 6.

### SYS-5 Flashback / cutscene system — M
Generalise `Cutscene.gd`: an image sequence or parallax layers (reuse `ThreePieceParallax.gd`), a voice track, a timeline of image changes, and subtitles. Polaroid pickup → flashback. Support "find in any order, play in fixed order" (the Act 2 rule: the Nth polaroid found always plays flashback N). Includes the glowing edge-line / sepia visual treatment and optionally the "demon faking the interaction" glow effect.

### SYS-6 Checkpoints and save/load — M
Implement the `save_game_state` / `load_game_state` stubs: story flags, inventory, door lock states, player transform, ghost state. Checkpoint at each milestone banner and before each fail-able beat.

### SYS-7 Interaction UX — S
Hover prompt ("E — Open", "E — Pick up"), crosshair, feedback text. `feedback_label` already exists.

### SYS-8 Subtitles — S
The game is driven by voice, so captions are needed for flashbacks, phone calls and Richard's lines. Shares its timeline data with SYS-5.

## ACT1 — Steps 0–6

| ID | Step | Work | Needs |
|---|---|---|---|
| A1-0 | 0 Voicemail | Exists (`Intro` + `phonecall.1.mp3` over the parallax art). Swap in final art | ART-1 |
| A1-1 | 1 Arrival | Exists (car transition → house). Make sure the front door starts open | — |
| A1-2 | 2 Explore | Set initial lock states (office, kid's room, side door locked) | SYS-1 |
| A1-3 | 2 Wife picture | Master bedroom picture → flashback A; place the crowbar by the bed | SYS-5, ART-3, crowbar model |
| A1-4 | 2 First encounter | Front door opens, keys set down, ghost walks upstairs; heartbeat; hide or restart; ghost lingers, laughs, leaves; washer and dryer stop | SYS-2, SYS-3, SYS-6, SFX |
| A1-5 | 3/4 Keys & laundry | Keys on the living-room table; crowbar opens the laundry room; pick up the camera → flashback B | SYS-4, SYS-5 |
| A1-6 | 5 Monologue walk | Richard's monologue timed to the walk to the front door; door slams | WRITE-4, VO-1, SFX |
| A1-7 | 6 Kid's room | Crib + bear → flashback C; ghost corners the player; flash it with the camera; ghost flees; hide | SYS-2/3/4/5 |

## ACT2 — Steps 7–12

| ID | Step | Work | Needs |
|---|---|---|---|
| A2-1 | Free explore | Ghost despawns; unlock all doors except the side door and the office | SYS-1 |
| A2-2 | 7/8 Polaroids | Place polaroids (master bedroom, dining room, fridge); fixed flashback order; after the 2nd, all doors close and the office opens | SYS-5, WRITE-3, ART-3 |
| A2-3 | 9 Mirror | Upstairs bathroom mirror jumpscare; the mirror breaks and drops the office key | breakable mirror, SFX |
| A2-4 | 10 Office | Office polaroid (phone call with the wife). Rule: the 3rd polaroid is upstairs and ends with the player pushed out of a window → hide in the playground | window-push sequence, playground area |
| A2-5 | 11 Backyard | Backyard polaroid (Madeline being watched) | backyard/playground dressing |
| A2-6 | 12 Laundry | Laundry polaroid (Billy's death) → "found all the pictures" | — |

## ACT3 — Steps 13–15

| ID | Step | Work | Needs |
|---|---|---|---|
| A3-1 | Rage | Objects fly around (physics impulses on props), shrill screech | SFX |
| A3-2 | 13 Barricade | Run to the bathroom and barricade; ghost bangs on the door, goes quiet; prompt to leave | SYS-2, SFX |
| A3-3 | 14 Attic | Dangling cord → attic; murdered Hicks; Madeline tied to a chair with a bag over her head; approach → final cutscene | attic level, character models/poses |
| A3-4 | 15 Chase | Father and daughter run out of the house; ghost in `chase_high`; win condition | SYS-2, companion follow (new) |
| A3-5 | Ending | Parallax + voiceover end cutscenes, credits | SYS-5, ART-1, VO |

## WRITE — Open decisions (block content, not systems)

| ID | Decision |
|---|---|
| WRITE-1 | Richard's surname (Mulligan vs Campbell) |
| WRITE-2 | Act 2 → Act 3 transition and the Act 3 beats (board: "finish writing the flashbacks and game sequence") |
| WRITE-3 | ✅ Six polaroids: D, E, F, then G (office), H (backyard), I (laundry) |
| WRITE-4 | ✅ Written, needs recording (VO-1) |
| WRITE-5 | Crowbar (board) vs hatchet (code) |
| WRITE-6 | ✅ Neither: it opens by itself after the mirror breaks |
| WRITE-7 | Opening: voicemail only, or keep the in-house callout triggers too |
| WRITE-8 | What the demon says, if anything (Sam Grein is credited as Gemory) |

## ART

| ID | Asset |
|---|---|
| ART-1 | Final intro and ending parallax art (current intro uses placeholder sepia layers) |
| ART-2 | ✅ The seven photos in the house show real pictures (`Images/polaroids/`), and Richard holds each one up before its memory starts |
| ART-3 | ✅ All ten flashbacks have pictures in the painted sepia look, with the same faces throughout (2026-12-22). Made with `tools/flashback_art`; read its README before changing one |
| ART-4 | ● Built from simple shapes in `Objects/StoryProps/`, with real wood, paint and fur textures: teddy bear, crib, picture frame, mirror and broken mirror, offering box, necklace, attic cord. The framed photo is a portrait of Christina made like the flashbacks. The camera pickup is a real model. Richard holds the camera (`Characters/HeldCamera.tscn`). The attic ladder comes down with candlelight behind it (`AtticLadder.tscn`), and Richard pushes a real cabinet against the bathroom door. Still needed: better models for the simple shapes, hands. Christina and Madeline are flat painted figures made from the flashback portraits (`tools/flashback_art/cutout.py`); real character models would be better |
| ART-5 | ✅ The attic is built (`Objects/Attic/Attic.tscn`, 2026-12-22) to match the flashback paintings: rafters, round window, chalk circle and candles, trunks, the Hicks under sheets. The backyard already has its playground model |
| ART-6 | ● She hovers when she stands still (the model's own unused animation), runs faster when she's faster, and screams and thrashes when the flash hits her (`Monster.gd`, `update_animation`). Still needed: refinement of the model (`ladymonstermodel`), and a real recoil animation if somebody can animate one |
| ART-7 | ● The house has its own look now. Every room has scanned materials (damask, rabbit wallpaper in the kids' room, grimy tiles, coffered panelling, peeling paint, checkered kitchen floor, panelled doors), and light with a visible source: candles, shaded lamps, bare bulbs, a failing tube in the kitchen, TV static in the kids' room, a porch light and one moon through the windows. Outside is a foggy New Orleans street with oaks, neighbours and a street lamp, and a distant storm. The furniture is old and used. Everything casts shadows, lamps falter when the demon is near, and the camera flash lights up the room. The light takes part in the story: lamps die when she turns to the wardrobe, the house goes dark room by room in the rage, and lightning shows her. Lamp shadows are a setting, off by default on weak graphics. Still open: your judgement of how dark it should be (`ambient_light_energy` in `Game.tscn`). |

## AUDIO

Recorded and in the repo: flashbacks A (dance), B (layoff), C (birthday), D (home late), E (police), F (drunk), the accident, G/H/I (Hicks scenes plus Merideth pickups), the voicemail, Richard's call-outs, scared lines and grunts. A full transcript-vs-script check is still pending.

| ID | Work |
|---|---|
| VO-1 | Richard: the step 5 monologue and the short new lines (subtitle-only `say("Richard", ...)` calls in `Story/`). Madeline: the voicemail line with "Burgundy" |
| VO-2 | Demon voice (Gemory), if WRITE-8 says it speaks |
| SFX-1 | ● Synthesized placeholders in `UtilityScripts/SynthSounds.gd` for the slam; still needed as recordings: washer and dryer. Front door and keys come from the cue track; the heartbeat and the washer/dryer hum are synthesized |
| SFX-2 | ● Synthesized placeholders for camera flash, mirror smash, screech and demon laugh; objects flying, door banging (the door shakes with it, `DoorAssembly.bang`) and the dragged cabinet; still needed as recordings: all of those, and the attic ladder (a door creak from the cue track) |
| SFX-3 | ● Ghost and player footsteps and the upstairs floor creaks are synthesized, with a different step for wood, tile, carpet and dirt (`UtilityScripts/FloorType.gd` says which is where). Still needed: recordings, and Dave's ear |
| MUS-1 | ● First placement, chosen by name and loudness only, needs Dave's ear: `ambient-horror-vibe` in the attic, `halloweenish-theme` in the escape, `life-is-strange-ish-theme` over the ending |

## SHIP

| ID | Task | Size |
|---|---|---|
| SHIP-1 | ✅ Pause menu has mouse sensitivity, volume, brightness, render quality, fog and fullscreen (saved), and the main menu has the same settings (`Views/GUI/SettingsPanel.gd`). With a saved game, Continue comes first and New Game asks before erasing it. The menus work with the keyboard too. The pause menu can restart from the checkpoint or go to the main menu, and each control is explained once, when it is first needed | M |
| SHIP-2 | ✅ Load time cut from about 2 minutes to a few seconds by moving furniture meshes into binary `.scn` files. Frame rate measured 2026-12-22 on an RX 580 at 1080p: 260 to 430 fps with fog. Furniture textures are limited to 1024 px on import (`process/size_limit`; the originals are untouched), which cut video memory from 1.5 GB to 0.9 GB. On a 2017 laptop with Intel HD 620 and fog on: 43 to 79 fps in the default window, 24 to 37 in 1080p fullscreen, so built-in graphics start at 75% render quality (`Settings.load_and_apply`), which gives 32 to 52 there | M |
| SHIP-3 | Full playtest, then fix | L |
| SHIP-4 | ● Windows and Linux builds export with Godot 4.3 (`godot --headless --path . --export-release "Linux"`), and the bots finish the story in the Linux release build (2026-12-22). Still to do: an icon for the Windows .exe (needs rcedit) | S |
| SHIP-5 | Credits completion (title currently "Made Up Studio Name") | S |

## Suggested order

1. **F-1…F-6** (an afternoon).
2. **SYS-1** sequencer, then port the existing steps 0–2 onto it.
3. **SYS-2** ghost AI and **SYS-3** hiding together; prove them on A1-4 (first encounter), which is the core loop of the game.
4. **SYS-5** flashbacks + **SYS-8** subtitles; prove them on A1-3 with the recorded dance take.
5. **SYS-4** camera, then finish **ACT1** end-to-end. Playtest here, because Act 1 shows whether the game is fun.
6. Meanwhile, resolve the **WRITE** items and start **ART-3** / **SFX**.
7. **SYS-6** checkpoints, then **ACT2**, **ACT3**, **SHIP**.
