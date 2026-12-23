class_name AmbienceAir
extends RefCounted
## What hangs in each area's air, and what its ground throws up under a foot: a row for each look
## of earth in [constant TABLE], in [constant LabyrinthTiles.STRATA] order. The air is the dust of
## [AmbienceLevel], so there is as much of it in every area; a row says how it moves and shows.

## A row. COLOURS: the Deepglow names of it, one chosen for each mote. RISE: pixels a second it
## moves down (up, below nothing), least and most. DRIFT: the most it moves aside. MIST: pixels
## long a streak of it is, least and most, lying along the floor; none for specks. GROUND: the
## names of what a footfall throws up. LEAP: how high that goes, in pixels a second.
const COLOURS: StringName = &"colours"
const RISE: StringName = &"rise"
const DRIFT: StringName = &"drift"
const MIST: StringName = &"mist"
const GROUND: StringName = &"ground"
const LEAP: StringName = &"leap"

const TABLE: Array[Dictionary] = [
	# Mossy Hollow: spores, slowly up.
	{
		COLOURS: [&"mossy_hollow_flora", &"mossy_hollow_7", &"mossy_hollow_light_dim"],
		RISE: Vector2(-6.0, -1.5),
		DRIFT: 3.0,
		GROUND: [&"mossy_hollow_6", &"mossy_hollow_7", &"mossy_hollow_5"],
		LEAP: 24.0,
	},
	# Claypits: dust, always coming down.
	{
		COLOURS: [&"claypits_7", &"claypits_light_dim", &"claypits_6"],
		RISE: Vector2(3.0, 9.0),
		DRIFT: 1.5,
		GROUND: [&"claypits_7", &"claypits_6", &"claypits_light_dim"],
		LEAP: 34.0,
	},
	# Old Crypt: cold mist along the floor.
	{
		COLOURS: [&"old_crypt_6", &"old_crypt_7", &"old_crypt_6"],
		RISE: Vector2(-0.4, 0.2),
		DRIFT: 5.0,
		MIST: Vector2i(10, 22),
		GROUND: [&"old_crypt_6", &"old_crypt_light_dim"],
		LEAP: 18.0,
	},
	# Ember Deep: cold sparks, climbing.
	{
		COLOURS: [&"ember_deep_flora", &"ember_deep_light", &"ember_deep_6"],
		RISE: Vector2(-13.0, -5.0),
		DRIFT: 2.0,
		GROUND: [&"ember_deep_7", &"ember_deep_flora", &"ember_deep_6"],
		LEAP: 30.0,
	},
]
## How high over the floor mist lies, in pixels, and how much of the air is mist where there is
## any, one mote in so many being a speck.
const MIST_HIGH: Vector2 = Vector2(2.0, 11.0)
const MIST_BUT: int = 4
## Flecks a foot throws up as it comes down, how long one lasts and how fast it falls back.
const TREAD_FLECKS: int = 2
const TREAD_LIFE: Vector2 = Vector2(0.25, 0.5)
const TREAD_WEIGHT: float = 110.0


## Where the air of look [param band] is at home round a torch whose dust keeps to
## [param home]: mist, down to [param floor_px].
static func home_of(band: int, home: Rect2, floor_px: float) -> Rect2:
	if not TABLE[band].has(MIST):
		return home
	var longest: Vector2i = TABLE[band][MIST]
	var low: Rect2 = home.grow_side(SIDE_BOTTOM, floor_px - 2.0 - home.end.y)
	return low.grow_side(SIDE_RIGHT, -minf(longest.y, home.size.x * 0.5))


## Makes [param mote], just come up somewhere in [param home], a mote of look [param band]'s air.
static func fill(
	mote: AmbienceMote, band: int, home: Rect2, floor_px: float, rng: RandomNumberGenerator
) -> void:
	var row: Dictionary = TABLE[band]
	var rise: Vector2 = row[RISE]
	var drift: float = row[DRIFT]
	var names: Array = row[COLOURS]
	mote.colour = _one_of(names, rng)
	mote.velocity = Vector2(rng.randf_range(-drift, drift), rng.randf_range(rise.x, rise.y))
	if row.has(MIST) and rng.randi() % MIST_BUT != 0:
		var length: Vector2i = row[MIST]
		mote.wide = mini(rng.randi_range(length.x, length.y), int(home.size.x))
		mote.position.y = floor_px - rng.randf_range(MIST_HIGH.x, MIST_HIGH.y)
		mote.velocity.y = 0.0


## What a foot throws up behind it as it comes down at [param at] on the ground of look
## [param band], going [param heading] (1 right, -1 left).
static func trodden(
	band: int, at: Vector2, heading: int, rng: RandomNumberGenerator
) -> Array[AmbienceMote]:
	var flecks: Array[AmbienceMote] = []
	var names: Array = TABLE[band][GROUND]
	var leap: float = TABLE[band][LEAP]
	for i: int in TREAD_FLECKS:
		var life: float = rng.randf_range(TREAD_LIFE.x, TREAD_LIFE.y)
		var from := Vector2(at.x - heading * rng.randf_range(1.0, 5.0), at.y - 1.0)
		var fleck := AmbienceMote.new(&"fleck", from, life)
		fleck.origin.y = at.y
		fleck.colour = _one_of(names, rng)
		fleck.velocity = Vector2(
			-heading * rng.randf_range(3.0, 14.0), -rng.randf_range(leap * 0.5, leap)
		)
		fleck.weight = TREAD_WEIGHT
		flecks.append(fleck)
	return flecks


## The colour of one of [param names], Deepglow names, chosen by [param rng].
static func _one_of(names: Array, rng: RandomNumberGenerator) -> Color:
	var chosen: StringName = names[rng.randi() % names.size()]
	return Deepglow.colour(chosen)
