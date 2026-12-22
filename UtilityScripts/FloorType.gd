extends RefCounted

class_name FloorType

# What the floor is made of, for footsteps. Positions are local to the Game node.

enum {WOOD, TILE, CARPET, DIRT}

const UPSTAIRS: float = 2.4
const ATTIC: float = 10.0

static func at(place: Vector3):
    if place.y > ATTIC:
        return WOOD

    if absf(place.x) > 5.2 or absf(place.z) > 4.9:
        return DIRT

    var on_stairs: bool = place.x > -1.8 and place.x < -0.3 and place.z > -0.8 and place.z < 3.3
    if on_stairs:
        return WOOD

    if place.y > UPSTAIRS:
        var in_bathroom: bool = place.x < -2.2 and place.z < -1.75
        return TILE if in_bathroom else CARPET

    var in_kitchen: bool = place.z < -2.2
    var in_downstairs_bathroom: bool = place.x < -1.8 and place.z > -0.3 and place.z < 3.3
    return TILE if in_kitchen or in_downstairs_bathroom else WOOD
