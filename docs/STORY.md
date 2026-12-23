# The Haunting on Burgundy Street — Story & Game Flow

Transcribed from the team's Figma board (`docs/THIS_IS_THE_FIGMA_EXPORT.jpg`, 22326×26070). This file is the text source of truth for the planned story; the board itself is a snapshot (closing notes dated 9/29/2023). Sticky authors: Dave, Connor C, Savion Moore, Sam.

Items marked **[open]** are unresolved on the board itself. Recorded lines are canon: see [AUDIO.md](AUDIO.md).

## Decisions (Dave, 2026-12-21)

- The daughter is **Madeline** (Maddy). The board's "Madison" card is out of date.
- There are **six** polaroids.
- **Peggy** causes the crash by jumping into the road.
- The office must not depend on a confusing key hunt.
- Richard's monologue has to fit the existing audio build-up.
- The necklace becomes a flashback, cutscene or turning point.
- **Christina was the sacrifice to the demon.** Her family's belongings are in the Hicks' house because they came from her **crashed car**.
- The game is set in **New Orleans**. Richard's home and the Hicks' home are **both on Burgundy St**. The game takes place in the Hicks' house. The voicemail's "on Mills Ave" will be fixed to Burgundy St (see AUDIO.md).

## Approved plan (built 2026-12-21)

**What came from the car.** The photo of Christina, the camera and the photo with it, the family polaroids, Maddy's old bear and the necklace. The crib isn't from the car: it's the Hicks' own, in Peggy's room, with Maddy's bear left in it.

**Objects trigger memories; they don't have to show them.** The police and drunk scenes happen after Christina's death, and she couldn't have photographed the Hicks' scenes. So a polaroid from the car shows an ordinary family moment, and the demon, a spirit of memory, supplies the scene.

**The demon manipulates the house.** The belongings are real and came from the car. The demon moves them where Richard will find them, controls the doors and shows him the memories.

**Gemory in the lore** (*Goetia*, spirit 56, "Gremory, or Gamori"): "appeareth in the Form of a Beautiful Woman"; "His Office is to tell of all Things Past, Present, and to Come; and of Treasures Hid". The book calls some other spirits liars, but not this one. So in the game he **deceives with the truth**: the memories are real, but the faces he wears are false. "Treasures Hid" also explains why Billy expects to be a millionaire.

**Who Maddy met.** The demon wearing the family's faces, since the Hicks were already dead. **He also appears to Richard as Christina:** in the upstairs hall after the second photo, and in the mirror before it breaks.

**[open]** Did Christina die in the crash, or did the Hicks take her from the car and kill her in the ritual? The summoning recording never mentions her, so dying in the crash fits it best.

**Six polaroids, using the board's own arrows.** Every scene already has recordings. The first three can be found in any order but play in this order; the rest are in sequence.

| # | Place | Scene |
|---|---|---|
| 1-3 | Dining room, master bedroom, fridge | D past midnight, E police, F drunk |
| 4 | Office | G the Hicks' plan, then Richard is thrown out of the window |
| 5 | Backyard | H the crash |
| 6 | Laundry | I the summoning |

This drops the four unrecorded placeholders: happy family, accident (already in H), phone call and someone at the window.

**Office: no key.** After the third photo every door slams, except the upstairs bathroom. The mirror breaks, and the office door, across the hall, creaks open by itself.

**Necklace: the turning point into Act 3.** The framed photo in the house shows her wearing it. The Hicks took it from the car for the ritual, and it lies in a locked box beside the laundry polaroid (their offering box; the heart-shaped key on the dining table opens it). Richard taking it back is what sets off the demon's rage.

**Monologue (step 5), about 15 s.** Ambience goes MIN, WITH_BASS, MAX. After the last line the front door creaks open, then slams when Richard reaches it.

> "Just give me some time." That's what I told her.
> Maddy needed a father. She got... whatever I was.
> It's your birthday tomorrow, Christy. She wanted to do something special.
> I'm gonna find her. And we're going home.
> *(The door opens, then slams.)* I gotta get the fuck outta here! *(already recorded)*

**Act 3 memory.** Replay the voicemail's "Her family is really nice and they invited me to dinner" over the Hicks at the table with glowing eyes: the board's fake-family idea, with no new recording.

**Attic.** Use the recorded "Maddy, it's me, your dad."

## Premise

Richard's wife Christina is dead (car crash into a lake, presumed accident). Things at home have been bad since: he lost his job, started drinking, and his relationship with his daughter Madeline (Maddy) fell apart. Richard and Maddy live on Burgundy Street. Maddy meets the girl from the "weird house" on the same street and goes there for dinner. That house is where the game takes place.

The truth: the people who lived there are a family of hick cultists (Billy, Merideth, and daughter Peggy). Their cult leader Keith was planning a summoning; they decided to summon the demon themselves to get rich off its knowledge. The ritual needs goat's blood, a blessing from a first-born (Peggy), and **the sacrifice of a loving mother** — so they staged Christina's car crash. The demon (Gemory, "ancient spirit of memory and knowledge") then turned on them and killed them. Richard pieces this together through flashbacks triggered by photos found in the house, while the demon hunts him.

Misc. ideas on the board: a picture of the wife you can look at that fades as you look and calms you down; setting it in Florida for environmental context; "the demon gives you truth in exchange for your sanity".

## Characters

| Role | Name | Voice |
|---|---|---|
| Dad (player) | Richard (surname inconsistent: "Mulligan" in one script, "Mr Campbell" in another) **[open]** | Mark |
| Daughter | Madeline ("Maddy") | ??? |
| Wife | Christina (Christy) | ?? |
| Cultist dad | Billy | Daniel |
| Cultist mom | Merideth (also spelled Meredith) | Anthony |
| Cultist daughter | Peggy | Dave |
| Demon | Loosely based on Gemory ("Gemry" in script) | ??? |
| Offscreen | Keith (cult leader), Ned (got Richard's promotion), Rob, an Officer | — |

## Items

Wife's necklace, key to the upstairs bedroom, camera (flash stuns the ghost), crowbar, keys. (Code currently uses a **hatchet** where the board uses a **crowbar**.)

## House layout (from the floor-plan sketch)

- **Ground floor:** kitchen strip along the top (fridge, oven, dishwasher), dining room, laundry room, a bathroom (`br`), living room with the staircase, front door at the bottom.
- **Upstairs:** bathroom, office, kid's bedroom, master bedroom, central hallway/stairs.
- **Outside:** front yard, backyard with a playground, attic accessed by a dangling cord upstairs.

The board also has a numbered-marker overlay (green = game-sequence step happens here, red = "locked until step N"). The markers line up with the floor plan: see `docs/figma/17_step_map_on_floor_plan.jpg`. Red marks locked doors: 2 laundry, 3 kid's room, 9 office, 10 side door. Step 13 (barricade) is in the **downstairs** bathroom; the game currently uses the upstairs one.

## Game sequence

Step numbers match the green markers on the board. Purple banners are milestones.

### Act 1

0. **Voicemail from daughter** (pre-game). She met the neighbors at the "weird house", says they're nice. Indirect exposition: wife dead, daughter at house, things have been bad lately.
1. **Arrival.** Richard drives over, finds the front door open and the house looking abandoned.
2. **Explore.** Nothing interesting downstairs. Upstairs office and kid's room are locked; both bathrooms unlocked; side outside door locked; front door open; front yard accessible but empty.
   - **Master bedroom:** a picture of his wife triggers **Flashback A (dancing)**. A crowbar lies by the bed.
   - **First ghost encounter:** after the flashback the front door opens, someone walks in, sets keys down, and walks upstairs. Heartbeat, tense moment — the player must hide quickly or the sequence restarts from the front door opening. While hiding, the demon enters the room, lingers, maybe laughs. It walks back downstairs; audio calms; the washer and dryer shut off.
   - ▶ **HID FROM GHOST**
3. / 4. **Keys, crowbar, camera.** Keys are on the living-room table. Use the crowbar to get into the laundry room. Find the **camera**; with it is another picture → **Flashback B (layoff)**.
5. **Monologue walk.** Richard talks to himself (emotions, regrets) while the player walks; timed to end as you reach the front door, which then **slams shut**.
6. **Kid's room.** Get close to the crib, pick up the bear → **Flashback C (birthday)**. The ghost walks in and corners the player; the player must figure out to take out the camera and **flash** it. The ghost runs; the player hides.
   - ▶ **USED CAMERA TO DEFEAT GHOST**

### Act 2 — the five polaroids

After the ghost loses the player it despawns and the player can explore. All rooms are unlocked except the outside side door and the office. Five pictures are placed around the house; they can be found in any order, but the flashbacks play in a fixed sequence.

7/8. Polaroids at **master bedroom**, **dining room** and **fridge**:
   - "Happy family" memory (dining room).
   - Two people arguing in the woods about timing until a car's headlights appear in the distance (the Hicks on the night of the assassination).
   - Christina driving; a tire pops and sends her into the lake.
   - After the **second** memory, all doors close and the office opens.
9. **Upstairs bathroom mirror jumpscare.** The mirror breaks; a key inside opens the office. ▶ **Mirror Jumpscare**
10. **Office polaroid.** Richard on the phone with his wife — a memory he couldn't (or wasn't allowed to) remember. She talks about an odd family she saw recently.
   - Rule: the third polaroid is always upstairs, and after it the player is pushed out of the window and has to find a way to hide in the playground.
11. **Backyard polaroid.** Maddy reading in her room, with hints that someone is watching her from outside.
12. **Laundry polaroid.** A man sees the corpses of his wife and daughter before being killed himself (Billy's death).
   - ▶ **Found all the pictures**

### Act 3

- After the last picture, objects start flying and there's a shrill screech.
13. The player runs and **barricades** himself in the bathroom. The ghost bangs on the door; after a while it goes calm outside and the player is prompted to leave. (A "scary demon polaroid" card feeds into this beat.) ▶ **Barricaded from Ghost**
14. Upstairs, a dangling attic cord. Interact to enter the **attic**: murdered hicks and a woman tied to a chair with a bag over her head. Approaching the daughter triggers the final cutscene.
15. **Climactic chase:** father and daughter run out of the house.

Closing notes (9/29/2023): Act 3 might be short on flashbacks — a ghost encounter or two, a couple of flashbacks about the daughter's experience at the house, then the attic and the final **parallax + voiceover cutscenes**. Finish writing flashbacks and the game sequence; just bring the character from room to room, nothing intricate. Once cutscenes are done, bring in the voice actors.

### Act table (alternate summary on the board)

Act 1: voicemail → drive over → explore → find wife picture → flashback → ghost approaches, hide → ghost leaves → find keys → crowbar into laundry → camera triggers flashback → slow monologue walk to kids room → ghost confronts in kids room → stun ghost with camera and hide. Act 2: look for clues leading to the office → lockbox in the office whose discovery forces Richard to hide → … (unfinished).

## Flashbacks

Planned content (no fixed order): Richard/Christina good time; Richard/Christina fighting; Richard/Christina with newborn; cultists scheming (why they're summoning); targeting and killing the wife (with reason); demon turning on the cultists and killing them; Maddy talking to a visage of the family (demon in a window?), maybe a demon noise as she walks away. Note: don't forget the cultists have a daughter.

Picture list: (1) Richard and Christina dancing, (2) Richard and Christina fighting, (3) Christina holding Madeline in a hospital bed with Richard off to the side.

**Visual style:** sepia, vignetted old photographs; glowing edge-detected line art (a living-room sketch shows the couple dancing while a figure stands in a doorway behind them). A reference card ("Mass Manipulation") illustrates the idea of glowing eyes/marks on people to show **the demon faking the interaction with the family**.

### Scripts

**A — Dancing** (picture: Richard and Christina dancing in the living room; audio: a song they like)
> Christina: So what do you think?
> Richard: About what?
> Christina: You gonna tell your boss that it's time for Richard Mulligan to be the new VP of Sales?
> Richard: Ha, honey, I told you, Ned's a lock for that role.
> *They both laugh.*
> Richard: Promotion or not, once your bake sales kick off, I'm betting you'll be the one stealing the show.

**B — Layoff** (Richard didn't get promoted)
> Richard: Honey I… I've got some bad news
> Christina: What is it
> Richard: The layoffs hit. I was cut
> Christina: Oh my god Richard
> Richard: We can make this work. I just have to-
> Christina: We just had a baby Richard!
> Richard: We'll have to make some adjustments
> Christina: Like what, sell the house??
> Richard: No, god no, I just need some time. Rob said [COMPANY] is hiring
> Christina: That was four months ago
> Richard: Honey, just give me some time. We'll get through this
> *Baby starts making noise; Christina comforts baby; Richard lets out a stressed sigh…*

**C — Birthday**
> *(Sound of paper ripping)*
> Madeline: Oh my gosh!
> Christina: Happy birthday, honey!
> Madeline: It's the dollhouse!
> Richard: Wow look at that
> Madeline: Can we set it up now?
> Christina: Of course! Where do you want to put it?
> Madeline: In my room! Come on!
> Richard: Don't forget you've got a whole cake too
> Christina: Sounds like someone's hungry

**D — Past midnight**
> *(Sound of front door opening)*
> Christina: Maddy? It's past midnight.
> Madeline: Mom, I told you I'd be late. Jake's band was playing.
> Richard: Your phone died again?
> Madeline: Sorry, I forgot to charge it.
> Christina: We were worried sick.
> Madeline: I know mom. I can take care of myself.
> Richard: Just… call next time, okay?
> Madeline: *(footsteps on stairs)* Sure. Night.

**E — Police**
> *(Police radio chatter in the background)*
> Officer: We're following every lead we have. But Mr Campbell, you have to work with us.
> Madeline: *(interrupting)* This is so fucked!
> Richard: *(voice hollow)* Maddy…
> Madeline: No, don't. Just… don't.
> *(Madeline's footsteps stomping away)*
> Officer: *(clears throat)* Sir, when you're ready…
> Richard: Yeah, go ahead

**F — Drunk**
> *(Sound of door creaking open)*
> Richard: *(slurring)* Oh… you're home.
> Madeline: Christ, Dad. You're wasted.
> Richard: no…
> Madeline: It's a Tuesday night.
> Richard: Don't lecture me. I'm still your father.
> Madeline: Then act like it.
> *(Hurried footsteps on stairs)*

**G — Hicks devise the plan**
> Billy: "Keith said the final summoning ritual is on toosdee"
> Merideth: Yeah so?
> Billy: "Merideth, what if WE summoned the demon for ourselfves"?
> Daughter: Are you fuckin kidin me??
> Billy: Hear me out.. If Keith does the summonin, he's liable to use it for himself and who knows what we get out of it. Merideth if we do it, we dont need nobody else honey. We'll be millionaires with all that old bag of bones can tell us. And what all did Keith say? We need goats blood, a blessing from your first born, and the sacrifice of a loving mother
> Peggy: Well that rules you out!
> Merideth: shut the fuck up
> Peggy: you shut the fuck up
> Merideth: make me u little brat
> Billy: Both of ya! Shut the fuck up! I already have a woman in mind

**H — Hicks on the night of the assassination**
> Merideth: Alright now when she come round the corner jump out and flail around
> Peggy: why can't Billy do it?
> Billy: Cuse you ain't been useful up to this point!
> Peggy: I'm givin the damn blessin! You think that aint nothin??
> Billy: Shh shh, here she comes
> Meredith: Don't panic now Peggy you can do thi-
> Peggy: Oh shit! well here I go I guess…
> *Audio of inciting a car crash*

**I — Hicks on the night of the summoning**
> Peggy: I don't know about this y'all demons and shit ain't something to mess with
> Billy: Oh hells bells, quit yer belly achin!
> Meredith: Peggy baby doll we can't back out now
> Peggy: This dont feel right
> Meredith: I know honey but it is
> Peggy: I, Peggy.. doby declear that I give my wholehearted blessing to summon you, Gemry, oh ancient spirit of memory and knowledge
> *noises??*
> Billy: Whoa now, I think it's really workin!!
> Billy: Oh sweet baby jesus, not like this!
> *Fires shots. Demon killing noises. Play audio of demon freaking out and killing them…*

Script → step mapping, from the board's arrows: A ← master bedroom picture (step 2), B ← camera picture (3/4), C ← crib/bear (6). D ← dining room, E ← master bedroom, F ← fridge, G ← office, H ← backyard, I ← laundry. For G, H and I, recorded takes exist in `Audio/Voice/polaroids/` (`Scene - Hicks Devise plan`, `Hicks Car Crash`, `Hicks Summon the Demon`, `Laid off`).

## Systems the board asks for

- **Flashback mechanic**: photo/polaroid → cutscene (still image(s) + voice audio) → return to the player.
- **Sequencing primitives**: spawn the ghost; give the ghost a command; spawn/remove an object; lock/unlock a door; enable/disable other interactive items (flashback, speech, pickup…); play a scene, then return to the player (maybe moving the player or editing their state).
- **Ghost uptime/downtime**: spawn points; an initial destination or a more specific directive.
- **Ghost action queue**:
  - *move to*: interrupted if it sees the player; don't repeat a move done recently.
  - *chase (high intensity)*: resets recent moves; interrupted if it loses the player (no vision for 5 s).
  - *chase (low intensity)*: interrupted if it loses the player (no vision for 5 s).
  - *idle*: give the ghost a move-to command.
- **Floor-stepping noises.**
- From the sequence: hiding (with fail → restart beat), camera flash stun, door slam, objects flying, barricading a door, attic cord, final chase, parallax + voiceover end cutscenes.

## How the code implements this

Every step is a beat in `Story/Act1.gd`, `Act2.gd` or `Act3.gd`, run by `Story/StoryDirector.gd` (see CLAUDE.md, "Story system"). Things without art are coloured placeholders labelled `PLACEHOLDER: <name>` in game.

| Step | Beat | What's built | Still placeholder or open |
|---|---|---|---|
| 0 Voicemail | Intro scene | Voicemail audio + subtitles over the parallax art | Final art (ART-1) |
| 1 Arrival | `arrival` | Car transition, Richard's call-outs, walk to the front door | — |
| 2 Explore | `explore` | Initial locks per the board; photo of Christina → flashback A | Photo frame model |
| 2 First encounter | `first_encounter` | The start and end of the cue track (door, steps, keys; door slam), heartbeat, demon walks upstairs and comes up to the wardrobe; the lamp dies, she turns and stares at him, lightning shows her face; hide in the wardrobe or get caught and restart | Laugh and washer/dryer are subtitles only |
| 3/4 Keys & camera | `keys_and_camera` | Keys on the living room table; hatchet breaks the laundry planks; camera pickup → flashback B | Hatchet stands in for the crowbar (WRITE-5); camera model |
| 5 Monologue | `monologue` | Lines over the building ambience; front door opens, slams and locks | Subtitles only until Mark records it (VO-1) |
| 6 Kid's room | `kids_room` | Keys open the room; crib + bear → flashback C; the demon comes up the stairs; camera flash stuns it and it flees | Crib/bear models |
| 7/8 | `free_explore`, `family_photos` | Three photos in any order, memories in fixed order (D → E → F); Christina stands in the upstairs hall after the second | Christina is a glowing drawing |
| 9 Mirror | `mirror` | Doors slam; Christina behind him in the glass, the candles go out and only her eyes are left, then the demon; the office opens by itself | Mirror model, scare sound |
| 10 Office | `office` | Office photo → flashback G (the Hicks' plan); the lamp goes out, she stands in the door, then she is on him: thrown out of the window, which stays broken; hide in the playground while the demon searches | — |
| 11 Backyard | `backyard` | Playground photo → flashback H (the crash) | — |
| 12 Laundry | `laundry_photo` | Laundry photo → flashback I (summoning), then Richard takes Christina's necklace | Necklace model |
| 13 Barricade | `rage` | Junk flies, screech; every room goes dark as he runs through it. The demon comes out of the laundry room once Richard has run 5 m from it (or from the living room if he stays 8 s), chase to the upstairs bathroom, Richard pushes the cabinet against the door, knocking, pounding, silence, one last bang that puts the candles out | The screech, banging and scraping are synthesized |
| Act 3 memory | `fake_family` | Photo in the kid's room → Maddy's voicemail over dinner with the demon's fake family | — |
| 14 Attic | `attic` | Attic cord → attic with the chalk circle, the Hicks dead under sheets and Madeline on a chair ; as he reaches her every flame goes out → final cutscene | Madeline is a flat painted figure (ART-4) |
| 15 Chase | `escape` | The house is dark and the demon stands in the open front door; flash her, then run for the yard with Madeline while she comes after them | Madeline is a flat painted figure (ART-4) |
| Ending | `ending` | Ending card, save cleared, back to the main menu | Parallax + voiceover ending (ART-1) |

Flashback voice: the takes in `Audio/Voice/polaroids/` cover all of Richard's and Madeline's lines and the three Hicks scenes. **Christina and the Officer were never recorded**, so their lines are subtitle-only (see `Story/Flashbacks.gd`).
