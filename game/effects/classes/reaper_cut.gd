class_name ReaperCut
extends RefCounted
## A cut of the Reaper's through a whole row of them: one line in the air, white in its middle, that
## closes from where it began, and a stroke over each it hit, the way it went. A thick one is the
## edge of a moon instead of a line. It is painted in the colours of the look it is of.

## Its seconds: it stands whole for the first, then closes.
const LASTS: float = 0.42
const STANDS: float = 0.08
## The stroke over each it hit: its seconds, and how long it is.
const STROKE: float = 0.26
const STROKE_LONG: float = 13.0
## How far over the floor one is hit at the feet, and how high one floats that has none down there.
const AT_FEET: float = 4.0
const FLOATS: float = 5.0
## One laid through a row ([method through]): where it leaves the blade, how far past the last of
## them it runs, from how far off it comes back; how far over their tops it passes at most, and how
## much it may bow and slope.
const LEAVES_AT: Vector2 = Vector2(17.0, -15.0)
const RUNS_PAST: float = 18.0
const COMES_BACK_FROM: float = 40.0
const OVER: float = 6.0
const BOWS: float = 18.0
const SLOPES: float = 0.25
## A thick one: how it thins to its two points (the less, the blunter they are), and the shares of
## it, from its edge, that are white and hot.
const THINS: float = 1.5
const WHITE: float = 0.34
const HOT: float = 0.67

## Whom it hit, and whether at their feet.
var those: ReaperLook.Reached
var low: bool = false
## From where to where it goes, and how far it bows down in the middle.
var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var bend: float = 0.0
## For more than a line: how many rows thick it is in its middle, up from there.
var thick: int = 0

## The runs of its lowest row, each its first column, its last and its row, kept once they are
## worked out: it lies where it was cut.
var _runs: Array[Vector3i] = []


## The cut of [param act], of [param look], through all of [param ids], [param down] of the way down
## their bodies (0 for over their heads): from the blade out past the last of them, or, if it comes
## [param back], from beyond them to the blade.
static func through(
	look: ReaperLook, act: ClassDrawer.Act, ids: PackedInt32Array, down: float, back: bool = false
) -> ReaperCut:
	var cut := ReaperCut.new()
	var row := Vector2(INF, -INF)
	var places := PackedVector2Array()
	var middle: Vector2 = Vector2.ZERO
	for id: int in ids:
		var sprite: CharacterSprite = look.drawer.world().character(id)
		if sprite == null:
			continue
		var body: Rect2 = SpriteBounds.body_rect(sprite)
		row = Vector2(minf(row.x, body.position.x), maxf(row.y, body.end.x))
		var high: float = body.position.y + body.size.y * down - OVER
		places.append(Vector2(sprite.position.x, high))
		middle += places[-1]
	if places.is_empty():
		return cut
	middle /= places.size()
	var toward: float = act.facing
	var near: float = row.x if toward > 0.0 else row.y
	var far: float = row.y if toward > 0.0 else row.x
	var slope: float = _slope_of(places, middle)
	var past := Vector2(far + toward * (COMES_BACK_FROM if back else RUNS_PAST), 0.0)
	past.y = middle.y + slope * (past.x - middle.x)
	var hand := Vector2(near - toward * RUNS_PAST, middle.y)
	var reaper: CharacterSprite = look.drawer.figures.of(act)
	if reaper != null:
		hand = reaper.position + LEAVES_AT * Vector2(toward, 1.0)
	cut.from = past if back else hand
	cut.to = hand if back else past
	var share: float = clampf((middle.x - cut.from.x) / (cut.to.x - cut.from.x), 0.1, 0.9)
	var bows: float = middle.y - lerpf(cut.from.y, cut.to.y, share)
	cut.bend = clampf(bows / (4.0 * share * (1.0 - share)), -BOWS, BOWS)
	return cut


## How [param places] rise or fall along the row about their [param middle].
static func _slope_of(places: PackedVector2Array, middle: Vector2) -> float:
	var over: float = 0.0
	var spread: float = 0.0
	for place: Vector2 in places:
		over += (place.x - middle.x) * (place.y - middle.y)
		spread += (place.x - middle.x) * (place.x - middle.x)
	return clampf(over / spread, -SLOPES, SLOPES) if spread > 0.0 else 0.0


## Paints it, made [param since] seconds ago, for [param look].
func draw(look: ReaperLook, since: float) -> void:
	if since < 0.0 or since >= LASTS:
		return
	var closed: float = clampf((since - STANDS) / (LASTS - STANDS), 0.0, 1.0)
	if thick > 0:
		_draw_thick(look, closed * closed)
	else:
		draw_line(look, closed * closed)
	if since >= STROKE:
		return
	var share: float = since / STROKE
	var way: Vector2 = (to - from).normalized()
	for i: int in those.ids.size():
		var at: Vector2 = look.struck_at(those, i)
		if low and look.drawer.hover_of(those.ids[i]) < FLOATS:
			at.y = look.drawer.floor_row() - AT_FEET
		var start: Vector2 = at - way * STROKE_LONG * (0.5 - share)
		var end: Vector2 = at + way * STROKE_LONG * 0.5
		look.drawer.line(start, end, Color.WHITE if share < 0.5 else look.tone().hot)


## Paints its line alone for [param look], [param closed] of it gone from its beginning and only
## [param open] of it there yet: two rows and a third at its thickest.
func draw_line(look: ReaperLook, closed: float = 0.0, open: float = 1.0) -> void:
	var part := Vector2(closed, open)
	_draw_part(look, part, look.tone().hot, 0.0, 0)
	_draw_part(look, part, look.tone().colour, 0.29, -1)
	_draw_part(look, part, look.tone().hot, 0.16, 1)
	_draw_part(look, part, Color.WHITE, 0.11, 0)


## Paints one row of its line, [param down] pixels under its middle one, of the shares from [param
## part]'s x to its y and short of its ends by [param short] of its length.
func _draw_part(look: ReaperLook, part: Vector2, colour: Color, short: float, down: int) -> void:
	var shown := Vector2(maxf(part.x, short), minf(part.y, 1.0 - short))
	_draw_runs(look, lerpf(from.x, to.x, shown.x), lerpf(from.x, to.x, shown.y), down, colour)


## Paints what of its lowest row lies between columns [param a] and [param b], the one toward its
## end second, [param down] rows further down and none of it under the floor.
func _draw_runs(look: ReaperLook, a: float, b: float, down: int, colour: Color) -> void:
	if (b - a) * (to.x - from.x) <= 0.0:
		return
	if _runs.is_empty():
		_work_out_runs(look)
	var under: int = roundi(look.drawer.floor_row()) - 1
	var left: int = roundi(minf(a, b))
	var right: int = roundi(maxf(a, b))
	for run: Vector3i in _runs:
		var first: int = maxi(run.x, left)
		var long: int = mini(run.y, right) - first + 1
		if long > 0:
			look.drawer.px_rect(Rect2i(first, mini(run.z + down, under), long, 1), colour)


func _work_out_runs(look: ReaperLook) -> void:
	var line := Vector4(from.x, from.y, to.x, to.y)
	var under: int = roundi(look.drawer.floor_row()) - 1
	var steps: int = _steps_of(line, bend)
	var at: int = 0
	while at <= steps:
		var run: Vector4i = _run_from(line, bend, Vector3i(at, steps, steps), under)
		_runs.append(Vector3i(run.x, run.y, run.z))
		at = run.w


## Paints one row of pixels in [param colour] for [param look], from [param start] to [param end]
## and bowed down by [param bows] pixels in the middle: the shares of it from [param part]'s x to
## its y.
static func draw_row(
	look: ReaperLook, start: Vector2, end: Vector2, bows: float, part: Vector2, colour: Color
) -> void:
	var line := Vector4(start.x, start.y, end.x, end.y)
	var under: int = roundi(look.drawer.floor_row()) - 1
	var steps: int = _steps_of(line, bows)
	var last: int = floori(part.y * steps)
	var at: int = ceili(part.x * steps)
	while at <= last:
		var run: Vector4i = _run_from(line, bows, Vector3i(at, last, steps), under)
		look.drawer.px_rect(Rect2i(run.x, run.z, run.y - run.x + 1, 1), colour)
		at = run.w


## The steps a row of pixels from [param line]'s x and y to its z and w is walked in, bowed down by
## [param bows] pixels in the middle: at least one for each.
static func _steps_of(line: Vector4, bows: float) -> int:
	var tall: float = absf(line.w - line.y) + 2.0 * absf(bows)
	return maxi(ceili(maxf(absf(line.z - line.x), tall)), 1)


## The pixels side by side that such a row goes on with at step [param steps].x, up to its y, of the
## z it has: their first column, the last, their row (never under [param under]) and the step after
## them.
static func _run_from(line: Vector4, bows: float, steps: Vector3i, under: int) -> Vector4i:
	var run := Vector4i.ZERO
	for i: int in range(steps.x, steps.y + 1):
		var share: float = float(i) / steps.z
		var x: int = roundi(lerpf(line.x, line.z, share))
		var bowed: float = bows * 4.0 * share * (1.0 - share)
		var y: int = mini(roundi(lerpf(line.y, line.w, share) + bowed), under)
		if i == steps.x:
			run = Vector4i(x, x, y, i)
		elif y != run.z:
			break
		run = Vector4i(mini(run.x, x), maxi(run.y, x), y, i + 1)
	return run


## Paints it as the edge of a moon, [param closed] of it gone from its beginning: its lowest row the
## longest and white, and each above it shorter at both ends.
func _draw_thick(look: ReaperLook, closed: float) -> void:
	for up: int in thick:
		var share: float = float(up) / thick
		var short: float = asin(pow(share, THINS)) / PI
		var a: float = lerpf(from.x, to.x, lerpf(short, 1.0, closed))
		var b: float = lerpf(from.x, to.x, 1.0 - short)
		var colour: Color = look.tone().hot if share < HOT else look.tone().colour
		_draw_runs(look, a, b, -up, Color.WHITE if share < WHITE else colour)
