class_name LamplighterWeapons
extends LamplighterSpots
## Where light lies on what a hero holds: the lit pixels of its sheet's weapon, or of its arm where
## the weapon has next to none (a shell, a flute), from the top down. Read from a sheet once
## ([method learn]), so whoever is lit, in any skin and any pose, is lit on what it holds then.

const WEAPON: StringName = &"weapon"
const ARM: StringName = &"arm"
## Fewer lit pixels than these are next to none.
const FEWEST: int = 4
## The brightest channel of a lit pixel is this at least: a sheet's black and its grey are under it.
const LIT: float = 0.3
## How many flames stand on it, and how far from each other at least, in pixels.
const FLAMES: int = 4
const FLAMES_APART: float = 4.5

## What has been read, by the sheet.
static var _known: Dictionary[PixelSheet, LamplighterWeapons] = {}

## Its lit pixels, and where on them flames stand, the first the highest.
var lit := PackedVector2Array()
var flames := PackedVector2Array()
## The pixel it is held by: a weapon's own pivot, and of an arm the one furthest from its shoulder.
var hand: Vector2 = Vector2.ZERO


## Reads what the hero of [param sprite] holds in each of its poses, but what is known already.
static func learn(sprite: CharacterSprite) -> void:
	if sprite == null or sprite.look.drawn_sheet == null:
		return
	of(sprite.look.drawn_sheet)
	if sprite.look.pose.is_empty():
		var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(
			sprite.look.hero_class, sprite.look.drawn_sheet
		)
		for pose: StringName in poses:
			of(poses[pose])


## What is held in [param sheet], read now if it is not known.
static func of(sheet: PixelSheet) -> LamplighterWeapons:
	if _known.has(sheet):
		return _known[sheet]
	var read := LamplighterWeapons.new()
	for key: StringName in [WEAPON, ARM]:
		if sheet.has_part(key) and read.lit.size() < FEWEST:
			read.part = NodePath("Mirror/Rig/%s" % key)
			read.lit = pixels_of(sheet.part(key), LIT)
			read.hand = Vector2(sheet.part_pivot(key))
	if read.part == NodePath("Mirror/Rig/%s" % ARM):
		var shoulder: Vector2 = read.hand
		for pixel: Vector2 in pixels_of(sheet.part(ARM)):
			if pixel.distance_to(shoulder) > read.hand.distance_to(shoulder):
				read.hand = pixel
	for pixel: Vector2 in read.lit:
		var apart: bool = read.flames.size() < FLAMES
		for other: Vector2 in read.flames:
			apart = apart and pixel.distance_to(other) >= FLAMES_APART
		if apart:
			read.flames.append(pixel)
	_known[sheet] = read
	return read


## Where the hand is that holds it, in the world, as [param sprite] stands now.
func hand_of(sprite: CharacterSprite) -> Vector2:
	return spot(to_world(sprite), hand)
