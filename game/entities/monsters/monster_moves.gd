class_name MonsterMoves
extends RefCounted
## How one monster moves (docs/style-bible.md, "Monsters in Deepglow"): a script of its own,
## `<id>_moves.gd` in [constant DIR], extending this class. Its formulas are the world sheet's
## mock-up's, on the mock-up's clock ([MonsterBody]'s [code]u[/code] and [code]t[/code]), written
## as the sheet faces: +x is forward, a positive lean or turn tips the top forward, and a sprite x
## of the mock-up (which faces left) is the sheet's width less one, less that x.
##
## [method pose] sets the figure each frame it is seen alive and free, and while it settles into a
## stun (then at rest: [code]u[/code] 0, its clock stopped); [method landed] is
## told once as its blow lands, [member MonsterBody.struck] then 0: a mark the blow leaves is
## timed on [code]struck[/code], which a stun does not stop, never on [code]t[/code];
## [method draw] draws its pieces (what the sheet cannot hold) on the
## canvas in whole pixels, with [method dot] and [method line], from the feet in the sheet's
## pixels. Every colour it draws is one of its area's light ([member MonsterBody.light]), its cave
## colours ([method Deepglow.ramp]) or [code]fill[/code], opaque.
##
## What more than one monster draws or works out has its home here, for a script to call, not
## copy: [method rect] (a row too), [method on_body], [method mock] (its clock stretched to its
## blow), [method luck_of], [method strand_length], [method cot] and [method angle_span] (a swept
## band), [method draw_strand], [method draw_wave] (a slime's [method _draw_ripple]),
## [method draw_smoke], [method draw_halo] (on a [MonsterRing]) and [method draw_bead]. One that
## differs is the script's own, named for what it does.

enum Bit {
	GOO,  ## Falls, sticks to the floor and cools.
	MOTE,  ## Rises.
	SPARK,  ## Falls a little, hot, then its colour, then dim.
	SHARD,  ## A black chip that bounces.
}

const DIR: String = "res://game/entities/monsters/"
## The most bits one monster has at once: a new one ends the oldest.
const MOST_BITS: int = 32

## True to keep what [method dot] and [method rect] drew since [member drawn] was last cleared
## (tests).
var recording: bool = false
## The colours, and the places, drawn while [member recording].
var drawn: PackedColorArray = []
var drawn_at: PackedVector2Array = []


## [code]<id>_moves.gd[/code]'s script, made new for one monster; null when the monster has none.
static func of(monster_id: StringName) -> MonsterMoves:
	var path: String = "%s%s_moves.gd" % [DIR, monster_id]
	if not ResourceLoader.exists(path):
		return null
	var script: GDScript = load(path) as GDScript
	if script == null:
		return null
	return script.new() as MonsterMoves


## 0 before [param a], eased out to 1 at [param b], eased in back to 0 at [param c] (the mock-up's
## bump).
static func bump(u: float, a: float, b: float, c: float) -> float:
	var rise: float = seg(a, b, u)
	var fall: float = seg(b, c, u)
	return (1.0 - (1.0 - rise) * (1.0 - rise)) * (1.0 - fall * fall)


## How far [param u] is from [param a] to [param b], 0 to 1.
static func seg(a: float, b: float, u: float) -> float:
	return clampf((u - a) / (b - a), 0.0, 1.0)


## A sheet pixel's middle on the body posed by [param form], about [param pivot]: what
## [method MonsterBody.at_pixel] gives for a part that never turns, with the transform taken once.
static func on_body(form: Transform2D, pixel: Vector2, pivot: Vector2) -> Vector2:
	return (form * (pixel + Vector2(0.5, 0.5) - pivot)).floor()


## The mock-up's [code]u[/code] for the game's [param u], for a script whose [method lead] is
## [param leads] and whose blow lands at [param lands] on the mock-up's clock: the wind-up from
## [code]2.0 - leads[/code] to 2.0 stretched over the way to [param lands], what follows
## [param lands] less 2.0 later.
static func mock(u: float, leads: float, lands: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + lands - 2.0
	var start: float = 2.0 - leads
	return start + (u - start) * (lands - start) / (2.0 - start)


## A number from 0 to 1 that [param seed_at] always gives, and its neighbours do not.
static func luck_of(seed_at: float) -> float:
	return fposmod(sin(seed_at * 12.9898) * 43758.5453, 1.0)


## How many pixels a strand of [param most] at most hangs, [param run] (0 to 1) of its way.
static func strand_length(run: float, most: int) -> int:
	return 1 + floori(run * most)


## The cotangent of [param degrees]; 0 for none, where [method angle_span] never asks it.
static func cot(degrees: float) -> float:
	return 1.0 / tan(deg_to_rad(degrees)) if degrees != 0.0 else 0.0


## The columns of row [param y] (from a middle) whose angle lies from [param low] to
## [param high] degrees (0 forward, negative up), whose cotangents are [param low_cot] and
## [param high_cot] (taken once a draw): along a row above the middle the angle rises with x,
## below it falls. An open side is infinite; none is an empty span (x past y).
static func angle_span(y: int, low: float, high: float, low_cot: float, high_cot: float) -> Vector2:
	var span := Vector2(-INF, INF)
	if y < 0:
		if low >= 0.0:
			return Vector2(INF, -INF)
		span.x = y * low_cot
		if high < 0.0:
			span.y = y * high_cot
	elif y > 0:
		if high <= 0.0:
			return Vector2(INF, -INF)
		span.x = y * high_cot
		if low > 0.0:
			span.y = y * low_cot
	elif low > 0.0 or high < 0.0:
		return Vector2(INF, -INF)
	else:
		span.x = 0.0
	return span


## How many pixels above its feet it floats.
func hover() -> float:
	return 0.0


## Pixels the body rises on each step of a walk on the floor.
func hop() -> float:
	return 1.5


## How long before its blow its wind-up begins, on the mock-up's clock.
func lead() -> float:
	return 0.5


## How long after its blow its move goes on, on the mock-up's clock.
func tail() -> float:
	return 0.5


## Sets [param body]'s pose: every frame it is seen alive, but for one resting in a stun.
func pose(_body: MonsterBody) -> void:
	pass


## Told once, as its blow lands.
func landed(_body: MonsterBody) -> void:
	pass


## Draws its pieces on [param canvas], from the feet, in the sheet's pixels.
func draw(_body: MonsterBody, _canvas: CanvasItem) -> void:
	pass


## Draws one pixel of [param colour] at [param at] (floored to the whole pixel) on [param canvas]
## (on none, a test's, it is only recorded).
func dot(canvas: CanvasItem, at: Vector2, colour: Color) -> void:
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2.ONE), colour)
	if recording:
		drawn.append(colour)
		drawn_at.append(at.floor())


## Paints a rectangle on [param canvas] (if any) and records its pixels when recording.
func rect(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), size), colour)
	if recording:
		for y: int in int(size.y):
			for x: int in int(size.x):
				drawn.append(colour)
				drawn_at.append(at.floor() + Vector2(x, y))


## Draws a line of pixels from [param from] to [param to] in [param colour] on [param canvas].
func line(canvas: CanvasItem, from: Vector2, to: Vector2, colour: Color) -> void:
	var steps: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i: int in steps + 1:
		var share: float = float(i) / steps if steps > 0 else 0.0
		dot(canvas, from.lerp(to, share).round(), colour)


## A strand hanging from [param top], [param most] pixels at most, on a run of [param rate] a
## second from [param start] on [param t]: it stretches, thins past seven tenths of its run and
## lets go; its last pixel hot, the rest [param light]'s colour.
func draw_strand(
	canvas: CanvasItem,
	top: Vector2,
	t: float,
	rate: float,
	start: float,
	most: int,
	light: DeepglowTone
) -> void:
	var run: float = fposmod(t * rate + start, 1.0)
	var length: int = strand_length(run, most)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), light.hot if j == length - 1 else light.colour)


## A wave running both ways along the floor (row 0) from [param middle], a whole column,
## [param share] of its run: it reaches out to [param reach] either way, eased out, hot, its
## outer 4 pixels with [param light]'s colour on the row above, and opens a gap behind it.
func draw_wave(
	canvas: CanvasItem, share: float, middle: float, reach: float, light: DeepglowTone
) -> void:
	var out: float = reach * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = out - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(out)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(out - 4.0) + 1 if out >= 4.0 else 0
	_wave_runs(canvas, middle, gap, most, 0.0, light.hot)
	_wave_runs(canvas, middle, maxi(gap, edge), most, -1.0, light.colour)


## Smoke from its feet ([member MonsterBody.shift]) and [param high] pixels down, falling: a
## wisp [param rate] times a second from up to [param spread] either side, each dim for
## [param life] seconds, drifting back and wavering. Worked out from its clock alone.
func draw_smoke(
	body: MonsterBody, canvas: CanvasItem, rate: float, life: float, spread: float, high: float
) -> void:
	var slots: int = ceili(rate * life)
	var every: float = slots / rate
	var feet: Vector2 = body.shift.round() + Vector2(0.0, high)
	for i: int in slots:
		var cycle: float = body.t / every + float(i) / slots
		var age: float = fposmod(cycle, 1.0) * every
		if age >= life:
			continue
		var luck: float = luck_of(floorf(cycle) * 7.0 + i)
		var fall: float = 6.0 + 5.0 * fposmod(luck * 7.0, 1.0)
		var waver: float = sin(age * 3.0 + luck * TAU) * (1.0 + age * 2.0)
		var from: Vector2 = feet + Vector2((luck - 0.5) * 2.0 * spread, 0.0)
		dot(canvas, (from + Vector2(-2.0 * age + waver, fall * age)).round(), body.light.dim)


## A one-pixel ring about [param middle], [param share] of its life: it grows through
## [param ring]'s radii, eased out, and is dashed from [param dashed_from] of its life on.
func draw_halo(
	canvas: CanvasItem,
	ring: MonsterRing,
	middle: Vector2,
	share: float,
	dashed_from: float,
	colour: Color
) -> void:
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var radius: float = ring.radii.x + (ring.radii.y - ring.radii.x) * out
	var dashed: bool = share >= dashed_from
	# Packed arrays are shared, not copied, by a local.
	var starts: PackedInt32Array = ring.starts
	var far: PackedFloat32Array = ring.far
	var dash: PackedByteArray = ring.dash
	var places: PackedVector2Array = ring.at
	var last: int = starts.size() - 1
	var first: int = starts[clampi(floori(radius - 1.0), 0, last)]
	var end: int = starts[clampi(floori(radius) + 1, 0, last)]
	for i: int in range(first, end):
		if far[i] < radius - 1.0 or far[i] > radius:
			continue
		if not dashed or dash[i] == 1:
			dot(canvas, middle.round() + places[i], colour)


## A bead of light sliding down one side of a skin, hot, with a dim pixel behind it. [param skin]
## holds the body's leftmost and rightmost pixel, row by row from [param top_row]; [param bead]
## is the side (-1 the leftmost pixel, 1 the rightmost), the first and last row and the runs a
## second; [param start] where in its run it starts.
func draw_bead(
	body: MonsterBody,
	canvas: CanvasItem,
	skin: Array[Vector2i],
	top_row: int,
	bead: Vector4,
	start: float
) -> void:
	var first: int = int(bead.y) - top_row
	var count: int = int(bead.z) - int(bead.y) + 1
	var run: float = fposmod(body.t * bead.w + start, 1.0)
	var at: int = first + mini(count - 1, floori(run * count))
	for index: int in range(maxi(first, at - 1), at + 1):
		var edge: Vector2i = skin[index]
		var x: int = edge.x if bead.x < 0.0 else edge.y
		var colour: Color = body.light.hot if index == at else body.light.dim
		dot(canvas, body.at_pixel(&"body", Vector2i(x, top_row + index)), colour)


## The slimes' wave: the pixels of [method draw_wave], drawn a column at a time from the far
## left, each column's hot pixel and then the one above it. For a script to call, kept out of
## the public methods so [MonsterMoves] stays within its cap.
func _draw_ripple(
	canvas: CanvasItem, share: float, middle: float, reach: float, light: DeepglowTone
) -> void:
	var out: float = reach * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = out - 12.0 * (1.0 - share) - 2.0
	for x: int in range(-floori(out), floori(out) + 1):
		var off: float = absf(x)
		if off <= inner:
			continue
		dot(canvas, Vector2(middle + x, 0.0), light.hot)
		if off > out - 4.0:
			dot(canvas, Vector2(middle + x, -1.0), light.colour)


## The columns [param first] to [param last] pixels either side of [param middle] on row
## [param y]: one run when they meet in the middle.
func _wave_runs(
	canvas: CanvasItem, middle: float, first: int, last: int, y: float, colour: Color
) -> void:
	if first > last:
		return
	if first == 0:
		rect(canvas, Vector2(middle - last, y), Vector2(last * 2 + 1, 1.0), colour)
		return
	rect(canvas, Vector2(middle - last, y), Vector2(last - first + 1, 1.0), colour)
	rect(canvas, Vector2(middle + first, y), Vector2(last - first + 1, 1.0), colour)
