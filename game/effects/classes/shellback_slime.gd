class_name ShellbackSlime
extends RefCounted
## The slime of the Shellback's looks: a wet film along the floor and the slow bubbles in it, a
## crest that runs along it, strings of it that hold on to feet, and bubbles in the air. Static
## functions only, each painting on a drawer's canvas in the colours it is given, in whole pixels.

## The film dries in cells so many pixels long, each in so much of the time it takes to dry.
const CELL: int = 6
const DRIES: float = 0.3
## Its glints: how far apart they are, how fast they run in pixels a second, how long they are.
const GLINTS: int = 13
const GLINTS_RUN: float = 30.0
const GLINT: int = 2
## A bump on it: how far apart they are, how long one is at most, and how fast it comes and goes.
const BUMPS: int = 9
const BUMP: float = 6.0
const SWELLS: float = 1.1
## A string that holds on to one on the floor: how high up its side, how far out on the floor, and
## how fast its bead runs down. One that floats has a thread, and slime so far out under it.
const SHIN: float = 5.0
const ROPE_OUT: float = 5.0
const BEAD: float = 0.7
const DANGLES: float = 3.0
## The thick ones, from the feet: how far apart they are there and how much further on the floor,
## and how high the slime lies about feet that are down.
const ROPE: float = 5.0
const ROPES_OUT: float = 2.0
const CLUMP: int = 3
## Bubbles smaller than this are a block of pixels, not a ring.
const RING_FROM: float = 1.6
## The bubbles in a film: how far apart they are, how many come out of one place in a second, their
## least size and how much they grow, and the share of its time after which each is gone.
const SIMMER: float = 16.0
const SIMMERS: float = 0.9
const DOME: float = 1.0
const DOME_GROWS: float = 2.4
const DOME_GOES: float = 0.85
## How wide a crest is; and how high a wave that breaks is, from its foot back.
const CREST: int = 7
const BREAKER: Array[float] = [4, 7, 9, 9, 8, 7, 6, 5, 4, 4, 3, 3, 2, 2, 1, 1]


## A film from [param from] to [param to] along the floor of [param canvas], in [param worn]'s
## colours, [param dry] of the way (0 to 1) dried up: a wet line whose glints run along it as
## [param clock] does, with [param rows] rows of slow bumps on it.
static func film(
	canvas: DrawerCanvas,
	worn: DeepglowTone,
	from: float,
	to: float,
	clock: float,
	dry: float,
	rows: int = 0
) -> void:
	var left: int = roundi(minf(from, to))
	var right: int = roundi(maxf(from, to))
	var row: int = roundi(canvas.floor_row()) - 1
	if dry >= 1.0 or right <= left:
		return
	if dry <= 0.0:
		canvas.px_rect(Rect2i(left, row, right - left, 1), worn.colour)
	else:
		for cell: int in range(floori(float(left) / CELL), ceili(float(right) / CELL)):
			var wet: int = _wet_of(cell, dry)
			var at: int = maxi(cell * CELL, left)
			canvas.px_rect(Rect2i(at, row, mini(wet, right - at), 1), worn.colour)
	for up: int in rows:
		_bumps(canvas, worn, Vector2i(left, right), row - 1 - up, clock, dry, up)
	var glint: int = left + posmod(floori(clock * GLINTS_RUN) - left, GLINTS)
	while glint < right:
		if posmod(glint, CELL) < _wet_of(floori(float(glint) / CELL), dry):
			canvas.px_rect(Rect2i(glint, row, mini(GLINT, right - glint), 1), worn.hot)
		glint += GLINTS


## How many pixels of [param cell] of a film are wet with it [param dry] of the way dried up: some
## cells dry first, each by itself.
static func _wet_of(cell: int, dry: float) -> int:
	if dry <= 0.0:
		return CELL
	var begins: float = fposmod(cell * 0.618, 1.0) * (1.0 - DRIES)
	return roundi(CELL * clampf(1.0 - (dry - begins) / DRIES, 0.0, 1.0))


## One row of bumps on a film between the two columns of [param span], the higher the row the fewer
## and shorter.
static func _bumps(
	canvas: DrawerCanvas,
	worn: DeepglowTone,
	span: Vector2i,
	row: int,
	clock: float,
	dry: float,
	up: int
) -> void:
	for bump: int in range(ceili(float(span.x) / BUMPS), ceili(float(span.y) / BUMPS)):
		var swell: float = sin(SWELLS * clock + 2.4 * bump) * 0.5 + 0.5 - 0.4 * up
		var long: int = roundi(BUMP * swell * (1.0 - dry))
		var at: int = maxi(bump * BUMPS - long / 2, span.x)
		canvas.px_rect(Rect2i(at, row, mini(long, span.y - at), 1), worn.dim)


## Strings from the floor about [param by] that hold on to one whose feet are at [param feet], its
## body [param half] pixels wide each way: one to each side of it, or, if it floats, a thread. A
## bead of light runs down each as [param clock] does.
static func strings(
	canvas: DrawerCanvas, worn: DeepglowTone, feet: Vector2, half: float, by: float, clock: float
) -> void:
	var row: float = canvas.floor_row() - 1.0
	if feet.y < row - SHIN:
		canvas.line(feet, Vector2(by, row), worn.dim)
		for side: float in [-DANGLES, DANGLES]:
			var from := Vector2(feet.x + side, feet.y)
			canvas.line(from, from + Vector2(0.0, 2.0 + sin(clock * 2.0 + side)), worn.colour)
		canvas.px(feet.lerp(Vector2(by, row), fposmod(clock * BEAD, 1.0)), worn.hot)
		return
	for side: float in [-1.0, 1.0]:
		var top := Vector2(feet.x + side * half, feet.y - SHIN)
		var end := Vector2(by + side * (half + ROPE_OUT), row)
		canvas.line(top, end, worn.colour)
		canvas.px(top.lerp(end, fposmod(clock * BEAD + side * 0.2, 1.0)), worn.hot)


## A bubble about [param at], [param size] pixels from its middle to its skin, in [param worn]'s
## colours, a light on its upper left.
static func bubble(canvas: DrawerCanvas, worn: DeepglowTone, at: Vector2, size: float) -> void:
	if size < RING_FROM:
		var side: int = 1 if size < 1.0 else 2
		canvas.px_rect(Rect2i(Vector2i(at.round()), Vector2i(side, side)), worn.colour)
		return
	canvas.ring(at.round(), Vector2(size, size), worn.colour)
	canvas.px(at.round() - Vector2.ONE * roundf(size * 0.5), Color.WHITE)


## Thick strings that hold the feet of one at [param feet] to the floor about [param by]: as long as
## those are lifted, and a clump about them while they are down.
static func ropes(canvas: DrawerCanvas, worn: DeepglowTone, feet: Vector2, by: float) -> void:
	var row: float = canvas.floor_row() - 1.0
	for side: int in [-1, 1, 0]:
		var top := Vector2(feet.x + side * ROPE, minf(feet.y - 1.0, row))
		var end := Vector2(by + side * (ROPE + ROPES_OUT), row)
		canvas.line(
			top + Vector2.RIGHT, end + Vector2.RIGHT, worn.dim if side != 0 else worn.colour
		)
		canvas.line(top, end, worn.hot if side == 0 else worn.colour)
		for up: int in CLUMP:
			var wide: int = CLUMP - up
			var at := Vector2i(roundi(end.x) - wide / 2, roundi(row) - up)
			canvas.px_rect(Rect2i(at, Vector2i(wide, 1)), worn.hot if up == 2 else worn.colour)


## The slow bubbles in a film from [param from] to [param to]: domes that swell out of it and are
## gone, each coming up somewhere else the next time, as [param clock] goes.
static func simmer(
	canvas: DrawerCanvas, worn: DeepglowTone, from: float, to: float, clock: float
) -> void:
	var row: float = canvas.floor_row() - 1.0
	for i: int in int(absf(to - from) / SIMMER):
		var turn: float = clock * SIMMERS + i * 0.37
		var share: float = fposmod(turn, 1.0)
		if share > DOME_GOES:
			continue
		var spot: float = fposmod(floorf(turn) * 0.618 + i * 0.414, 1.0)
		var size := Vector2.ONE * (DOME + DOME_GROWS * share)
		var at := Vector2(roundf(lerpf(from, to, spot)), row)
		canvas.ring(at, size, worn.hot, Vector3.ZERO, DrawerCanvas.RING_POINTS, row)


## A crest on the floor's film, its front at [param front] and running [param way] (1 or -1),
## [param tall] pixels high and [param long] at most, rising steeply at the front.
static func crest(
	canvas: DrawerCanvas, worn: DeepglowTone, front: float, way: int, tall: float, long: int = CREST
) -> void:
	var row: int = roundi(canvas.floor_row())
	for i: int in mini(CREST, long):
		var up: int = roundi(tall * sin(PI * minf((i + 1.0) / (CREST * 0.5 + 1.0), 1.0) * 0.5))
		if i > CREST / 2:
			up = roundi(tall * (CREST - i) / (CREST * 0.5))
		if up <= 0:
			continue
		var column: int = roundi(front) - way * i
		canvas.px_rect(Rect2i(column, row - up, 1, 1), worn.hot)
		canvas.px_rect(Rect2i(column, row - up + 1, 1, mini(up - 1, 1)), worn.colour)
		canvas.px_rect(Rect2i(column, row - up + 2, 1, maxi(up - 2, 0)), worn.dim)


## A wave that breaks, its foot at [param front] and running [param way] (1 or -1), [param share] of
## its height and [param long] pixels at most: a white lip that hangs over ahead of it, and a long
## back.
static func breaker(
	canvas: DrawerCanvas, worn: DeepglowTone, front: float, way: int, share: float, long: int
) -> void:
	var row: int = roundi(canvas.floor_row())
	for i: int in mini(BREAKER.size(), long):
		var up: int = roundi(BREAKER[i] * share)
		var column: int = roundi(front) - way * i
		canvas.px_rect(Rect2i(column, row - up, 1, up), worn.colour)
		canvas.px_rect(Rect2i(column, row - up, 1, mini(up, 2)), worn.hot if i > 6 else Color.WHITE)
	if share > 0.5:
		var top: int = row - roundi(BREAKER[2] * share)
		canvas.px_rect(Rect2i(roundi(front) + (1 if way > 0 else -2), top, 2, 1), Color.WHITE)
		canvas.px_rect(Rect2i(roundi(front) + 2 * way, top + 1, 1, 2), worn.hot)
