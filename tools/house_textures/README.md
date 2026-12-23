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
| patterns | our own wallpaper motifs: `damask.png` and `nursery.png`, made with `tools/flashback_art` (`jobs/wallpaper.json`) |

Poly Haven (polyhaven.com) and ambientCG (ambientcg.com) release their scans under CC0: free for any use, no credit needed.
