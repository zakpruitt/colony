class_name ShellbackSpiral
extends RefCounted
## A spiral of light that unwinds out of the Shellback's shell as that gives back what it has kept.
## It widens and turns as it goes: the end of its arm is at whoever stands furthest as the blow
## lands, and from then on it comes apart into points and is gone.
##
## It is worked out from the seconds since it set out alone, so it is where it should be whatever
## the frames are. Places are pixels.


## The arm of a spiral as its blow lands, one pixel long and as high as wide: a table made once, of
## which each spiral takes as many points as it is big enough for, all as far apart.
class Arm:
	extends RefCounted
	## How far it goes round, in radians.
	var winds: float
	## [constant MOST] points and one, from its middle to its end.
	var points := PackedVector2Array()

	func _init(goes_round: float) -> void:
		winds = goes_round
		for i: int in MOST + 1:
			var out: float = sqrt(float(i) / MOST)
			points.append(Vector2.from_angle(winds * (out - 1.0)) * out)


## From its middle to the end of its arm as it sets out.
const FROM: float = 8.0
## The shares of the way out along its arm from which on it is there, is hot, and is white.
const OPEN: float = 0.18
const HOT_FROM: float = 0.45
const WHITE_FROM: float = 0.8
## The pixels from one of its points to the next as the blow lands, and how many of them it is
## painted from at most.
const SPACING: float = 1.2
const MOST: int = 1200

var arm: Arm
var middle: Vector2 = Vector2.ZERO
## 1 for the right, -1 for the left: where the end of its arm is as the blow lands.
var facing: float = 1.0
## 1 for one that comes up at them from the floor, -1 for one that comes down on them.
var way: float = 1.0
## How far off the one that stands furthest is.
var far: float = 100.0
## When the blow lands, and how long it is seen.
var lands: float = 0.3
var life: float = 0.75
## How fast it turns, in radians a second, and how much of its width its height is.
var turns: float = 9.0
var flat: float = 0.72
## True for one that is white and twice as thick all along.
var white: bool = false


## From its middle to the end of its arm, [param since] seconds after it set out.
func reach(since: float) -> float:
	var landed: float = DrawerMath.ease_out(lands / life)
	return FROM + (far - FROM) * DrawerMath.ease_out(since / life) / landed


## Paints it on [param canvas] in [param worn]'s colours, [param since] seconds after it set out;
## nothing before that, once its time is over, and on the floor or under it.
func paint(canvas: DrawerCanvas, worn: DeepglowTone, since: float) -> void:
	if since < 0.0 or since >= life:
		return
	var turned: Vector2 = Vector2.from_angle(-turns * (since - lands))
	var out: Vector2 = Vector2(facing, way * flat) * reach(since)
	var placed := Transform2D(turned * out, Vector2(-turned.y, turned.x) * out, middle)
	var gone: float = pow(clampf((since - lands) / (life - lands), 0.0, 1.0), 2.0)
	var count: int = mini(roundi(arm.winds * far * 0.5 / SPACING), MOST)
	var first: int = _nth(count, OPEN)
	var hot: int = first if white else _nth(count, HOT_FROM)
	var whitens: int = first if white else _nth(count, WHITE_FROM)
	_paint_part(canvas, placed, Vector3i(first, hot, count), worn.colour, gone)
	_paint_part(canvas, placed, Vector3i(hot, whitens, count), worn.hot, gone)
	_paint_part(canvas, placed, Vector3i(whitens, count + 1, count), Color.WHITE, gone)


## Paints the points of its arm from the first number of [param span] up to the second, of as many
## as the third, where [param placed] has them, in [param colour]: those side by side in a row in
## one stroke, and without the share of them that is [param gone].
func _paint_part(
	canvas: DrawerCanvas, placed: Transform2D, span: Vector3i, colour: Color, gone: float
) -> void:
	var points: PackedVector2Array = arm.points
	var step: float = float(MOST) / span.z
	var under: int = roundi(canvas.floor_row())
	var thick: int = 2 if white else 1
	var run := Rect2i()
	for i: int in range(span.x, span.y):
		var spot := Vector2i((placed * points[roundi(i * step)]).round())
		if spot.y + thick > under or (gone > 0.0 and HeroCompanion.dither(spot.x, spot.y) < gone):
			continue
		if spot.y == run.position.y and spot.x >= run.position.x - 1 and spot.x <= run.end.x:
			var last: int = maxi(run.end.x, spot.x + thick)
			run.position.x = mini(run.position.x, spot.x)
			run.size.x = last - run.position.x
			continue
		canvas.px_rect(run, colour)
		run = Rect2i(spot, Vector2i(thick, thick))
	canvas.px_rect(run, colour)


## The first of [param count] points of an arm that is [param out] of the way out along it.
static func _nth(count: int, out: float) -> int:
	return ceili(count * out * out)
