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
## Those of a burst to one side go up to so far from straight that way, in radians, and the share of
## its speed the slowest has.
const SPREADS: float = 1.0
const SLOWEST: float = 0.3
## How many in ten are of the hot colour.
const HOT: float = 0.4


## A share from 0 to 1 that is always the same for [param index] of [param salt].
static func share(salt: int, index: int) -> float:
	return fposmod(sin(index * 12.9898 + (salt % 9973) * 0.7317) * 43758.5453, 1.0)


## Draws [param count] tufts on [param canvas] in [param worn] ([member ShepherdLook.paints]),
## [param since] seconds after they flew up from [param at], the fastest at [param speed] pixels a
## second: all round, or to the side of [param way] when it isn't 0.
static func draw(
	canvas: DrawerCanvas,
	worn: PackedColorArray,
	at: Vector2,
	since: float,
	count: int,
	speed: float,
	salt: int,
	way: float = 0.0
) -> void:
	if since < 0.0 or since >= LAST:
		return
	var gone: float = (1.0 - exp(-DRAG * since)) / DRAG
	var low: float = canvas.floor_row() - 1.0
	for i: int in count:
		var life: float = lerpf(LEAST, LAST, share(salt, i * 4))
		if since >= life or (since > life - BLINKS and DrawerMath.blinked(since)):
			continue
		var turn: float = share(salt, i * 4 + 1)
		var angle: float = TAU * turn
		if way != 0.0:
			angle = (0.0 if way > 0.0 else PI) + SPREADS * (turn * 2.0 - 1.0)
		var flung: Vector2 = Vector2.from_angle(angle) * speed
		flung *= lerpf(SLOWEST, 1.0, share(salt, i * 4 + 2))
		var swayed: float = SWAY * sin(since * SWAYS + turn * TAU) * minf(since * 2.0, 1.0)
		var place := Vector2(at.x + flung.x * gone + swayed, at.y + flung.y * gone + SINKS * since)
		place.y = minf(place.y, low)
		var hot: bool = share(salt, i * 4 + 3) < HOT
		one(canvas, place, worn[3] if hot else worn[2], i)


## One tuft at [param at] in [param colour]: a fleck two pixels wide with a third over one end of
## it, or a single pixel for one in three, by [param index].
static func one(canvas: DrawerCanvas, at: Vector2, colour: Color, index: int) -> void:
	var spot := Vector2i(at.round())
	if index % 3 == 2:
		canvas.px_rect(Rect2i(spot, Vector2i.ONE), colour)
		return
	canvas.px_rect(Rect2i(spot, Vector2i(2, 1)), colour)
	canvas.px_rect(Rect2i(spot + Vector2i(index % 2 * 2 - 1, -1), Vector2i.ONE), colour)
