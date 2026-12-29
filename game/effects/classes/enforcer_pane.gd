class_name EnforcerPane
extends EnforcerGlass
## Glass that breaks: it cracks across as something strikes it, and then it comes down in lots, the
## top of it first. Its boards stand until it goes, and the post at its near edge.

## Seconds a lot is on its way down, how high it bursts out first, and how many pieces of it come
## down on each of those under it, so far to each side.
const FALLS: float = 0.24
const BURSTS: float = 9.0
const PIECES: int = 3
const PIECES_APART: float = 3.0
## Which way a piece lies, one turn after another, and how many of those it makes in a second.
const LIES: Array[Vector2] = [Vector2(3, 0), Vector2(2, 2), Vector2(0, 3), Vector2(-2, 2)]
const TURNS: float = 16.0
## The cracks, from the middle of the pane outwards: from where each goes on, and to where, in
## pixels along the way they go and up; and the seconds they take to run.
const CRACKS: Array[Vector4i] = [
	Vector4i(0, 0, -3, 5),
	Vector4i(-3, 5, 0, 10),
	Vector4i(0, 0, 3, 7),
	Vector4i(3, 7, 2, 11),
	Vector4i(0, 0, 3, -3),
	Vector4i(0, 0, -2, -6),
	Vector4i(-2, -6, 2, -10),
]
const RUNS: float = 0.12
## How far each column of what is left stands over the least of them.
const JAGS: Array[int] = [2, 0, 1, 3, 0, 2, 1, 2]

## When it cracks, and when each lot of it is down.
var cracks: float = INF
var lots := PackedFloat32Array()


## How many lots of it have come out by [param now].
func gone(now: float) -> int:
	var count: int = 0
	for lot: float in lots:
		count += int(now >= lot - FALLS)
	return count


## Whether some of it is on its way down at [param now].
func falls(now: float) -> bool:
	for lot: float in lots:
		if now > lot - FALLS and now < lot:
			return true
	return false


func _paint_pane(
	canvas: DrawerCanvas, now: float, worn: DeepglowTone, foot: Vector2i, high: int
) -> void:
	var out: int = gone(now)
	if out == 0:
		super(canvas, now, worn, foot, high)
		_paint_cracks(canvas, now, worn, foot, high)
		return
	canvas.px_rect(Rect2i(foot.x, foot.y - high, 1, high), worn.colour)
	var left: int = high - high * out / lots.size()
	for across: int in range(1, WIDE):
		var tall: int = left + JAGS[(across + out * 3) % JAGS.size()] if left > 0 else 0
		for y: int in range(1, tall + 1):
			if y == tall or across == WIDE - 1:
				var lit: Color = worn.hot if y == tall else worn.dim
				canvas.px(Vector2(foot.x + way * across, foot.y - y), lit)
	_paint_cracks(canvas, now, worn, foot, left)


## The cracks in the [param high] lowest rows of it, as far as they have run.
func _paint_cracks(
	canvas: DrawerCanvas, now: float, worn: DeepglowTone, foot: Vector2i, high: int
) -> void:
	var share: float = minf((now - cracks) / RUNS, 1.0)
	if share <= 0.0:
		return
	var middle := Vector2(foot.x + way * WIDE * 0.5, foot.y - (TALL - BOARDS) * 0.5)
	for crack: Vector4i in CRACKS:
		if -crack.w > high or crack.y > high * 0.5 and gone(now) > 0:
			continue
		var from: Vector2 = middle + Vector2(way * crack.x, -crack.y)
		var to: Vector2 = middle + Vector2(way * crack.z, -crack.w)
		canvas.line(from, from.lerp(to, share), worn.hot)


## Paints on [param canvas] the pieces on their way down at [param now]: on each of [param onto],
## the heads of those under it.
func paint_pieces(
	canvas: DrawerCanvas, now: float, worn: DeepglowTone, onto: PackedVector2Array
) -> void:
	for lot: int in lots.size():
		var share: float = (now - lots[lot]) / FALLS + 1.0
		if share <= 0.0 or share >= 1.0:
			continue
		var pane: float = TALL - BOARDS
		var from_row: float = row - TALL + pane * (lot + 0.5) / lots.size()
		for i: int in onto.size() * PIECES:
			var piece: int = i % PIECES
			var to: Vector2 = onto[i / PIECES] + Vector2((piece - 1) * PIECES_APART, 0.0)
			var from := Vector2(x + way * (1 + i * 3 % (WIDE - 1)), from_row + piece * 2.0)
			var at := Vector2(lerpf(from.x, to.x, share), lerpf(from.y, to.y, share * share))
			at.y -= 4.0 * (BURSTS + 3.0 * piece) * share * (1.0 - share)
			var lies: Vector2 = LIES[posmod(int(now * TURNS) + i, LIES.size())]
			canvas.line(at, at + lies, worn.hot if piece != 1 else worn.colour)
