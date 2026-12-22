class_name CampSpots
extends RefCounted
## Where each thing of the camp stands: sprite pixels right of the fire (left is negative), on
## the ground line; at pan 0 the fire stands in the scene's middle. Whatever comes to the camp
## adds its spot here and nowhere else: each upgrade's thing at [code]thing_<upgrade id>[/code]
## ([CampThings]).

## Sprite pixels right of the fire the camp extends to. Whatever stands further right raises it.
const REACH: int = 440

const SPOTS: Dictionary[StringName, int] = {
	&"thing_deep_lore": -192,
	&"mouth": -176,
	&"thing_quick_march": -162,
	&"thing_drill_yard": -150,
	&"kiln": -120,
	&"bedroll_left": -92,
	&"thing_stout_armor": -90,
	&"thing_fat_purse": -79,
	&"tent_left": -64,
	&"thing_colony_banner": -64,
	&"seat_0": -44,
	&"seat_1": -24,
	&"fire": 0,
	&"seat_2": 24,
	&"seat_3": 44,
	&"pet_0": 84,
	&"pet_1": 94,
	&"pet_2": 104,
	&"tent_right": 64,
	&"thing_provisions": 85,
	&"bedroll_right": 92,
	&"thing_colony_rampart": 94,
	&"thing_sharp_blades": 97,
	&"thing_foragers": 112,
	&"beacon": 140,
	&"thing_field_medicine": 167,
	&"trader": 176,
	&"thing_trade_post": 187,
	&"trophy_0": 210,
	&"trophy_1": 226,
	&"trophy_2": 242,
	&"trophy_3": 258,
	&"apothecary": 300,
	&"board": 340,
	&"elder_tree": 404,
}


## Sprite pixels [param spot] stands right of the scene's middle; an unknown spot is an error
## and stands at the middle.
static func at(spot: StringName) -> int:
	if not SPOTS.has(spot):
		push_error("CampSpots: no spot called %s" % spot)
		return 0
	return SPOTS[spot]
