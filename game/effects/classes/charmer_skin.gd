class_name CharmerSkin
extends RefCounted
## The skin that the Charmer has slipped out of: the outline of its figure, standing by itself, with
## two holes where its eyes were. It leans from a blow, sinks as it falls in, and goes to pieces a
## pixel at a time.
##
## Its pixels are worked out once a sheet, as the looks are dressed ([method cut_from]), so painting
## one in a fight makes nothing. Places are from the middle of the row its feet are on, facing
## right.

## What a pixel of it is painted in.
enum Kind { EDGE, LIT, INSIDE, HOLE }

## The parts of the figure it goes round: what it holds in its hand stays there.
const PARTS: Array[StringName] = [&"body", &"head", &"arm"]
const HEAD: StringName = &"head"
## Every so many pixels along its rows and its columns one of its edge is lit; and how much of its
## inside shows, and of its face.
const LIT_EVERY: int = 3
const INSIDE_SHOWN: float = 0.16
const FACE_SHOWN: float = 0.55
## How far to each side of an eye, and over and under it, its face goes; and the hole where the
## eye was, from its nose out and from its brow down.
const FACE: Vector2i = Vector2i(3, 3)
const HOLE := Rect2i(0, -1, 2, 3)
## How low it is as it has fallen in, how much wider, and how much of it there still is then.
const SUNK: float = 0.22
const SPREAD: float = 0.25
const LEFT: float = 0.45
## A thin one: of so many pixels along its edge so many are lit, and so many go by in a second.
const THIN_EVERY: int = 6
const THIN_LIT: int = 2
const CRAWLS: float = 8.0

## Where its feet are, in the world's pixels, which way it faces (1 right, -1 left) and how far it
## leans that way, in radians.
var feet: Vector2 = Vector2.ZERO
var facing: float = 1.0
var lean: float = 0.0
## How much of it is there yet, from the top down, how far it has fallen in, and how much of it has
## gone, each from 0 to 1.
var there: float = 1.0
var sunk: float = 0.0
var gone: float = 0.0
## The seconds a thin one, no more than its edge and a pixel wider all round, has been there; below
## 0 for a whole one.
var thin: float = -1.0

## Its pixels: where each is, what it is painted in, and how much of the rest is gone when it goes.
var _at: PackedVector2Array = []
var _kinds: PackedByteArray = []
var _holds: PackedFloat32Array = []
## The first of them that is on its edge: those come last, over the others.
var _edge_from: int = -1
var _tall: float = 1.0
var _ink := CharmerInk.new()


## Cuts it from the figure that [param sheet] composes at rest.
func cut_from(sheet: PixelSheet) -> void:
	_at.clear()
	_kinds.clear()
	_holds.clear()
	_edge_from = -1
	_tall = 1.0
	var solid: Dictionary[Vector2i, bool] = {}
	for part: StringName in PARTS:
		if not sheet.has_part(part):
			continue
		var region: AtlasTexture = sheet.part(part)
		var image: Image = SpriteBounds.image_of(region.atlas)
		if image == null:
			return
		var corner := Vector2i(region.region.position)
		for y: int in sheet.size.y:
			for x: int in sheet.size.x:
				if image.get_pixel(corner.x + x, corner.y + y).a >= 0.5:
					solid[Vector2i(x, y)] = true
	var eyes: Array[Vector2i] = sheet.eyes(HEAD)
	for inside: bool in [true, false]:
		for spot: Vector2i in solid:
			var kind: int = _kind_of(spot, solid, eyes)
			if kind < 0 or (kind > Kind.LIT) != inside:
				continue
			if not inside and _edge_from < 0:
				_edge_from = _at.size()
			_at.append(Vector2(spot - sheet.pivot))
			_kinds.append(kind)
			_holds.append(_noise(spot))
			_tall = maxf(_tall, sheet.pivot.y - spot.y)


## Has it stand whole and upright at [param at], facing [param way].
func stand(at: Vector2, way: float) -> void:
	feet = at.round()
	facing = way
	lean = 0.0
	there = 1.0
	sunk = 0.0
	gone = 0.0
	thin = -1.0


## A pixel of its edge, the [param index]th there is whatever the number, in the world's pixels.
func on_edge(index: int) -> Vector2:
	if _edge_from < 0:
		return feet
	var spot: Vector2 = _at[_edge_from + posmod(index, _at.size() - _edge_from)]
	return feet + Vector2(spot.x * facing, spot.y - 1.0)


## Paints it on [param canvas] in [param worn]'s colours.
func paint(canvas: DrawerCanvas, worn: DeepglowTone) -> void:
	_ink.clear()
	var down: float = _tall * there
	var tilt: float = sin(lean)
	var high: float = lerpf(1.0, SUNK, sunk * sunk)
	var wide: float = facing * (1.0 + SPREAD * sunk)
	var crawled: int = floori(maxf(thin, 0.0) * CRAWLS)
	var holds: float = maxf(gone, sunk * (1.0 - LEFT))
	for i: int in _at.size():
		var spot: Vector2 = _at[i]
		var from_top: float = spot.y + _tall
		if _holds[i] < holds or (there < 1.0 and from_top > down):
			continue
		var kind: int = _kinds[i]
		if thin >= 0.0:
			if kind > Kind.LIT:
				continue
			var lit: bool = posmod(int(spot.x - spot.y) + crawled, THIN_EVERY) < THIN_LIT
			kind = Kind.EDGE if lit else Kind.INSIDE
			spot += Vector2(signf(spot.x), -1.0)
		var colour: Color = worn.colour
		if kind == Kind.HOLE:
			colour = canvas.dark
		elif kind == Kind.INSIDE:
			colour = worn.dim
		elif kind == Kind.LIT or (there < 1.0 and from_top > down - 2.0):
			colour = worn.hot
		var x: float = roundf((spot.x - spot.y * tilt) * wide)
		_ink.put(feet + Vector2(x, roundf(spot.y * high) - 1.0), colour)
	_ink.draw_on(canvas)


## What the pixel at [param spot] is painted in, or -1 for one that does not show.
static func _kind_of(
	spot: Vector2i, solid: Dictionary[Vector2i, bool], eyes: Array[Vector2i]
) -> int:
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not solid.has(spot + way):
			return Kind.LIT if (spot.x + spot.y) % LIT_EVERY == 0 else Kind.EDGE
	var face: bool = false
	for i: int in eyes.size():
		var from: Vector2i = spot - eyes[i]
		var out := Vector2i(from.x if i > 0 else -from.x, from.y)
		if HOLE.has_point(out):
			return Kind.HOLE
		var off: Vector2i = from.abs()
		face = face or (off.x <= FACE.x and off.y <= FACE.y and off != FACE)
	var shown: float = HeroCompanion.dither(spot.x, spot.y)
	if face:
		return Kind.INSIDE if shown < FACE_SHOWN else -1
	return Kind.INSIDE if shown < INSIDE_SHOWN else -1


## A steady share from 0 to 1 for the pixel at [param spot], close to its neighbours'.
static func _noise(spot: Vector2i) -> float:
	var clump := Vector2i(spot.x / 2, spot.y / 3)
	var coarse: float = float(hash(clump) % 1000) / 1000.0
	var fine: float = float(hash(spot) % 1000) / 1000.0
	return clampf(0.05 + 0.7 * coarse + 0.25 * fine, 0.0, 1.0)
