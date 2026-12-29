class_name EnforcerPuck
extends RefCounted
## The Enforcer's puck, as its strike and its abilities paint it: three pixels by two, lit on top,
## and behind it on its way a track, one pixel lit and one not. Static functions only.

## Where it lies as the stick is drawn back, from the floor's row under its hero: its two rows of
## pixels stand on the floor.
const LIES: Vector2 = Vector2(12, -2)
## How many pixels of its track there are behind it.
const TRACK: int = 12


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
