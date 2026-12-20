class_name CampSpots
extends RefCounted
## Where each thing of the camp stands: sprite pixels right of the scene's middle (left is
## negative), on the ground line. Whatever comes to the camp adds its spot here and nowhere else.

const SPOTS: Dictionary[StringName, int] = {
	&"mouth": -176,
	&"kiln": -120,
	&"bedroll_left": -92,
	&"tent_left": -64,
	&"seat_0": -44,
	&"seat_1": -24,
	&"fire": 0,
	&"seat_2": 24,
	&"seat_3": 44,
	&"tent_right": 64,
	&"bedroll_right": 92,
	&"beacon": 140,
}


## Sprite pixels [param spot] stands right of the scene's middle; an unknown spot is an error
## and stands at the middle.
static func at(spot: StringName) -> int:
	if not SPOTS.has(spot):
		push_error("CampSpots: no spot called %s" % spot)
		return 0
	return SPOTS[spot]
