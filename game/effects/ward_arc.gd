class_name WardArc
extends RefCounted
## The shape of a shield's ward over a body ([StatusMarks]): the upper half of an ellipse, one
## pixel thick, [constant SIDE] pixels wider than the body each side and reaching [constant OVER]
## pixels over its head, its two ends at the body's middle height. Each shape is worked out once for
## a body's size and kept, with the rectangles that make it whole, worn and thin and a white
## picture of each, so a frame draws only one picture.

## How the ward is drawn as its shield is used: above two thirds left, above a third, below.
enum Step { WHOLE, WORN, THIN }

## Pixels past the body each side, and over its head.
const SIDE: int = 3
const OVER: int = 3
## Worn, the arc is dashes (pixels on, pixels off); thin, dots.
const DASH: Vector2i = Vector2i(3, 2)
const DOT: Vector2i = Vector2i(1, 3)

## How many times a shape has been asked for, made or kept (the tests count it).
static var asks: int = 0
static var _made: Dictionary[Vector2i, WardArc] = {}

## The arc's pixels in order from its left end over the top to its right end, from the corner
## [constant SIDE] left of and [constant OVER] over the body's.
var points: PackedVector2Array
## Per [enum Step], the rectangles that paint it, from the same corner.
var _runs: Array[Array] = []
var _textures: Array[Texture2D] = [null, null, null]


## The ward over a body of [param size] pixels.
static func of(size: Vector2i) -> WardArc:
	asks += 1
	if not _made.has(size):
		_made[size] = WardArc.new(size)
	return _made[size]


func _init(size: Vector2i = Vector2i.ZERO) -> void:
	points = _trace(size.x + 2 * SIDE, OVER + floori(size.y / 2.0))
	_runs = [_runs_of(Vector2i(1, 0)), _runs_of(DASH), _runs_of(DOT)]


## The rectangles that paint the arc at [param step] ([enum Step]): kept, not made.
func runs(step: int) -> Array:
	return _runs[step]


## The arc at [param step] ([enum Step]) as one white picture, to be drawn tinted from the corner:
## one draw a frame in place of one a run. Made the first time it is asked for.
func texture(step: int) -> Texture2D:
	if _textures[step] == null:
		var size := Vector2i(1, 1)
		for at: Vector2 in points:
			size = Vector2i(maxi(size.x, int(at.x) + 1), maxi(size.y, int(at.y) + 1))
		var picture: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		for run: Rect2 in _runs[step]:
			picture.fill_rect(Rect2i(run), Color.WHITE)
		_textures[step] = ImageTexture.create_from_image(picture)
	return _textures[step]


## The arc's pixel [param share] (0 to 1) of the way from its left end to its right.
func at_share(share: float) -> Vector2:
	return points[clampi(floori(share * points.size()), 0, points.size() - 1)]


## The pixels of the upper half of an ellipse [param width] wide whose ends are [param middle]
## rows under its top, each touching the next, with no pixel where the curve turns a corner that
## its two neighbours already make.
static func _trace(width: int, middle: int) -> PackedVector2Array:
	var across: float = (width - 1) / 2.0
	var high: float = float(middle)
	var steps: int = 8 * (width + middle)
	var traced := PackedVector2Array()
	for i: int in steps + 1:
		var angle: float = PI * (1.0 - float(i) / steps)
		var at := Vector2(roundf(across + across * cos(angle)), roundf(high - high * sin(angle)))
		if traced.is_empty() or traced[traced.size() - 1] != at:
			traced.append(at)
	var thin := PackedVector2Array()
	for i: int in traced.size():
		if not thin.is_empty() and i < traced.size() - 1:
			var gap: Vector2 = traced[i + 1] - thin[thin.size() - 1]
			if absf(gap.x) <= 1.0 and absf(gap.y) <= 1.0:
				continue
		thin.append(traced[i])
	return thin


## The rectangles that paint the arc's pixels [param pattern].x on and [param pattern].y off
## along it (all on when off is 0): neighbours in a row or a column joined into one.
func _runs_of(pattern: Vector2i) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var run := Rect2i()
	var period: int = pattern.x + pattern.y
	for i: int in points.size():
		if pattern.y > 0 and i % period >= pattern.x:
			if run.size != Vector2i.ZERO:
				found.append(Rect2(run))
			run = Rect2i()
			continue
		var at := Vector2i(points[i])
		if run.size == Vector2i.ZERO:
			run = Rect2i(at, Vector2i.ONE)
		elif run.size.y == 1 and at.y == run.position.y and at.x == run.end.x:
			run.size.x += 1
		elif run.size.x == 1 and at.x == run.position.x and at.y in [run.position.y - 1, run.end.y]:
			run = run.merge(Rect2i(at, Vector2i.ONE))
		else:
			found.append(Rect2(run))
			run = Rect2i(at, Vector2i.ONE)
	if run.size != Vector2i.ZERO:
		found.append(Rect2(run))
	return found
