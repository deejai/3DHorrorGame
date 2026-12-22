# Prop builders

Two scripts that build scenes out of simple shapes:

- `makeprops.gd`: the props in `Objects/StoryProps` (crib, bear, mirrors, offering box and so on)
- `makeattic.gd`: the attic in `Objects/Attic`

Change a size or a colour, copy the script into the project (this folder is hidden from Godot), run it, and it
writes the scenes again. It overwrites changes made in the editor, so stop using it for a scene once somebody has
edited that scene by hand.

    godot --headless --path . --script res://makeattic.gd
