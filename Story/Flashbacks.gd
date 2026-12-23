extends RefCounted

class_name Flashbacks

## Flashback content, keyed by the letters used in docs/STORY.md.
##
## Most scenes were recorded one actor at a time (Mark = Richard, 4v = Madeline),
## so they're assembled line by line from slices of those takes:
##   [speaker, text]                      subtitle only (not recorded yet)
##   [speaker, text, clip, from, to]      play clip from..to seconds
## Christina and the Officer have no recordings yet.
## The three Hicks scenes are pre-mixed, so they use "track".
##
## Clip times were measured from the takes' waveforms; nudge them here if a
## line clips. "images" fall back to an [ART PLACEHOLDER] card with "art_note".

const VO := "res://Audio/Voice/polaroids/"
const DANCE := VO + "Dance 2.wav"
const LAYOFF := VO + "No promoted 1.wav"
const BDAY_RICHARD := VO + "birthday 1.wav"
const BDAY_MADELINE := VO + "4v bday 1.wav"
const LATE_RICHARD := VO + "coming home late 2.wav"
const LATE_MADELINE := VO + "4v home late.wav"
const POLICE_RICHARD := VO + "accident 1.wav"
const POLICE_MADELINE := VO + "4v police 1.wav"
const DRUNK_RICHARD := VO + "drunk 1.wav"
const DRUNK_MADELINE := VO + "4v drunk dad.wav"
const VOICEMAIL: String = "res://Audio/Voice/phonecall_no_street.mp3"
const SAINTS: String = "res://Audio/Voice/Richard/saints_go_marching_in_sing_along.mp3"
const CALLING_OUT: String = "res://Audio/Voice/Richard/__raw/calling_out_to_maddy.mp3"
const CUES: String = "res://Audio/Placeholders/firstencountercues.mp3"
const PAPER: String = "res://Audio/Placeholders/paper_ripping.wav"
const RADIO: String = "res://Audio/Placeholders/police_radio.wav"

# The takes were recorded at very different levels. This brings every voice to about -18 LUFS.
const VOLUME: Dictionary = {
    DANCE: -6.0, LAYOFF: -6.0, BDAY_RICHARD: -6.0, LATE_RICHARD: -6.0,
    BDAY_MADELINE: 4.0, SAINTS: 4.0, LATE_MADELINE: 6.0,
    POLICE_RICHARD: -3.0, POLICE_MADELINE: -3.0, DRUNK_RICHARD: -4.0, DRUNK_MADELINE: -1.0,
    VOICEMAIL: 15.0, CALLING_OUT: -15.0, CUES: 7.0,
    VO + "Scene - Hicks Devise plan.mp3": -8.0,
    VO + "Scene - Hicks Car Crash.mp3": -6.0,
    VO + "Scene - Hicks Summon the Demon.mp3": -6.0,
}

const DATA := {
    "A": {
        "title": "The dance",
        "images": ["res://Images/flashbacks/dance.png",
                   "res://Images/flashbacks/dance_doorway.png"],
        "image_at": {4: 1},
        "lines": [
            ["Richard", "(singing) Oh, when the saints go marching in...", SAINTS, 0.0, 9.0],
            ["", "Christina laughs"],
            ["Christina", "So what do you think?"],
            ["Richard", "About what?", DANCE, 0.85, 2.1],
            ["Christina", "You gonna tell your boss that it's time for Richard Mulligan to be the new VP of Sales?"],
            ["Richard", "Ha, honey, I told you, Ned's a lock for that role.", DANCE, 8.1, 12.2],
            ["", "They both laugh", DANCE, 14.35, 15.4],
            ["Richard", "Promotion or not, once your bake sales kick off, I'm betting you're going to be the one stealing the show.", DANCE, 17.5, 22.6],
        ],
    },
    "B": {
        "title": "The layoff",
        "images": ["res://Images/flashbacks/layoff.png"],
        "art_note": "Richard and Christina in the kitchen, newborn Madeline in her arms",
        "lines": [
            ["Richard", "Honey, I... I've got some bad news.", LAYOFF, 1.7, 5.6],
            ["Christina", "What is it?"],
            ["Richard", "The layoffs hit. I was cut.", LAYOFF, 8.05, 11.2],
            ["Christina", "Oh my god, Richard."],
            ["Richard", "We can make this work. I just have to-", LAYOFF, 13.95, 16.9],
            ["Christina", "We just had a baby, Richard!"],
            ["Richard", "We'll have to make some adjustments.", LAYOFF, 22.1, 24.4],
            ["Christina", "Like what, sell the house?"],
            ["Richard", "No, god, no. I just need some time.", LAYOFF, 26.9, 30.75],
            ["Richard", "Rob said his company is hiring.", LAYOFF, 31.2, 33.2],
            ["Christina", "That was four months ago."],
            ["Richard", "Honey, just give me some time. We'll get through this.", LAYOFF, 36.95, 40.6],
            ["", "The baby starts to cry. Christina comforts her."],
            ["", "Richard lets out a stressed sigh", LAYOFF, 48.4, 49.95],
        ],
    },
    "C": {
        "title": "The birthday",
        "images": ["res://Images/flashbacks/birthday.png"],
        "art_note": "Little Madeline tearing the paper off a dollhouse, Christina and Richard behind her",
        "lines": [
            ["", "Paper ripping", PAPER, 0.0, 1.9],
            ["Madeline", "Oh my gosh!", BDAY_MADELINE, 0.9, 2.2],
            ["Christina", "Happy birthday, honey!"],
            ["Madeline", "It's the dollhouse!", BDAY_MADELINE, 4.8, 6.25],
            ["Richard", "Wow, look at that.", BDAY_RICHARD, 6.4, 7.8],
            ["Madeline", "Can we set it up now?", BDAY_MADELINE, 8.1, 9.45],
            ["Christina", "Of course! Where do you want to put it?"],
            ["Madeline", "In my room! Come on!", BDAY_MADELINE, 12.2, 13.95],
            ["Richard", "Don't forget you've got a whole cake too.", BDAY_RICHARD, 14.3, 16.8],
            ["Christina", "Sounds like someone's hungry."],
        ],
    },
    "D": {
        "title": "Past midnight",
        "images": ["res://Images/flashbacks/late.png"],
        "lines": [
            ["", "The front door opens", CUES, 0.0, 1.4],
            ["Christina", "Maddy? It's past midnight."],
            ["Madeline", "Mom, I told you I'd be late. Jake's band was playing.", LATE_MADELINE, 6.85, 10.5],
            ["Richard", "Your phone died again?", LATE_RICHARD, 5.3, 6.9],
            ["Madeline", "Sorry, I forgot to charge it.", LATE_MADELINE, 12.7, 14.6],
            ["Christina", "We were worried sick."],
            ["Madeline", "I know, Mom. I can take care of myself.", LATE_MADELINE, 16.7, 19.5],
            ["Richard", "Just... call next time, okay?", LATE_RICHARD, 14.5, 17.15],
            ["Madeline", "Sure. Night.", LATE_MADELINE, 23.0, 24.4],
        ],
    },
    "E": {
        "title": "The police",
        "images": ["res://Images/flashbacks/police.png"],
        "art_note": "An officer with a notepad at the kitchen table; Madeline storming out",
        "lines": [
            ["", "Police radio chatter in the background", RADIO, 0.0, 3.4],
            ["Officer", "We're following every lead we have. But sir, you have to work with us."],
            ["Madeline", "This is so fucked!", POLICE_MADELINE, 3.05, 4.75],
            ["Richard", "Maddy...", POLICE_RICHARD, 5.55, 6.45],
            ["Madeline", "No, don't. Just... don't.", POLICE_MADELINE, 6.85, 9.2],
            ["", "Madeline's footsteps stomp away", CUES, 8.0, 11.0],
            ["Officer", "Sir, when you're ready..."],
            ["Richard", "Yeah, go ahead.", POLICE_RICHARD, 13.35, 15.4],
        ],
    },
    "F": {
        "title": "Tuesday night",
        "images": ["res://Images/flashbacks/drunk.png"],
        "art_note": "Richard slumped in an armchair with a bottle; teenage Madeline on the stairs",
        "lines": [
            ["", "A door creaks open", CUES, 20.3, 21.3],
            ["Richard", "Oh... you're home.", DRUNK_RICHARD, 1.95, 3.8],
            ["Madeline", "Christ, Dad. You're wasted.", DRUNK_MADELINE, 0.8, 3.25],
            ["Richard", "No...", DRUNK_RICHARD, 7.2, 8.2],
            ["Madeline", "It's a Tuesday night.", DRUNK_MADELINE, 5.1, 6.8],
            ["Richard", "Don't lecture me. I'm still your father.", DRUNK_RICHARD, 11.05, 13.4],
            ["Madeline", "Then act like it.", DRUNK_MADELINE, 10.15, 11.3],
            ["", "Footsteps on the stairs", CUES, 8.0, 11.0],
        ],
    },
    "G": {
        "title": "The Hicks devise a plan",
        "images": ["res://Images/flashbacks/plan.png"],
        "art_note": "The Hicks family arguing around a kitchen table covered in occult junk",
        "track": VO + "Scene - Hicks Devise plan.mp3",
        "subs": [
            [0.0, "Billy", "Now, Keith said the final summoning ritual is on a Tuesday."],
            [4.9, "Merideth", "Yeah, so?"],
            [6.7, "Billy", "Well Merideth, what if we summon the demon for ourselves?"],
            [10.9, "Peggy", "Are you fucking kidding me?"],
            [12.7, "Billy", "Now now, hear me out. If Keith does the summoning, he's liable to use it for himself, and who knows what we get out of that."],
            [20.3, "Billy", "Merideth, if we do it, we don't need nobody else, honey. We'll be millionaires with all that old bag of bones can tell us."],
            [28.5, "Billy", "And what all did Keith say?"],
            [30.3, "Billy", "We need goat's blood, a blessing from your firstborn, and the sacrifice of a loving mother."],
            [36.3, "Peggy", "Well, that rules you out."],
            [38.1, "Merideth", "Oh, shut the fuck up."],
            [40.5, "Peggy", "You shut the fuck up."],
            [41.8, "Merideth", "Make me, you little brat."],
            [43.7, "Billy", "Now both of you shut the fuck up. I already got me a woman in mind."],
        ],
    },
    "H": {
        "title": "The night of the crash",
        "images": ["res://Images/flashbacks/crash.png",
                   "res://Images/flashbacks/crash_headlights.png"],
        "art_note": "Two figures crouched in the woods by a road; headlights coming around the bend",
        "track": VO + "Scene - Hicks Car Crash.mp3",
        "image_times": {20.4: 1},
        "subs": [
            [0.0, "Merideth", "Alright now, when she comes around the corner, jump out and flail around."],
            [6.0, "Peggy", "Why can't Daddy do it?"],
            [8.1, "Billy", "'Cause you ain't been too useful up to this goddamn point."],
            [11.2, "Peggy", "Well, I'm giving the damn blessing! You think that ain't nothing?"],
            [14.6, "Billy", "Shh, shh, shh. Here she comes."],
            [17.2, "Merideth", "Don't panic now, Peggy, you can do..."],
            [20.4, "Peggy", "Oh shoot. Here we go, I guess."],
            [22.4, "Billy", "That's right, baby. Go on, get her!"],
            [24.4, "", "Christina's car swerves and crashes"],
            [26.7, "Billy", "Yeehaw!"],
        ],
    },
    "I": {
        "title": "The summoning",
        "images": ["res://Images/flashbacks/summoning.png",
                   "res://Images/flashbacks/summoning_demon.png"],
        "art_note": "Candles and a chalk circle in an attic; the Hicks kneeling; something rising",
        "track": VO + "Scene - Hicks Summon the Demon.mp3",
        "image_times": {50.0: 1},
        "subs": [
            [0.0, "Peggy", "I don't know about this, y'all. Demons and shit ain't nothin' to mess with."],
            [5.0, "Billy", "Aw, hell's bells, quit your belly achin'."],
            [8.0, "Merideth", "Peggy, baby doll, we can't back out now."],
            [13.0, "Peggy", "This just don't feel right."],
            [15.0, "Merideth", "I know, honey, but it is."],
            [18.0, "Peggy", "Oh Lord help me. Okay then."],
            [23.0, "Peggy", "I, Peggy, do hereby declare that I give my wholehearted blessing to summon you, Gemory, oh ancient spirit of memory and knowledge."],
            [38.0, "Peggy", "Amen."],
            [43.0, "Billy", "Whoa now, I think it's actually starting to work."],
            [48.0, "Peggy", "Daddy, look here."],
            [50.0, "Billy", "Oh sweet baby Jesus, not like this."],
            [54.0, "", "Gunshots. The demon screams."],
        ],
    },
    "DINNER": {
        "title": "Dinner with the neighbors",
        "images": ["res://Images/flashbacks/dinner.png",
                   "res://Images/flashbacks/dinner_eyes.png"],
        "image_at": {4: 1},
        "art_note": "Madeline at the Hicks' dinner table. Billy, Merideth and Peggy smile at her, eyes glowing",
        "lines": [
            ["Madeline", "I met the girl from there today after school.", VOICEMAIL, 5.7, 7.9],
            ["Madeline", "Her family is really nice and they invited me to dinner.", VOICEMAIL, 8.1, 10.7],
            ["", "The family smiles at her. None of them are breathing."],
            ["Madeline", "Interesting, right?", VOICEMAIL, 10.95, 12.2],
            ["", "Their eyes begin to glow."],
        ],
    },
    "ENDING": {
        "title": "Ending",
        "images": ["res://Images/flashbacks/escape_dark.png",
                   "res://Images/flashbacks/escape.png"],
        "image_at": {2: 1},
        "lines": [
            ["", ""],
            ["", "Richard and Madeline drive away from Burgundy Street"],
            ["", ""],
            ["", ""],
        ],
    },
    "ATTIC": {
        "title": "Madeline",
        "images": ["res://Images/flashbacks/attic.png"],
        "art_note": "Richard pulling the bag off Madeline's head in the attic",
        "lines": [
            ["Richard", "Maddy, it's me, your dad.", CALLING_OUT, 31.1, 32.5],
            ["", "He pulls the bag away. She's alive."],
            ["", "Something moves in the dark behind them."],
        ],
    },
}

static func get_data(id: String) -> Dictionary:
    return DATA[id]
