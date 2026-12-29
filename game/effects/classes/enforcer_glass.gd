class_name EnforcerGlass
extends RefCounted
## The end of the rink in one of the Enforcer's moves: boards with a pane of glass on them. They
## come up out of the floor, shake when something strikes them, and go down again. All its times
## are ages of the act that has it.

## Seconds it takes to come up and to go.
const RISES: float = 0.25
const SINKS: float = 0.22
## Its pixels: how high the pane and the boards reach over the floor, and how wide they are.
const TALL: float = 34.0
const BOARDS: float = 10.0
const WIDE: int = 8
## It shakes for so many seconds once it is struck, so many pixels to each side at first.
const SHAKES: float = 0.4
const SHAKE: float = 2.0
## The light that runs through the pane as it shakes: a pixel in some rows, by how many of eleven.
const RIPPLES: int = 4

## The column of its near face, the floor's row, and the way it lies: 1 to the right, -1 left.
var x: float = 0.0
var row: float = 0.0
var way: float = 1.0
## When it began to come up, when it begins to go, and when it was struck last and how hard.
var rose: float = -INF
var goes: float = INF
var struck: float = -INF
var hard: float = 1.0


## Something strikes it at [param now], [param how_hard] as hard as a puck does.
func strike(now: float, how_hard: float = 1.0) -> void:
	struck = now
	hard = how_hard


## How much of it is up at [param now], 0 to 1 and a little over.
func up(now: float) -> float:
	if now >= goes:
		return 1.0 - clampf((now - goes) / SINKS, 0.0, 1.0)
	return EnforcerLook.back_out((now - rose) / RISES) if now > rose else 0.0


## How far to the right it is shaken at [param now].
func shaken(now: float) -> float:
	var left: float = _shaking(now)
	return roundf(sin(left * 50.0) * SHAKE * hard * left)


## Paints it on [param canvas] at [param now] in the colours of [param worn].
func paint(canvas: DrawerCanvas, now: float, worn: DeepglowTone) -> void:
	var share: float = up(now)
	var tall: int = roundi(TALL * share)
	if tall <= 0:
		return
	var boards: int = roundi(BOARDS * share)
	var near: int = roundi(x + shaken(now))
	var side: int = mini(near, near + roundi(way) * (WIDE - 1))
	var foot: int = roundi(row)
	canvas.px_rect(Rect2i(side, foot - boards, WIDE, boards), canvas.dark)
	canvas.px_rect(Rect2i(near, foot - boards, 1, boards), worn.colour)
	canvas.px_rect(Rect2i(side, foot - boards, WIDE, 1), worn.hot)
	canvas.px_rect(Rect2i(side + 1, foot - 3, WIDE - 2, 1), worn.dim)
	_paint_pane(canvas, now, worn, Vector2i(near, foot - boards), tall - boards)


## Paints the pane that stands on the boards: [param foot] the pixel its near edge has over them,
## [param high] how high it is.
func _paint_pane(
	canvas: DrawerCanvas, now: float, worn: DeepglowTone, foot: Vector2i, high: int
) -> void:
	var left: float = _shaking(now)
	var far: int = foot.x + roundi(way) * (WIDE - 1)
	canvas.px_rect(Rect2i(foot.x, foot.y - high, 1, high), worn.hot if left > 0.3 else worn.colour)
	canvas.px_rect(Rect2i(far, foot.y - high, 1, high), worn.dim)
	canvas.px_rect(Rect2i(mini(foot.x, far), foot.y - high, WIDE, 1), worn.colour)
	for y: int in range(1, high):
		_paint_row(canvas, worn, Vector2i(foot.x, foot.y - y), y, high, left)


## Paints what is seen in row [param y] of the pane, of [param high]: the light that runs through it
## while it shakes, [param left] of that still, else a gleam across it.
func _paint_row(
	canvas: DrawerCanvas, worn: DeepglowTone, near: Vector2i, y: int, high: int, left: float
) -> void:
	if left > 0.0 and posmod(y * 7, 11) < RIPPLES:
		canvas.px(Vector2(near.x + way * (1 + y % 3), near.y), worn.colour)
	elif y > high / 4 and y < high - 4 and (y / 2) % 2 == 0:
		canvas.px(Vector2(near.x + way * (1 + y * (WIDE - 2) / high), near.y), worn.dim)


## How much of its shaking is left at [param now], from 1 as it is struck to 0.
func _shaking(now: float) -> float:
	return clampf(1.0 - (now - struck) / SHAKES, 0.0, 1.0) if now >= struck else 0.0
