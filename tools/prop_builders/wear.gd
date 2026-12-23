extends SceneTree

# Gives the furniture, appliances, windows and playground old, used materials instead of one flat colour.
# Every scene in OBJECTS gets its materials as surface overrides, which can be tuned in the editor afterwards.
# Running this again starts from the model's own materials, so it overwrites those edits. See README.md.

const HOUSE: String = "res://Textures/House/"
const WORN: String = "res://Materials/Worn/"

# What each look is made of. Anything here can be changed for one surface in OBJECTS.
#   from      the scan: <from>_albedo, _normal and _orm, unless albedo, normal or orm name another picture
#   metres    how wide one repeat is on the real thing
#   rough     multiplies the scan's roughness, 0 to 1
#   smudges   true: roughness from smudges.jpg, for anything that used to shine
#   bumps     normal map strength
#   metal     0 to 1
#   shine     how strongly it reflects, 0 to 1, normally 0.5
#   dirt      grime, drips, weather, rust, spills, film or dust laid on top, "" for none; dirt_metres is how wide it is
#   pale      true: the dirt is lighter than what it lies on, like dust on a dark screen
#   by_uv     true: the dirt follows the model's UV map, for a model whose normal map has folds and seams in it
#   by_place  true: puts the model's own picture on by position too, for a mesh without a UV map
#   matt      true: takes away the model's own roughness map, for one that glitters
#   unlit     true: takes away the model's own glow
#   outside   true: shows the faces that look at you, for a model that only showed the inner ones and so was lit from behind
const LOOKS: Dictionary = {
    "paint": {"from": "painted", "metres": 0.9, "rough": 0.75, "bumps": 0.8, "dirt": "grime", "dirt_metres": 1.1},
    "peeling": {"from": "peeling_wood", "albedo": WORN + "peeling_white.jpg", "metres": 0.9, "rough": 0.9, "bumps": 0.8, "dirt": "grime", "dirt_metres": 1.5},
    "wood": {"from": "wood", "albedo": WORN + "wood_pale.jpg", "metres": 0.8, "rough": 0.9, "bumps": 1.5, "dirt": "grime", "dirt_metres": 1.2},
    "wood_upright": {"from": "wood", "albedo": WORN + "wood_upright.jpg", "normal": WORN + "wood_upright_normal.jpg", "orm": WORN + "wood_upright_orm.jpg", "metres": 0.8, "rough": 0.9, "bumps": 1.5, "dirt": "grime", "dirt_metres": 1.2},
    "cloth": {"from": "cloth", "metres": 0.45, "rough": 1.0, "bumps": 1.0, "shine": 0.2, "dirt": "spills", "dirt_metres": 1.4},
    "velvet": {"from": "velvet", "metres": 0.5, "rough": 1.0, "bumps": 1.0, "shine": 0.25, "dirt": "spills", "dirt_metres": 1.4},
    "leather": {"from": "leather", "metres": 0.4, "rough": 0.9, "bumps": 1.0, "dirt": "grime", "dirt_metres": 0.9},
    "carpet": {"from": "carpet", "metres": 0.5, "rough": 1.0, "bumps": 1.0, "dirt": "grime", "dirt_metres": 1.0},
    "enamel": {"from": "painted", "metres": 0.8, "rough": 0.55, "smudges": true, "bumps": 0.25, "dirt": "drips", "dirt_metres": 0.9},
    "ceramic": {"from": "painted", "metres": 0.8, "rough": 0.4, "smudges": true, "bumps": 0.06, "dirt": "film", "dirt_metres": 0.9},
    "plastic": {"from": "painted", "metres": 0.6, "rough": 0.85, "smudges": true, "bumps": 0.35, "dirt": "grime", "dirt_metres": 0.7},
    "steel": {"from": "metal", "metres": 0.5, "rough": 1.0, "bumps": 0.6, "metal": 0.8, "dirt": "grime", "dirt_metres": 0.8},
    "chrome": {"from": "metal", "metres": 0.4, "rough": 0.6, "smudges": true, "bumps": 0.15, "metal": 0.9, "dirt": "grime", "dirt_metres": 0.5},
    "glass": {"from": "painted", "metres": 0.4, "rough": 0.25, "smudges": true, "bumps": 0.0, "dirt": "film", "dirt_metres": 0.3},
    "screen": {"from": "painted", "metres": 0.5, "rough": 0.3, "smudges": true, "bumps": 0.0, "metal": 0.35, "shine": 0.8, "dirt": "film", "dirt_metres": 1.6},
    "shower_glass": {"from": "painted", "albedo": WORN + "limescale.png", "metres": 0.8, "rough": 0.2, "smudges": true, "bumps": 0.0, "dirt": "", "outside": true},
    "iron": {"from": "painted", "metres": 0.5, "rough": 0.8, "smudges": true, "bumps": 0.6, "metal": 0.3, "dirt": "rust", "dirt_metres": 0.8},
}

# Used by several objects, so each is a file in Materials/Worn that they share. Change it there and all of them change.
const SHARED: Dictionary = {
    "WindowFrame": ["peeling", "e0dacb", {"metres": 0.8}],
    "Chrome": ["chrome", "b9b4aa"],
    "Steel": ["steel", "a39e95"],
    "Brass": ["chrome", "a3814f", {"rough": 0.7}],
    "BlackIron": ["iron", "2f2c2a"],
    "BlackPlastic": ["plastic", "26241f"],
    "Rubber": ["plastic", "1d1b19", {"rough": 1.0, "shine": 0.3}],
    "Ceramic": ["ceramic", "dbd5c2"],
}

# Object, then surface: the name of the model's own material, or "node#surface" where materials share a name or have none.
# The value is a SHARED name, or [look, colour, changes to the look].
# "keep" is for a surface that has a good picture already: its own material, tinted, with dirt on top.
# "like" copies the look of another surface of the same object, onto something mend.gd added.
# "" is every other surface that has a picture. "scale" is how much bigger the house makes the object.
const OBJECTS: Dictionary = {
    # Kids' room
    "HouseholdObjects/c1/Bed/Bed": {
        "white": ["paint", "c4b9a4"],
        "metal.001": "Chrome",
        "wood_oak": ["keep", "a9a5a0", {"dirt": "grime"}],
        "matress": ["cloth", "d6c8a8", {"dirt_metres": 1.1}],
        "stumps": "BlackPlastic",
        "Blanket": ["keep", "b9a98d", {"dirt": "spills"}],
        "Black&white pattern": ["keep", "c9bda6", {"dirt": "spills", "dirt_metres": 1.6}],
    },
    "HouseholdObjects/c1/Makeup Vanity Table/Makeup Vanity Table": {
        "white paint material": ["peeling", "ddd5c4", {"metres": 1.1}],
        "handles material": "Brass",
        "Material.013": ["paint", "c4b9a4"],
        "chair fabric material": ["keep", "a89a86", {"dirt": "grime", "dirt_metres": 0.7}],
    },
    "HouseholdObjects/c1/JODA Loveseat Teddy Offwhite/JODA Loveseat Teddy Offwhite": {
        "fur texture": ["velvet", "cbc1ad", {"dirt": "film", "dirt_metres": 2.4}],
        "b": ["wood", "3a2c22"],
    },
    "HouseholdObjects/c1/Chest of drawers Polaris 2S_2D/Chest of drawers Polaris 2S_2D": {
        "": ["keep", "a9a5a0", {"dirt": "film"}],
        "Uchwyt Nozka Biay Berlin": "Steel",
        "PVC DCZ": ["plastic", "8d7355"],
    },
    "HouseholdObjects/c1/Photos Garland/Photos Garland": {
        "scale": 1.54,
        "Material.011": ["cloth", "6b5530", {"metres": 0.1, "dirt": ""}],
        "Rough pine board wall": ["wood_upright", "b98f63", {"metres": 0.15, "dirt_metres": 0.2}],
        "metal": "Steel",
        "Material.007": "Brass",
        "Material.008": ["plastic", "9c4632"],
        "": ["keep", "c4b697", {"dirt": "film", "dirt_metres": 0.3, "rough": 0.45}],
    },
    "HouseholdObjects/c1/Kenny t-shirt over pipe folded/Kenny t-shirt over pipe folded": {
        "Metal.001": "Steel",
    },

    # Bedrooms, office and landing
    "HouseholdObjects/c1/Commode/Commode": {
        "Drawer": ["paint", "cfc6b3", {"dirt": "drips"}],
        "DrawerPuller": "BlackIron",
        "DrawerMetal": "Steel",
    },
    "HouseholdObjects/c1/Meliades/Meliades": {
        "book_001#0": ["cloth", "56617f", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_003#0": ["cloth", "9a5f45", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_005#0": ["cloth", "978450", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_009#0": ["cloth", "56617f", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_011#0": ["cloth", "647c7b", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_013#0": ["cloth", "9a5f45", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_015#0": ["cloth", "56617f", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_017#0": ["cloth", "56617f", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_019#0": ["cloth", "737d55", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_021#0": ["cloth", "9a5f45", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_025#0": ["cloth", "737d55", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "book_027#0": ["cloth", "647c7b", {"metres": 0.2, "dirt": "grime", "dirt_metres": 0.4}],
        "Material.004": ["cloth", "b9ad96", {"metres": 0.2, "dirt_metres": 0.4}],
        "Papper Sheet": ["cloth", "cdbf9f", {"metres": 0.1, "dirt_metres": 0.4}],
        "Jar Green": ["enamel", "5f6244", {"dirt": "grime"}],
        "Ceramic": ["enamel", "c2b9a6", {"dirt": "grime"}],
        "Decoration jar": ["enamel", "6b5e6e", {"dirt": "grime"}],
        "Metal bleck": "BlackIron",
    },
    "HouseholdObjects/c1/Bed Pippin Drawing Q beige/Bed Pippin Drawing Q beige": {
        "": ["keep", "bfb098", {"dirt": "spills", "dirt_metres": 1.7}],
    },
    "HouseholdObjects/dresser/dresser": {
        "": ["keep", "a5a19c", {"dirt": "film"}],
        "Plastic structured in gray.001": "BlackPlastic",
    },
    "HouseholdObjects/homedesk/homedesk": {
        "": ["keep", "a5a19c", {"dirt": "film"}],
        "Plastic structured in gray": "BlackPlastic",
    },
    "HouseholdObjects/c1/Open wardrobe/Open wardrobe": {
        "Steel": "Steel",
        "Steel.001": "Steel",
        "Steel.003": "Steel",
        "Steel.004": "Steel",
        "Black plastic PL": "BlackPlastic",
        "fabric": ["keep", "9d9a86", {"dirt": "film", "dirt_metres": 0.7, "shine": 0.1, "rough": 1.0, "matt": true, "bumps": 0.3}],
        "": ["keep", "b0a899", {"dirt": "film", "dirt_metres": 0.7, "shine": 0.2}],
        "Matal solid paint white.001": ["keep", "b5ab97", {"dirt": "rust", "dirt_metres": 0.5}],
    },
    "HouseholdObjects/c1/Tv cabinet/Tv cabinet": {
        "wood_fine_25": ["wood", "8a6a52"],
        "wood_fine_25.001": ["wood", "8a6a52"],
        "pult_shershaviy.002": ["plastic", "26241f", {"metres": 0.2, "dirt_metres": 0.2}],
        "pult_tmn_korpus.002": ["plastic", "26241f", {"metres": 0.2, "dirt_metres": 0.2}],
        "tv 1.009": "BlackPlastic",
        "tv 2.009": ["screen", "2b2f36"],
        "metal.006": "Steel",
        "Material #7.002": ["plastic", "2b2926"],
        "Material #2100456619.002": ["steel", "4a4640"],
        "Material #5.002": ["plastic", "a8a294"],
        "Material #11.002": "Steel",
        "Material #2100456619.003": ["steel", "4a4640"],
        "Material #3.003": ["plastic", "6d675d"],
        "Material #5.003": ["plastic", "a8a294"],
        "Material #11.003": "Steel",
    },
    "HouseholdObjects/c1/Led tv/Led tv": {
        "scale": 1.82,
        "BlackPlastic": "BlackPlastic",
        "plastic touched": "BlackPlastic",
        "Nikon": "BlackPlastic",
        "Screen": ["screen", "2b2f36"],
    },
    "HouseholdObjects/c1/Old closet/Old closet": {
        "closet": ["keep", "c4beb4", {"dirt": "film", "dirt_metres": 1.8, "shine": 0.25, "bumps": 0.5}],
    },

    # Bathrooms
    "HouseholdObjects/marbletub/marbletub": {
        "Procedural Marble": "Ceramic",
        "hose metal with riges.001": "Chrome",
        "metal.001": "Chrome",
        "polished metal.001": "Chrome",
        "darkness.001": "Rubber",
    },
    "HouseholdObjects/pedestalsink/pedestalsink": {
        "Glazed ceramic": "Ceramic",
        "Iron brushed": "Chrome",
        "Blue": ["plastic", "3a4a86"],
        "Rosso": ["plastic", "8c2f26"],
    },
    "HouseholdObjects/c1/Toilet-01/Toilet-01": {
        "white ceramic": "Ceramic",
        "chrome metal": "Chrome",
        "White plastic": ["plastic", "c6bda8", {"dirt": "drips"}],
    },
    "HouseholdObjects/c1/Older toilet/Older toilet": {
        "tex_toilet": ["keep", "dbd3c2", {"dirt": "film", "dirt_metres": 0.7}],
    },
    "HouseholdObjects/c1/Bathroom Vanity/Bathroom Vanity": {
        "Material.002": ["paint", "cfc6b3", {"dirt": "drips"}],
        "Marble 4": ["keep", "b3aa9c", {"dirt": "film", "rough": 0.4}],
        "Porcelain": "Ceramic",
        "Metal": "Chrome",
        "Material.003": "Brass",
        "Matte": "BlackIron",
    },
    "HouseholdObjects/soapdispenser/soapdispenser": {
        "Realistic glass with imperfections": ["glass", "aeb7ae40"],
        "metal with imperfections": "Chrome",
        "hose.001": ["plastic", "a89f8e"],
        "soap": ["glass", "8c7a45c8"],
    },
    "HouseholdObjects/c1/Plastic Toilet Brush/Plastic Toilet Brush": {
        "ToiletBrush Plastic 1": ["plastic", "b5ab97", {"metres": 0.3, "dirt": "drips", "dirt_metres": 0.4}],
        "ToiletBrush Plastic 2": "BlackPlastic",
    },
    "HouseholdObjects/c1/Shower corner/Shower corner": {
        "black nater": "BlackIron",
        "nerez dark": ["steel", "77736e", {"dirt": "drips"}],
        "sklo": ["shower_glass", "c6d1c9d8"],
    },

    # Kitchen
    "HouseholdObjects/c1/Neoclassic Kitchen E/Neoclassic Kitchen E": {
        "Kitchen_NeoClassic135_mdf": ["paint", "5f6750", {"dirt": "drips", "bumps": 1.2}],
        "Kitchen_NeoClassic135_Material #394": ["paint", "8d8069", {"dirt": "drips", "bumps": 1.2}],
        "Kitchen_NeoClassic135_Material #182": ["chrome", "8f877a"],
        "Kitchen_NeoClassic135_Material #393": ["steel", "8f8a81"],
        "Kitchen_NeoClassic135_Material #2146931020": ["keep", "b9b09d", {"dirt": "film", "dirt_metres": 1.2, "rough": 0.4}],
        "Worktop End#0": ["like", "Kitchen_NeoClassic135_Material #2146931020"],
        "Corner Cupboard#0": ["like", "Kitchen_NeoClassic135_mdf"],
        "Corner Plinth#0": ["like", "Kitchen_NeoClassic135_mdf"],
        "Material.009": ["glass", "aeb7ae22"],
        "Brass ": "Brass",
        "Material #148": "BlackPlastic",
        "Material #149": "BlackPlastic",
        "metalldecor.008": ["steel", "6a665f"],
        "lampgold.005": "Brass",
        "Material #82": "BlackPlastic",
        "Material #85": ["steel", "a39e95", {"dirt": "drips"}],
        "Material #104": "BlackPlastic",
        "Material #160": ["plastic", "26241f", {"rough": 0.3}],
        "Material #102": ["steel", "77726a"],
        "metall.001": "Steel",
        "chroome.003": "Chrome",
        "Material #177": "BlackPlastic",
        "Material #178": "BlackPlastic",
        "Material.010": "Steel",
        "mmetal01": ["steel", "4a4640"],
        "blachhoob01": ["iron", "2f2c2a"],
        "chorom01.012": "Chrome",
        "chorom01.013": "Chrome",
        "blackpplastc": "BlackPlastic",
    },
    "HouseholdObjects/c1/Dishwasher WDT540HAMZ/Dishwasher WDT540HAMZ": {
        "Whirlpool_WRF560SFHZ_Black_Matte": "BlackPlastic",
        "Whirlpool_Stain": ["steel", "a39e95", {"dirt": "drips"}],
        "Image Plane Reference_01_png#2": "BlackPlastic",
    },
    "HouseholdObjects/c1/Gorenje fridge freezer/Gorenje fridge freezer": {
        "metal_cobalt_rough": ["enamel", "c9c3b5", {"rough": 0.7, "metal": 0.2, "dirt": "film", "dirt_metres": 1.6}],
        "metal_(aluminium)_mat": "Steel",
        "metal_(aluminium)": "Steel",
        "plastic_simple": ["plastic", "8a8373"],
        "plastic_simple_black": "BlackPlastic",
        "rubber": "Rubber",
    },
    "HouseholdObjects/c1/Food Mixer/Food Mixer": {
        "principal color": ["enamel", "77824c", {"dirt": "grime", "dirt_metres": 0.5}],
        "plastic": ["plastic", "a89f8e"],
        "plastic 2": ["plastic", "46423c"],
        "chrome 1": "Chrome",
        "chrome 2": "Chrome",
        "Bowl": "Steel",
    },
    "HouseholdObjects/lofttable/lofttable": {
        "Metall": "BlackIron",
        "Wood": ["keep", "a09c95", {"dirt": "grime", "rough": 0.5}],
    },
    "HouseholdObjects/c1/Trash can/Trash can": {
        "6.002": ["keep", "8f8878", {"dirt": "grime", "dirt_metres": 0.6}],
    },

    # Laundry room, living room and under the stairs
    "HouseholdObjects/c1/Whirlpool ywet4027hw/Whirlpool ywet4027hw": {
        "Whirlpool ywet4027hw": ["enamel", "d9d3c3", {"dirt": "film", "dirt_metres": 1.3}],
        "Whirlpool ywet4027hw_03": "BlackPlastic",
        "Whirlpool ywet4027hw_04": "Chrome",
        "Whirlpool ywet4027hw_05": "Steel",
    },
    "HouseholdObjects/c1/PBR Wooden Planks/PBR Wooden Planks": {
        "Plank": ["keep", "a2998e", {"dirt": "grime"}],
    },
    "HouseholdObjects/c1/Wood and metal Shelf/Wood and metal Shelf": {
        "BlackPaintedMetal": "BlackIron",
        "MDF wood": ["keep", "a09c95", {"dirt": "grime"}],
    },
    "HouseholdObjects/c1/Food Storage Container(beans)/Food Storage Container(beans)": {
        "lid_Food Storage Container": "BlackPlastic",
        "glass_Food Storage Container": ["glass", "aeb7ae38"],
    },
    "HouseholdObjects/c1/Stack of folded towels (fixed bottom)/Stack of folded towels (fixed bottom)": {
        "Material.001": ["keep", "9a8f7d", {"dirt": "spills", "dirt_metres": 0.7}],
    },
    "HouseholdObjects/hangingcandlelight/hangingcandlelight": {
        "Glass Simple": ["glass", "aeb7ae38"],
    },
    "HouseholdObjects/sofa/sofa": {
        "Sofa Marlou Dantone home": ["keep", "b5a78d", {"dirt": "spills", "by_uv": true, "shine": 0.15}],
    },
    "HouseholdObjects/extinguisher/extinguisher": {
        "scale": 0.67,
        "Material.007": ["enamel", "7a241d", {"dirt": "rust", "dirt_metres": 0.35}],
        "Material.009": "Brass",
        "Material.008": "Steel",
        "Plastic": "BlackPlastic",
    },
    "HouseholdObjects/geometryshelf/geometryshelf": {
        "scale": 1.39,
        "Черный муар.003": "BlackIron",
        "Черный муар.004": "BlackIron",
        "Material.010": ["wood", "b98f63"],
        "Дуб Вотан.001": ["keep", "a09c95", {"dirt": "grime"}],
    },
    "HouseholdObjects/homeplant/homeplant": {
        "Material.013": ["enamel", "bdb4a1", {"metres": 0.4, "dirt": "grime", "dirt_metres": 0.4}],
        "Material.012": ["carpet", "4a3b30", {"metres": 0.3}],
    },
    "HouseholdObjects/homesign/homesign": {
        "scale": 1.37,
        "Black Plastic": "BlackPlastic",
    },
    "HouseholdObjects/storageshelf/storageshelf": {
        "Crom": "Chrome",
        "5555 Metal Branco": ["enamel", "bdb4a1", {"dirt": "grime"}],
        "55 Pés Pretos": "BlackPlastic",
        "555 Melamina Cerejeira Choco": ["keep", "9d9994", {"dirt": "grime"}],
        "Circle_003#0": ["paint", "b5ab97"],
    },
    "HouseholdObjects/c1/Wanek Recliner Sofa Armchair/Wanek Recliner Sofa Armchair": {
        "scale": 1.31,
        "Plastic": "BlackPlastic",
        "Plastic White": ["plastic", "a89f8e"],
        "Leather": ["keep", "b09a88", {"dirt": "grime", "dirt_metres": 1.3}],
    },
    "HouseholdObjects/c1/Polaroid Camera/Polaroid Camera": {
        "M_Gray": "BlackPlastic",
    },

    # Outside
    "HouseholdObjects/trashcan/trashcan": {
        "Beige metal": ["enamel", "a89a80", {"rough": 0.9, "bumps": 0.6, "dirt": "rust"}],
        "Beige metal 02": ["enamel", "a89a80", {"rough": 0.9, "bumps": 0.6, "dirt": "rust"}],
        "Black": "Rubber",
    },
    "HouseholdObjects/gardenhoe/gardenhoe": {
        "Steel": ["steel", "77706a", {"dirt": "rust", "dirt_metres": 0.5}],
    },
    "HouseholdObjects/playgroundequipment/playgroundequipment": {
        "Home&Rescue_Mat_01.003": ["paint", "a3935a", {"dirt": "weather"}],
        "Home&Rescue_Mat_01.002": ["paint", "52705a", {"dirt": "weather"}],
        "Home&Rescue_Mat_01": ["paint", "8f5752", {"dirt": "weather"}],
        "Point_001#3": ["paint", "a89f8e", {"dirt": "weather"}],
        "Home&Rescue_Mat_01.001": ["paint", "6c858d", {"dirt": "weather"}],
        "Home&Rescue_Mat_01.004": ["iron", "5c5853"],
        "Home&Rescue_Mat_01.005": ["paint", "475072", {"dirt": "weather"}],
        "Home&Rescue_Mat_01.006": ["paint", "a0987d", {"dirt": "weather"}],
        "Home&Rescue_Mat_01.007": ["paint", "a3935a", {"dirt": "weather"}],
        "Home&Rescue_Mat_01.008": ["iron", "7d7871"],
        "Home&Rescue_Mat_Chrome": ["steel", "8f8a81", {"dirt": "rust"}],
        "Home&Rescue_Mat_01.009": "Rubber",
    },

    # Windows
    "Windows/LargeWindow": {
        "PVC.001": "WindowFrame",
        "Plastic.001": "WindowFrame",
    },
    "Windows/MediumWindow": {
        "PVC": "WindowFrame",
        "Plastic": "WindowFrame",
    },
    "Windows/SmallSquareWindow": {
        "PVC": "WindowFrame",
        "Plastic": "WindowFrame",
    },
    "Windows/KitchenWindow": {
        "WindowFrame.002_BM_Custom_Material": "WindowFrame",
        "Window_material": "WindowFrame",
        "Sill_material": "WindowFrame",
        "Blind_plastic_material": ["cloth", "8f7f5c", {"metres": 0.3, "dirt": "drips"}],
        "Plastic_Handle_material": "Brass",
    },
    "Windows/LargeWindowWithBlinds": {
        "WindowFrame#0": "WindowFrame",
        "Window_material": "WindowFrame",
        "Sill_material": "WindowFrame",
        "Blind_plastic_material": ["cloth", "8f7f5c", {"metres": 0.3, "dirt": "drips"}],
        "Plastic_Handle_material": "Brass",
    },
    "Windows/LaundryRoomWindow": {
        "WindowFrame_002#0": "WindowFrame",
        "Window_material": "WindowFrame",
        "Plastic_Handle_material": "Brass",
    },
}

var shared: Dictionary = {}
var problems: int = 0

func _init():
    for key in SHARED:
        shared[key] = worn(SHARED[key], null, Vector3.ONE, 1)
        shared[key].resource_name = key
        ResourceSaver.save(shared[key], WORN + key + ".tres")
        shared[key].take_over_path(WORN + key + ".tres")

    var only: PackedStringArray = OS.get_cmdline_user_args()
    for object in OBJECTS:
        if only.is_empty() or Array(only).any(func(o): return object.containsn(o)):
            wear(object)

    print("done, ", problems, " problems")
    quit(1 if problems else 0)

func wear(object: String):
    var path: String = "res://Objects/%s.tscn" % object
    var uid: int = ResourceLoader.get_resource_uid(path)
    var root: Node = load(path).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
    var model: Node = load(path.replace(".tscn", ".scn")).instantiate() if FileAccess.file_exists(path.replace(".tscn", ".scn")) else null
    var table: Dictionary = OBJECTS[object]
    var made: Dictionary = {}
    var used: Dictionary = {}
    var flat: Array = []

    for mesh in meshes(root):
        for surface in mesh.mesh.get_surface_count():
            var own: Material = model_material(mesh, surface, root, model)
            var place: String = "%s#%d" % [mesh.name, surface]
            var key: String = place if place in table else own.resource_name if own else ""
            var bare: bool = own == null or (own is BaseMaterial3D and own.albedo_texture == null)
            if key not in table and "" in table and not bare:
                key = ""
            if key not in table:
                if bare:
                    flat.append("%s <%s>" % [place, key])
                continue

            used[key] = true
            var row = table[key]
            var size: Vector3 = scale_in(mesh, root) * table.get("scale", 1.0)
            if row is String and size.is_equal_approx(Vector3.ONE):
                mesh.set_surface_override_material(surface, shared[row])
                continue
            if row is String:
                row = SHARED[row]
            if row[0] == "like":
                own = named(root, row[1], model)
                row = table[row[1]].duplicate(true)
                row[2]["by_place"] = true

            var up: int = 2 if absf(basis_in(mesh, root).z.normalized().y) > 0.7 else 1
            var again: String = "%s %s %d %s" % [key, size.snapped(Vector3.ONE * 0.0001), up, own if key == "" else ""]
            if again not in made:
                made[again] = worn(row, own, size, up)
                made[again].resource_name = own.resource_name if key == "" else key.get_slice("#", 0).strip_edges()
            mesh.set_surface_override_material(surface, made[again])
            if mesh != root and mesh.owner != root:
                root.set_editable_instance(mesh.owner, true)

    for key in table:
        if key != "scale" and key not in used:
            printerr("%s has no surface %s" % [object, key])
            problems += 1

    var scene: PackedScene = PackedScene.new()
    scene.pack(root)
    ResourceSaver.save(scene, path)
    keep_uid(path, uid)
    root.free()
    if model:
        model.free()
    print("%s: %d materials, %d KB%s" % [object, made.size(), FileAccess.get_file_as_bytes(path).size() / 1024, ", still flat: " + ", ".join(flat) if flat else ""])

# A script can't save a scene's uid, only the editor can, so put it back in the first line
func keep_uid(path: String, uid: int):
    var text: String = FileAccess.get_file_as_string(path)
    var first: String = text.get_slice("\n", 0)
    if uid == ResourceUID.INVALID_ID or "uid=" in first:
        return

    var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    file.store_string(first.replace("]", " uid=\"%s\"]" % ResourceUID.id_to_text(uid)) + text.substr(first.length()))

func meshes(root: Node):
    var found: Array = root.find_children("*", "MeshInstance3D", true, false)
    if root is MeshInstance3D:
        found.push_front(root)
    return found.filter(func(m): return m.mesh != null)

func basis_in(node: Node3D, root: Node):
    var basis: Basis = node.basis
    while node != root:
        node = node.get_parent()
        basis = node.basis * basis
    return basis

# What the surface looked like before this script
func model_material(mesh: MeshInstance3D, surface: int, root: Node, model: Node):
    if model and model.has_node(root.get_path_to(mesh)):
        return model.get_node(root.get_path_to(mesh)).get_active_material(surface)
    return mesh.mesh.surface_get_material(surface)

# The object's material of that name
func named(root: Node, material: String, model: Node):
    for mesh in meshes(model if model else root):
        for surface in mesh.mesh.get_surface_count():
            if mesh.get_active_material(surface) and mesh.get_active_material(surface).resource_name == material:
                return mesh.get_active_material(surface)

func scale_in(node: Node3D, root: Node):
    return basis_in(node, root).get_scale().abs()

# own is the model's material, size turns the mesh's own units into metres, up is the mesh's axis that points up
func worn(row: Array, own: Material, size: Vector3, up: int):
    var look: Dictionary = LOOKS.get(row[0], {}).duplicate()
    if row.size() > 2:
        look.merge(row[2], true)

    var m: StandardMaterial3D = own.duplicate() if row[0] == "keep" else StandardMaterial3D.new()
    m.albedo_color = Color(row[1])

    if row[0] != "keep":
        if own is BaseMaterial3D:
            m.cull_mode = BaseMaterial3D.CULL_BACK if look.get("outside", false) else own.cull_mode
        if m.albedo_color.a < 1.0:
            m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        m.albedo_texture = load(look.get("albedo", HOUSE + look.from + "_albedo.jpg"))
        m.normal_enabled = true
        m.normal_texture = load(look.get("normal", HOUSE + look.from + "_normal.jpg"))
        m.normal_scale = look.bumps
        m.roughness_texture = load(WORN + "smudges.jpg" if look.get("smudges", false) else look.get("orm", HOUSE + look.from + "_orm.jpg"))
        m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
        m.metallic = look.get("metal", 0.0)
        m.uv1_triplanar = true
        m.uv1_triplanar_sharpness = 4.0
        m.uv1_scale = size / look.metres
    if "rough" in look:
        m.roughness = look.rough
    if "shine" in look:
        m.metallic_specular = look.shine
    if row[0] == "keep" and look.get("by_place", false):
        m.uv1_triplanar = true
        m.uv1_scale = size
    if row[0] == "keep" and "bumps" in look:
        m.normal_scale = look.bumps
    if look.get("matt", false):
        m.roughness_texture = null
    if look.get("unlit", false):
        m.emission_enabled = false

    if look.get("dirt", "") != "":
        m.detail_enabled = true
        m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX if look.get("pale", false) else BaseMaterial3D.BLEND_MODE_MUL
        m.detail_albedo = load(WORN + look.dirt + ".png")
        if look.get("by_uv", false):
            return m
        m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
        m.uv2_triplanar = true
        m.uv2_triplanar_sharpness = 4.0
        m.uv2_scale = size / look.get("dirt_metres", 1.0) * (Vector3(1, 1, -1) if up == 2 else Vector3.ONE)
    return m
