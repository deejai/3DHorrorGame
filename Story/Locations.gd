extends RefCounted

class_name Locations

## Story positions, in the Game node's local space (same space as the House scene).
## Ground floor is y = 0, upstairs is y = 2.5. Props are dropped onto whatever
## surface is below them at runtime, so y only needs to be the right floor.
## Front of the house (front door, street) is +z; backyard is -z.
## Left side (laundry, kids' room, bathrooms) is -x; right side (living room,
## dining, master bedroom, office) is +x.
##
## TODO: replace these with Marker3D nodes in Game.tscn once someone can place
## them in the editor.

const UP := 2.5

# Outside / doors
const FRONT_YARD := Vector3(0.0, 0.0, 8.5)
const FRONT_DOOR_INSIDE := Vector3(1.5, 0.0, 3.8)
const KITCHEN_DOOR_INSIDE := Vector3(4.3, 0.0, -3.3)
const KITCHEN_DOOR_OUTSIDE := Vector3(5.8, 0.0, -3.6)

# Ground floor
const LIVING_ROOM := Vector3(2.2, 0.0, 2.2)
const DINING_TABLE := Vector3(2.7, 0.0, -3.84)
const FRIDGE_FRONT := Vector3(0.55, 0.0, -4.0)
const LAUNDRY_ROOM := Vector3(-3.6, 0.0, -1.4)
const OFFERING_BOX := Vector3(-4.65, 0.0, -1.3) # against the wall under the window, beside the photo
const OFFERING_BOX_YAW := 90.0
const LAUNDRY_SHELF := Vector3(-4.3, 0.0, -0.45)

# Upstairs
const UPSTAIRS_HALL := Vector3(-0.8, UP, -0.9)
const OUTSIDE_KIDS_DOOR := Vector3(-1.4, UP, -1.0)
const MASTER_BEDROOM := Vector3(2.4, UP, 2.6)
const MASTER_WARDROBE_FRONT := Vector3(1.0, UP, 4.1) # in plain view from inside the wardrobe
const MASTER_PICTURE := Vector3(2.95, UP, 4.55) # on the writing desk
const MASTER_POLAROID := Vector3(2.95, UP, 4.5) # on the writing desk
const KIDS_ROOM := Vector3(-2.6, UP, 1.6)
const KIDS_CRIB := Vector3(-2.27, UP, 0.35) # against the wall
const KIDS_HIDE := Vector3(-4.58, UP, 0.36) # against the outside wall, clear of the window
const KIDS_BED_POLAROID := Vector3(-2.4, UP, 3.1)
const OFFICE_DESK := Vector3(4.4, UP, -3.55) # beside the TV
const UPSTAIRS_BATHROOM := Vector3(-3.6, UP, -4.1) # the middle of the floor between the door, the sink and the tub
const BATHROOM_MIRROR := Vector3(-4.88, UP, -4.37) # on the wall above the sink
const BATHROOM_CABINET: Vector3 = Vector3(-3.5, UP, -4.7) # under the window, clear of the sink
const BATHROOM_BARRICADE: Vector3 = Vector3(-2.75, UP, -4.08) # against the door
const ATTIC_CORD := Vector3(-0.9, UP, -2.85) # the open end of the landing, clear of the doors

# Backyard (below the office window)
const BELOW_OFFICE_WINDOW := Vector3(3.2, 0.0, -6.2)
const PLAYGROUND := Vector3(0.2, 0.0, -8.4)
const PLAYGROUND_HIDE := Vector3(1.75, 0.0, -9.5) # the solid part of the playhouse

# The attic (Objects/Attic/Attic.tscn), far above the house and out of sight
const ATTIC_ORIGIN := Vector3(0.0, 40.0, 0.0)
