class_name EnforcerPuck
extends RefCounted
## The Enforcer's puck, as its strike and its abilities paint it: three pixels by two, lit on top,
## and behind it on its way a track, one pixel lit and one not. Static functions only.

## Where it lies as the stick is drawn back, from the floor's row under its hero: its two rows of
## pixels stand on the floor.
const LIES: Vector2 = Vector2(12, -2)
## How many pixels of its track there are behind it.
const TRACK: int = 12

## The streak behind one that is shot: so many pieces, each so many seconds of its way.
const STREAK: int = 9
const STREAK_PIECE: float = 0.009


## Where a puck is on [param way] at [param now], in the world: over the ice, whose upper row for it
## is [param ice].
static func on_way(way: EnforcerWay, now: float, ice: float) -> Vector2:
	var place: Vector2 = way.place(now)
	return Vector2(place.x, ice - place.y)


## Paints on [param canvas] the way a puck has just come at [param now], broken where that is: two
## rows of light behind it, and then one, or with [param faint] a short dim one; only what of it is
## between the columns of [param seen].
## [param lines] has its colour as lines are painted in it, over [param ice] as [method on_way].
static func paint_streak(
	canvas: DrawerCanvas,
	way: EnforcerWay,
	now: float,
	ice: float,
	lines: DeepglowTone,
	seen: Vector2 = Vector2(-INF, INF),
	faint: bool = false
) -> void:
	var from: Vector2 = on_way(way, now, ice)
	for i: int in STREAK:
		var to: Vector2 = on_way(way, now - (i + 1) * STREAK_PIECE, ice)
		var middle: float = (from.x + to.x) * 0.5
		if from.distance_squared_to(to) > 4.0 and middle >= seen.x and middle < seen.y:
			var share: float = float(i) / STREAK + (0.7 if faint else 0.0)
			var lit: Color = lines.hot if share < 0.3 else lines.colour
			if share < 1.2:
				canvas.line(from, to, lit if share < 0.7 else lines.dim)
			if share < 0.5:
				canvas.line(from + Vector2.DOWN, to + Vector2.DOWN, lines.colour)
		from = to


## Paints it on [param canvas] with its middle, in the upper of its rows, at [param at], in the
## colours of a hero that wears [param worn].
static func paint(canvas: DrawerCanvas, at: Vector2, worn: DeepglowTone) -> void:
	var middle := Vector2i(at.round())
	canvas.px_rect(Rect2i(middle.x - 1, middle.y, 3, 1), worn.hot)
	canvas.px_rect(Rect2i(middle.x - 1, middle.y + 1, 3, 1), under_side(worn))


## The colour of its lower row.
static func under_side(worn: DeepglowTone) -> Color:
	return Color(worn.colour * 0.5, 1.0)


## Paints its track along its row, back from [param at] to column [param from] at the most, the
## nearest of it the brightest.
static func paint_track(canvas: DrawerCanvas, at: Vector2, from: float, worn: DeepglowTone) -> void:
	var behind: float = -1.0 if at.x > from else 1.0
	for i: int in range(2, TRACK + 2, 2):
		var x: float = at.x + behind * i
		if (x - from) * behind > 0.0:
			return
		var lit: Color = worn.hot if i <= 4 else (worn.colour if i <= 8 else worn.dim)
		canvas.px(Vector2(x, at.y), lit)
