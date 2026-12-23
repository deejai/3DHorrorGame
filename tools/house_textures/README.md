# House textures

`build.py` makes everything in `Textures/House/`: it downloads public-domain (CC0) scans, makes neutral versions
that take on any colour, and stacks the six wall coverings into one picture for `Shaders/House/Walls.gdshader`.

    python3 build.py <folder for the downloads>

| In the game | Scan |
|---|---|
| walls, layer 0 to 5 | Poly Haven `decrepit_wallpaper`, `peeling_painted_wall`, `painted_plaster_wall`, `worn_mossy_plasterwall`, ambientCG `Tiles133A`, Poly Haven `dark_paneled_wood` |
| ceiling, floorboards, checkered, dirty_tiles, mosaic | Poly Haven `ceiling_interior`, `old_wooden_floor_02`, ambientCG `Tiles074`, Poly Haven `worn_tile_floor`, `rounded_square_tiled_wall` |
| wood, cloth, leather, velvet, carpet, painted, metal, peeling_wood | Poly Haven `wood_table_worn`, `rough_linen`, `brown_leather`, `velour_velvet`, `dirty_carpet`, `painted_plaster_wall`, ambientCG `Metal009`, Poly Haven `wood_peeling_paint_weathered` |
| stains | ambientCG `Wallpaper002C` |
| siding | Poly Haven `blue_painted_planks`, sawn into 24 rows of boards in a new order, some of them bleached |
| roof, concrete, asphalt, bark | Poly Haven `grey_roof_01`, `cracked_concrete_02`, `asphalt_02`, `jolcham_oak_bark_01` |
| leaves, lawn, mud (the ground outside) | Poly Haven `forest_leaves_03`, `leafy_grass`, `mud_forest` |
| plants.png | cut out of the Poly Haven models `grass_medium_01`, `nettle_plant` (both in their dry version) and `weed_plant_02` |
| oak.png | twigs drawn by the script, with leaves from the Poly Haven model `shrub_04`; the Spanish moss is drawn by the script |
| patterns | our own wallpaper motifs: `damask.png` and `nursery.png`, made with `tools/flashback_art` (`jobs/wallpaper.json`) |

Poly Haven (polyhaven.com) and ambientCG (ambientcg.com) release their scans under CC0: free for any use, no credit needed.

`props.py` draws the pictures in `Textures/` that belong to one thing: `attic_beam_normal` and `attic_planks_normal` (bumps made from
the light and dark of the two wood pictures), `attic_chalk` (the circle, broken where the floorboards under it have gaps, so it only fits
where it lies now), `attic_window` (the moon behind a dirty pane) and `crib_quilt` with its bumps. It uses no downloads.

    python3 props.py
