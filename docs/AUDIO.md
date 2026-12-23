# What the recordings say

Every voice file, Audacity project and long cue was transcribed or measured on 2026-12-21 (Whisper, run locally, plus waveform timing). Recorded lines are canon: write around them. Sound effects were identified from their waveforms, not by ear, so check those.

## Fixed by recordings

| Fact | Where |
|---|---|
| Madeline met "the girl" from the "weird house" after school; the family invited her to dinner; she'd be back by 9 | `phonecall.1.mp3` |
| **Tomorrow is Christina's birthday**, and Madeline wants to do something in her memory | `phonecall.1.mp3` |
| Ned was a lock for the VP job; Richard was laid off when Madeline was a baby; "Rob said his company is hiring" | `Dance 2`, `No promoted 1` |
| The Hicks want the demon for themselves, to be millionaires. It takes goat's blood, a firstborn's blessing and "the sacrifice of a loving mother". Billy already has "a woman in mind" | `Scene - Hicks Devise plan` |
| **Peggy causes the crash** by jumping into the road and flailing. In the raw take Billy's actor says he'd thought they were driving into her, then gets it and records "go on, get her" | `Scene - Hicks Car Crash`, `Daniel- night of assassination` |
| The crash is in that scene: skid about 23.5 s, impact about 25.8 s, then Billy's "Yeehaw!" No tire pop or second car | `Scene - Hicks Car Crash` |
| Peggy gives the blessing unwillingly. It works, things smash, Billy says "not like this", shots, a roar | `Scene - Hicks Summon the Demon` |

**Exception: the street.** `phonecall.1.mp3` says "on Mills Ave", but both homes are on **Burgundy St** (Dave, 2026-12-21), so the line will be fixed to say that. Until there is a new recording, `Audio/Voice/phonecall_no_street.mp3` is a stopgap copy with "on Mills Ave" removed and the timing unchanged. The intro uses it, with a matching subtitle in `Views/Intro/Intro.gd`.

`accident 1.wav` is Richard's half of the **police** scene (E). There is no separate accident recording.

## Not fixed: these lines were never recorded

- **Christina:** every line, including the one that says "Richard Mulligan".
- **The Officer:** both lines, including the one that says "Mr Campbell". So no recording commits to a surname.
- **The demon**, the step 5 monologue, the attic and the ending.

## The first-encounter cue track

`Audio/Placeholders/firstencountercues.mp3` (55 s) is a timed scene, not a heartbeat. It was `TestGhostFirstEncounter` in the original game. Until 2026-12-21 it was looped as the chase heartbeat. The first-encounter beat now plays its start and end; the ghost's own footsteps cover the middle.

| Time | Probably |
|---|---|
| 0.1-1.3 | Front door creaks open |
| 2.6-4.4 | Three steps in |
| 5.2-5.6 | Keys set down (sharp, metallic) |
| 8.0-18.9 | Fourteen steady steps, about 0.8 s apart |
| 20.4-21.2 | Second door creaks |
| 22.2-39.3 | Slower steps with pauses: searching |
| 42.0-49.6 | Quieter steps: leaving |
| 50.2-51.1 | Door |
| 54.5 | Loud slam |

## Easy to miss

Lines that were recorded but unused before 2026-12-21. The game now uses the first, third and fourth, and "Where the hell is this girl?".

| Line | File |
|---|---|
| "Maddy, it's me, your dad." | `__raw/calling_out_to_maddy.mp3`, 31.1-32.4 s |
| "Maddy, I'm here. Can you hear me?" | `calling_out/maddy_im_here_can_you_hear_me.mp3` |
| "Get the fuck away from me!" | `__raw/screams_and_exclamations_1.mp3`, 46.2-47.9 s |
| "I gotta get the fuck outta here!" | `scared/i_gotta_get_the_fuck_outta_here.mp3` |
| "Where the hell are ya?", "Where the hell is this girl?" | `calling_out/` |
| Unclear: "Daddy, I don't get..." | `Audio/Voice/daddyidont.mp3` |

Music in use: `parasite-eve-ish-calm-buildup` (main menu), `tense-chase-music` (car). Unused: `ambient-horror-vibe`, `halloweenish-theme`, `life-is-strange-ish-theme`.

`paper_ripping.wav` and `police_radio.wav` in `Audio/Placeholders/` are stand-ins for flashbacks C and E, made by `tools/sound_effects/make.py`. The recordings differ a lot in loudness; a new one needs a line in `Flashbacks.VOLUME` that brings it to about -18 LUFS.

## Crash scene subtitle times

Measured times, now used by flashback `H` in `Story/Flashbacks.gd`:

| Start | Line |
|---|---|
| 14.6 | Billy: Shh, shh. Here she comes. |
| 17.2 | Merideth: Don't panic now, Peggy, you can do... |
| 20.4 | Peggy: Oh shoot. Here we go, I guess. |
| 22.4 | Billy: That's right, baby. Go on, get her! |
| 26.7 | Billy: Yeehaw! |
