class_name CampSpots
extends RefCounted
## Where each thing of the camp stands: sprite pixels right of the fire (left is negative), on
## the ground line; at pan 0 the fire stands in the scene's middle. Whatever comes to the camp
## adds its spot here and nowhere else: each upgrade's thing at [code]thing_<upgrade id>[/code]
## ([CampThings]).
##
## A hero at camp stands at a [code]seat[/code], the first four at the fire and each of the others
## by the thing it faces ([constant FACES]). A seat's ground is as wide as the widest hero and what
## goes with it: 32 pixels, from 15 behind its feet to 16 before them. It is kept clear of the other
## seats, of whatever answers the mouse and of a keeper's tool at the end of its swing. Two whose
## backs are to each other stand further apart, as a ribbon trails further than that.

## Sprite pixels right of the fire the camp extends to. Whatever stands further right raises it.
const REACH: int = 666

const SPOTS: Dictionary[StringName, int] = {
	&"thing_deep_lore": -192,
	&"mouth": -176,
	&"thing_quick_march": -162,
	&"thing_stout_armor": -151,
	&"bedroll_left": -146,
	&"thing_fat_purse": -140,
	&"seat_4": -118,
	&"tent_left": -88,
	&"thing_colony_banner": -88,
	&"seat_0": -60,
	&"seat_1": -28,
	&"fire": 0,
	&"seat_2": 28,
	&"seat_3": 60,
	&"tent_right": 88,
	&"pet_0": 107,
	&"pet_1": 117,
	&"pet_2": 127,
	&"thing_provisions": 108,
	&"bedroll_right": 115,
	&"thing_colony_rampart": 117,
	&"thing_sharp_blades": 120,
	&"thing_foragers": 135,
	&"thing_field_medicine": 150,
	&"trader": 175,
	&"thing_trade_post": 187,
	&"seat_5": 216,
	&"beacon": 256,
	&"kiln": 306,
	&"seat_6": 360,
	&"trophy_0": 385,
	&"trophy_1": 401,
	&"trophy_2": 417,
	&"trophy_3": 433,
	&"apothecary": 469,
	&"board": 507,
	&"seat_7": 539,
	&"seat_8": 587,
	&"elder_tree": 630,
}

## What a hero at each seat faces.
const FACES: Dictionary[StringName, StringName] = {
	&"seat_0": &"fire",
	&"seat_1": &"fire",
	&"seat_2": &"fire",
	&"seat_3": &"fire",
	&"seat_4": &"tent_left",
	&"seat_5": &"thing_trade_post",
	&"seat_6": &"kiln",
	&"seat_7": &"board",
	&"seat_8": &"elder_tree",
}


## Sprite pixels [param spot] stands right of the scene's middle; an unknown spot is an error
## and stands at the middle.
static func at(spot: StringName) -> int:
	if not SPOTS.has(spot):
		push_error("CampSpots: no spot called %s" % spot)
		return 0
	return SPOTS[spot]


## Which way a hero at [param seat] faces: 1 to the right, -1 to the left.
static func facing(seat: StringName) -> int:
	return 1 if at(FACES[seat]) > at(seat) else -1
