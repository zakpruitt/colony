class_name LamplighterPerches
extends RefCounted
## Where moths sit on a monster, and where they eat holes near its edge: pixels of its body and its
## heads, each on the part of the figure it belongs to, off its eyes. Read from a sheet once
## ([method learn]).

## The parts they sit on, those drawn later over those before; what swings or beats is left out.
const PARTS: Array[StringName] = [&"body", &"head", &"head_r", &"head_l", &"crown"]
## How many seats there are at most, how many of them on its edge, and how many pixels apart at
## least: a small body has fewer.
const SEATS: int = 11
const ON_EDGE: int = 8
const APART: float = 4.0
## How many holes there are. A big one lies where the body goes on for so many pixels to every side
## of it, so far apart at least; where there is no room for more of those they are little ones,
## and so far apart.
const HOLES: int = 5
const BIG: int = 2
const BIG_APART: float = 5.5
const LITTLE_APART: float = 2.0
## How far off its eyes a seat is at least, and a hole; and how high both are over its feet.
const SEAT_OFF_EYES: float = 1.5
const HOLE_OFF_EYES: float = 3.0
const OVER_FEET: float = 5.0

## What has been read, by the sheet.
static var _known: Dictionary[PixelSheet, LamplighterPerches] = {}

## The seats, the first the highest; and the holes, in the order they are eaten: the big ones, and
## how many those are, then the little ones. Where holes are eaten there are other seats, between
## them.
var seats := PackedVector2Array()
var holes := PackedVector2Array()
var big_holes: int = 0
var seats_by_holes := PackedVector2Array()

## The parts of this figure, what takes each to the world now, and the one each pixel is on.
var _parts: Array[LamplighterSpots] = []
var _placed: Array[Transform2D] = []
var _part_of: Dictionary[Vector2, int] = {}
var _eyes := PackedVector2Array()


## Reads the monster of [param sprite], if it is not known.
static func learn(sprite: CharacterSprite) -> void:
	if sprite != null and sprite.look.drawn_sheet != null:
		of(sprite.look.drawn_sheet)


## The places on the figure in [param sheet], read now if they are not known.
static func of(sheet: PixelSheet) -> LamplighterPerches:
	if _known.has(sheet):
		return _known[sheet]
	var read := LamplighterPerches.new()
	for key: StringName in PARTS:
		if sheet.has_part(key):
			var part := LamplighterSpots.new()
			part.part = NodePath("Mirror/Rig/%s" % key)
			for pixel: Vector2 in LamplighterSpots.pixels_of(sheet.part(key)):
				read._part_of[pixel] = read._parts.size()
			for eye: Vector2i in sheet.eyes(key):
				read._eyes.append(Vector2(eye))
			read._parts.append(part)
	read._placed.resize(read._parts.size())
	read._choose(sheet.pivot.y - OVER_FEET)
	_known[sheet] = read
	return read


## Where [param places] (its seats or its holes) are in the world as [param sprite] stands now,
## written into [param found].
func bring_to_world(
	sprite: CharacterSprite, places: PackedVector2Array, found: PackedVector2Array
) -> void:
	for index: int in _parts.size():
		_placed[index] = _parts[index].to_world(sprite)
	for index: int in places.size():
		var place: Vector2 = places[index]
		found[index] = LamplighterSpots.spot(_placed[_part_of[place]], place)


## Where the highest of its seats is in the world as [param sprite] stands now.
func top_of(sprite: CharacterSprite) -> Vector2:
	if seats.is_empty():
		return sprite.position
	var part: LamplighterSpots = _parts[_part_of[seats[0]]]
	return LamplighterSpots.spot(part.to_world(sprite), seats[0])


## Chooses its places among the pixels of its parts down to row [param lowest].
func _choose(lowest: float) -> void:
	var highest := Vector2.INF
	var edge := PackedVector2Array()
	var inside := PackedVector2Array()
	var rim := PackedVector2Array()
	for pixel: Vector2 in _part_of:
		highest = pixel if pixel.y < highest.y else highest
		if pixel.y > lowest or _by_an_eye(pixel, SEAT_OFF_EYES):
			continue
		if not _goes_on(pixel, 1):
			edge.append(pixel)
			continue
		inside.append(pixel)
		if _goes_on(pixel, BIG) and not _goes_on(pixel, BIG + 1):
			if not _by_an_eye(pixel, HOLE_OFF_EYES):
				rim.append(pixel)
	if highest == Vector2.INF:
		return
	seats.append(highest)
	_spread(seats, edge, ON_EDGE, APART)
	_spread(seats, inside, SEATS, APART)
	var taken := PackedVector2Array([highest])
	_spread(taken, rim, 1 + HOLES, BIG_APART)
	big_holes = taken.size() - 1
	_spread(taken, inside, 1 + HOLES, LITTLE_APART)
	_spread(taken, edge, 1 + HOLES, LITTLE_APART)
	holes = taken.slice(1)
	_spread(taken, edge, holes.size() + ON_EDGE, APART)
	_spread(taken, inside, holes.size() + SEATS, APART)
	seats_by_holes.append(highest)
	seats_by_holes.append_array(taken.slice(1 + holes.size()))


## True while the figure goes on [param by] pixels up and to both sides of [param pixel].
func _goes_on(pixel: Vector2, by: int) -> bool:
	return (
		_part_of.has(pixel + Vector2.UP * by)
		and _part_of.has(pixel + Vector2.LEFT * by)
		and _part_of.has(pixel + Vector2.RIGHT * by)
	)


## True for a [param pixel] nearer to an eye than [param off].
func _by_an_eye(pixel: Vector2, off: float) -> bool:
	for eye: Vector2 in _eyes:
		if pixel.distance_to(eye) < off:
			return true
	return false


## Adds to [param found] of [param among] until it has [param count], each the furthest from all it
## has and [param apart] pixels from them at least; fewer when there are no more.
static func _spread(
	found: PackedVector2Array, among: PackedVector2Array, count: int, apart: float
) -> void:
	var nearest := PackedFloat32Array()
	nearest.resize(among.size())
	nearest.fill(INF)
	for i: int in among.size():
		for had: Vector2 in found:
			nearest[i] = minf(nearest[i], among[i].distance_to(had))
	while found.size() < count:
		var best: int = 0
		for i: int in among.size():
			best = i if nearest[i] > nearest[best] else best
		if among.is_empty() or nearest[best] < apart:
			return
		found.append(among[best])
		for i: int in among.size():
			nearest[i] = minf(nearest[i], among[i].distance_to(among[best]))
