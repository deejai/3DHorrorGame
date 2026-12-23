# Prop builders

Scripts that build scenes out of simple shapes, and two for the furniture: `mend.gd` and `wear.gd` (see below).

- `makeprops.gd`: the props in `Objects/StoryProps` (crib, bear, mirrors, offering box, attic ladder and so on). The bedding of the crib
  goes beside the scene as `Crib*.res`. The view up through the hatch is a trick of its material, `AtticHole.gdshader`, on a flat face: the ceiling has no hole
- `makeattic.gd`: the attic in `Objects/Attic`. The grain in the wood pictures runs upright, so beams are built standing and then turned (`timber`)
- `makelights.py`: `Objects/House/Lights.tscn`, where the lamps, the moon and the reflection probes are (plain Python, no Godot)
- `makelamps.gd`: the lamps in `Objects/Lamps` (run `makelamps.tscn` as a scene, because `Lamp.gd` needs the autoloads)
- `makeyard.gd`: everything outside in `Objects/House/Yard.tscn` (ground, street, fence, trees, weeds, the houses around) and
  the street lamp (run `makeyard.tscn` as a scene). Positions are in the tables of each function; the meshes go to `Objects/House/Yard/`

Change a size or a colour, copy the script into the project (this folder is hidden from Godot), run it, and it
writes the scenes again. It overwrites changes made in the editor, so stop using it for a scene once somebody has
edited that scene by hand.

    godot --headless --path . --script res://makeattic.gd

`figure_edges.py` tidies the flat painted figures (Madeline, Christina) after `tools/flashback_art/cutout.py` made one: it takes away
the pale rim, and adds the clear border that `Placeholder.make_cutout` counts on. Always run it on a new figure.

## mend.gd: repairs to the furniture models

Some models came broken. Flat panels were lit as if they were round, with black corners and bands, because their
normals run smoothly over square edges. `mend.gd` rebuilds those meshes with the edges sharp, saves each as a small
`.res` beside the object and uses it in the `X.tscn`. It also moves what was in the wrong place: the oven, glasses and
dishwasher in the kitchen (with a cupboard and worktop to fill the gap), the boards on the laundry door, the shirt in
the closet. Run it the same way as `wear.gd`, and before it. Errors about `Main` and `Globals` are harmless: a script
run this way has no autoloads.

## wear.gd: old, used materials for the furniture

Most furniture came with flat colours. `wear.gd` gives the furniture, appliances, windows and playground worn wood,
paint, cloth, metal and plastic instead. It holds three tables:

- `LOOKS`: what a look is made of (which scan, how big, how rough, which dirt)
- `SHARED`: looks many objects use. Each is a file in `Materials/Worn/`, so changing that file changes all of them
- `OBJECTS`: object, then surface, then the look and its colour

It writes the materials into the small `X.tscn` as surface overrides. The models (`X.scn`, `.glb`) are not touched.
To tune one by hand, open the `X.tscn`, click the mesh and look under Surface Material Override. Running the script
again starts over from the table, so put changes worth keeping in the table too.

Copy `wear.gd` into the project, run it, and remove it again. Names after `--` limit it to those objects:

    godot --headless --path . --script res://wear.gd
    godot --headless --path . --script res://wear.gd -- fridge playground

It lists the surfaces it left flat. The dirt comes from `grime`, `drips`, `weather`, `rust`, `spills`, `film` and `dust` in `Materials/Worn/`,
which `wear_textures.py` makes out of the scans in `Textures/House/`. They sit in the material's Detail layer: swap the
picture there for other dirt, or turn Detail off for none. All of them darken (blend mode Mul) except `dust`, which lies on top (Mix). A mesh has to be textured by position (Triplanar), because
hardly any of these models have a usable UV map. UV1 Scale sets the size of the grain and UV2 Scale the size of the
dirt; a mesh inside a scaled node needs a matching scale, which the script works out.
