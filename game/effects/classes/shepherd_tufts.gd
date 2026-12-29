class_name ShepherdTufts
extends RefCounted
## Tufts of wool knocked loose: they fly out, are soon slowed by the air and sink, swaying, to the
## fight's floor, where they lie and blink out. Where each of them is follows from the age of its
## burst alone, so nothing is kept of them. Static functions only.

## The seconds the last of a burst is seen for, the least one is, and how long it blinks at its end.
const LAST: float = 1.7
const LEAST: float = 0.8
const BLINKS: float = 0.25
## How soon the air slows them, how fast they sink then, in pixels a second, and how far to either
## side and how fast they sway.
const DRAG: float = 6.0
const SINKS: float = 17.0
const SWAY: float = 1.6
const SWAYS: float = 4.5
## Those of a burst to one side go up to so far from straight that way, in radians, those of one all
## round so far from straight up, and the share of its speed the slowest has.
const SPREADS: float = 1.0
const SPREADS_UP: float = 2.1
## How far up from straight to its side one goes in the middle, in radians.
const TILTS: float = 0.35
const SLOWEST: float = 0.3
## The share of them that is of the hot colour.
const HOT: float = 0.4
## Until which age one is a clump, and until which a smaller one, before it is a fleck; and the rows
## of each: how far to the left of its place, how many over it, and how wide.
const CLUMPED: PackedFloat32Array = [0.1, 0.28]
const CLUMPS: Array[Array] = [
	[Vector3i(-1, -1, 2), Vector3i(-2, 0, 4), Vector3i(-1, 1, 3)],
	[Vector3i(0, -1, 2), Vector3i(-1, 0, 3)],
]


## A share from 0 to 1 that is always the same for [param index] of [param salt].
static func share(salt: int, index: int) -> float:
	return fposmod(sin(index * 12.9898 + (salt % 9973) * 0.7317) * 43758.5453, 1.0)


## Draws [param count] tufts on [param canvas] in [param worn] ([member ShepherdLook.paints]),
## [param since] seconds after they flew up from [param at], the fastest at [param speed] pixels a
## second: all round but straight down, or to the side of [param way] when it isn't 0. They fly from
## the edge of something [param half] its width and height about [param at]. None is there for more
## than [param most] seconds.
static func draw(
	canvas: DrawerCanvas,
	worn: PackedColorArray,
	at: Vector2,
	since: float,
	count: int,
	speed: float,
	salt: int,
	way: float = 0.0,
	half: Vector2 = Vector2.ZERO,
	most: float = LAST
) -> void:
	if since < 0.0 or since >= LAST:
		return
	var gone: float = (1.0 - exp(-DRAG * since)) / DRAG
	var low: float = canvas.floor_row() - 1.0
	for i: int in count:
		var life: float = lerpf(LEAST, LAST, share(salt, i * 4))
		if life > most:
			life = most * lerpf(0.6, 1.0, share(salt, i * 4))
		if since >= life or (since > life - BLINKS and DrawerMath.blinked(since)):
			continue
		var turn: float = share(salt, i * 4 + 1)
		var angle: float = SPREADS_UP * (turn * 2.0 - 1.0) - PI * 0.5
		if way != 0.0:
			angle = SPREADS * (turn * 2.0 - 1.0) - TILTS
			angle = angle if way > 0.0 else PI - angle
		var out: Vector2 = Vector2.from_angle(angle)
		var flung: Vector2 = out * speed * lerpf(SLOWEST, 1.0, share(salt, i * 4 + 2))
		var swayed: float = SWAY * sin(since * SWAYS + turn * TAU) * minf(since * 2.0, 1.0)
		var place: Vector2 = at + out * half + flung * gone + Vector2(swayed, SINKS * since)
		place.y = minf(place.y, low)
		var colour: Color = worn[3] if share(salt, i * 4 + 3) < HOT else worn[2]
		var clumped: int = CLUMPED.bsearch(since, false)
		if clumped == CLUMPED.size():
			one(canvas, place, colour, i)
			continue
		var spot := Vector2i(place.round())
		for row: Vector3i in CLUMPS[clumped]:
			canvas.px_rect(Rect2i(spot.x + row.x, spot.y + row.y, row.z, 1), colour)


## One tuft at [param at] in [param colour]: a fleck two pixels wide with a third over one end of
## it, or a single pixel for one in three, by [param index].
static func one(canvas: DrawerCanvas, at: Vector2, colour: Color, index: int) -> void:
	var spot := Vector2i(at.round())
	if index % 3 == 2:
		canvas.px_rect(Rect2i(spot, Vector2i.ONE), colour)
		return
	canvas.px_rect(Rect2i(spot, Vector2i(2, 1)), colour)
	canvas.px_rect(Rect2i(spot + Vector2i(index % 2 * 2 - 1, -1), Vector2i.ONE), colour)
