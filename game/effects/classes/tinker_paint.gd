class_name TinkerPaint
extends RefCounted
## The Tinker's shapes, painted for a [ClassDrawer] in whole pixels and as rectangles: a line as
## runs (one rectangle a row, or a column, it keeps to), a square's outline or its corners alone,
## corner brackets round a box, a one or a zero, a jagged spark standing on the floor and a
## jagged arc between two points. A one is five pixels tall and a zero three by five: drawn, never
## a letter of a font. Nothing here keeps state; what jitters is worked out from a key by
## [method noise], so a shape is the same each frame its key is.

## The most points a jagged arc is drawn through.
const MOST_POINTS: int = 12


## A line from [param from] to [param to], [param thick] pixels across, in runs of rectangles.
static func line(d: ClassDrawer, from: Vector2, to: Vector2, colour: Color, thick: int = 1) -> void:
	var x0: int = roundi(from.x)
	var y0: int = roundi(from.y)
	var x1: int = roundi(to.x)
	var y1: int = roundi(to.y)
	var dx: int = x1 - x0
	var dy: int = y1 - y0
	var half: int = (thick - 1) >> 1
	if dx == 0 and dy == 0:
		d.px_rect(Rect2i(x0 - half, y0 - half, thick, thick), colour)
		return
	if absi(dx) >= absi(dy):
		var step: int = signi(dx)
		var start: int = x0
		var row: int = y0
		for i: int in range(1, absi(dx) + 1):
			var y: int = y0 + roundi(float(dy * i) / absi(dx))
			if y != row:
				var end: int = x0 + (i - 1) * step
				d.px_rect(
					Rect2i(mini(start, end), row - half, absi(end - start) + 1, thick), colour
				)
				start = x0 + i * step
				row = y
		d.px_rect(Rect2i(mini(start, x1), row - half, absi(x1 - start) + 1, thick), colour)
		return
	var down: int = signi(dy)
	var top: int = y0
	var column: int = x0
	for i: int in range(1, absi(dy) + 1):
		var x: int = x0 + roundi(float(dx * i) / absi(dy))
		if x != column:
			var bottom: int = y0 + (i - 1) * down
			d.px_rect(
				Rect2i(column - half, mini(top, bottom), thick, absi(bottom - top) + 1), colour
			)
			top = y0 + i * down
			column = x
	d.px_rect(Rect2i(column - half, mini(top, y1), thick, absi(y1 - top) + 1), colour)


## The part of the line from [param from] to [param to] between shares [param a] and [param b]
## of its way (each clamped to it).
static func part(
	d: ClassDrawer, from: Vector2, to: Vector2, a: float, b: float, colour: Color, thick: int = 1
) -> void:
	var low: float = clampf(minf(a, b), 0.0, 1.0)
	var high: float = clampf(maxf(a, b), 0.0, 1.0)
	if high > low:
		line(d, from.lerp(to, low), from.lerp(to, high), colour, thick)


## The outline of [param box], [param thick] pixels in; with [param corner] above 0 only its
## corners, each arm that many pixels long.
static func outline(
	d: ClassDrawer, box: Rect2i, colour: Color, corner: int = 0, thick: int = 1
) -> void:
	if box.size.x <= 0 or box.size.y <= 0:
		return
	if corner <= 0 or corner * 2 >= mini(box.size.x, box.size.y):
		d.px_rect(Rect2i(box.position.x, box.position.y, box.size.x, thick), colour)
		d.px_rect(Rect2i(box.position.x, box.end.y - thick, box.size.x, thick), colour)
		d.px_rect(Rect2i(box.position.x, box.position.y, thick, box.size.y), colour)
		d.px_rect(Rect2i(box.end.x - thick, box.position.y, thick, box.size.y), colour)
		return
	var left: int = box.position.x
	var top: int = box.position.y
	var right: int = box.end.x
	var bottom: int = box.end.y
	d.px_rect(Rect2i(left, top, corner, thick), colour)
	d.px_rect(Rect2i(left, top, thick, corner), colour)
	d.px_rect(Rect2i(right - corner, top, corner, thick), colour)
	d.px_rect(Rect2i(right - thick, top, thick, corner), colour)
	d.px_rect(Rect2i(left, bottom - thick, corner, thick), colour)
	d.px_rect(Rect2i(left, bottom - corner, thick, corner), colour)
	d.px_rect(Rect2i(right - corner, bottom - thick, corner, thick), colour)
	d.px_rect(Rect2i(right - thick, bottom - corner, thick, corner), colour)


## A square about [param centre], [param half] pixels from its middle to each side.
static func square(centre: Vector2, half: int) -> Rect2i:
	var x: int = roundi(centre.x)
	var y: int = roundi(centre.y)
	return Rect2i(x - half, y - half, half * 2 + 1, half * 2 + 1)


## A one (a stroke five pixels tall with its flag) or a zero (three by five), its top left near
## [param at].
static func digit(d: ClassDrawer, at: Vector2, one: bool, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if one:
		d.px_rect(Rect2i(x + 1, y, 1, 5), colour)
		d.px_rect(Rect2i(x, y + 1, 1, 1), colour)
		return
	d.px_rect(Rect2i(x, y, 3, 1), colour)
	d.px_rect(Rect2i(x, y + 4, 3, 1), colour)
	d.px_rect(Rect2i(x, y + 1, 1, 3), colour)
	d.px_rect(Rect2i(x + 2, y + 1, 1, 3), colour)


## A jagged spark standing [param tall] pixels up from [param foot], in steps of two pixels each
## a pixel aside or not, as [param key] has it.
static func spark_up(d: ClassDrawer, foot: Vector2, tall: int, key: int, colour: Color) -> void:
	var x: int = roundi(foot.x)
	var y: int = roundi(foot.y)
	for k: int in (tall + 1) >> 1:
		x += roundi(noise(key, k) * 2.0) - 1
		d.px_rect(Rect2i(x, y - k * 2 - 1, 1, 2), colour)


## A jagged arc from [param from] to [param to] through [param points] points, each thrown aside
## by up to half of [param spread] pixels as [param key] has it; its ends where they are.
static func arc(
	d: ClassDrawer,
	from: Vector2,
	to: Vector2,
	points: int,
	key: int,
	spread: float,
	colour: Color,
	thick: int = 1
) -> void:
	var count: int = clampi(points, 1, MOST_POINTS)
	var across: Vector2 = (to - from).orthogonal().normalized()
	var previous: Vector2 = from
	for i: int in range(1, count + 1):
		var next: Vector2 = from.lerp(to, float(i) / count)
		if i < count:
			next += across * (noise(key, i) - 0.5) * spread
		line(d, previous, next, colour, thick)
		previous = next


## A steady number from 0 to 1 for [param key] and [param i].
static func noise(key: int, i: int) -> float:
	var h: int = (key * 374761393 + i * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0
