class_name MonsterPieces
extends RefCounted
## The pieces more than one monster's script draws (a strand, a wave along the floor, smoke,
## a halo, a bead down its skin), each drawn for [param moves] with its [method MonsterMoves.dot]
## and [method MonsterMoves.rect], so what it draws is recorded as the script's own. A script
## calls these, never a copy (the [code]harness[/code] step holds it); one that differs is the
## script's own, named for what it does.


## A strand hanging from [param top], [param most] pixels at most, on a run of [param rate] a
## second from [param start] on [param t]: it stretches, thins past seven tenths of its run and
## lets go; its last pixel hot, the rest [param light]'s colour.
static func strand(
	moves: MonsterMoves,
	canvas: CanvasItem,
	top: Vector2,
	t: float,
	rate: float,
	start: float,
	most: int,
	light: DeepglowTone
) -> void:
	var run: float = fposmod(t * rate + start, 1.0)
	var length: int = MonsterMoves.strand_length(run, most)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		moves.dot(canvas, top + Vector2(0.0, j), light.hot if j == length - 1 else light.colour)


## A wave running both ways along the floor (row 0) from [param middle], a whole column,
## [param share] of its run: it reaches out to [param reach] either way, eased out, hot, its
## outer 4 pixels with [param light]'s colour on the row above, and opens a gap behind it.
static func wave(
	moves: MonsterMoves,
	canvas: CanvasItem,
	share: float,
	middle: float,
	reach: float,
	light: DeepglowTone
) -> void:
	var out: float = reach * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = out - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(out)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(out - 4.0) + 1 if out >= 4.0 else 0
	_runs_either_side(moves, canvas, middle, gap, most, 0.0, light.hot)
	_runs_either_side(moves, canvas, middle, maxi(gap, edge), most, -1.0, light.colour)


## Smoke from its feet ([member MonsterBody.shift]) and [param high] pixels down, falling: a
## wisp [param rate] times a second from up to [param spread] either side, each dim for
## [param life] seconds, drifting back and wavering. Worked out from its clock alone.
static func smoke(
	moves: MonsterMoves,
	body: MonsterBody,
	canvas: CanvasItem,
	rate: float,
	life: float,
	spread: float,
	high: float
) -> void:
	var slots: int = ceili(rate * life)
	var every: float = slots / rate
	var feet: Vector2 = body.shift.round() + Vector2(0.0, high)
	for i: int in slots:
		var cycle: float = body.t / every + float(i) / slots
		var age: float = fposmod(cycle, 1.0) * every
		if age >= life:
			continue
		var luck: float = MonsterMoves.luck_of(floorf(cycle) * 7.0 + i)
		var fall: float = 6.0 + 5.0 * fposmod(luck * 7.0, 1.0)
		var waver: float = sin(age * 3.0 + luck * TAU) * (1.0 + age * 2.0)
		var from: Vector2 = feet + Vector2((luck - 0.5) * 2.0 * spread, 0.0)
		moves.dot(canvas, (from + Vector2(-2.0 * age + waver, fall * age)).round(), body.light.dim)


## A one-pixel ring about [param middle], [param share] of its life: it grows through
## [param ring]'s radii, eased out, and is dashed from [param dashed_from] of its life on.
static func halo(
	moves: MonsterMoves,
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
			moves.dot(canvas, middle.round() + places[i], colour)


## A bead of light sliding down one side of a skin, hot, with a dim pixel behind it. [param skin]
## holds the body's leftmost and rightmost pixel, row by row from [param top_row]; [param which]
## is the side (-1 the leftmost pixel, 1 the rightmost), the first and last row and the runs a
## second; [param start] where in its run it starts.
static func bead(
	moves: MonsterMoves,
	body: MonsterBody,
	canvas: CanvasItem,
	skin: Array[Vector2i],
	top_row: int,
	which: Vector4,
	start: float
) -> void:
	var first: int = int(which.y) - top_row
	var count: int = int(which.z) - int(which.y) + 1
	var run: float = fposmod(body.t * which.w + start, 1.0)
	var at: int = first + mini(count - 1, floori(run * count))
	for index: int in range(maxi(first, at - 1), at + 1):
		var edge: Vector2i = skin[index]
		var x: int = edge.x if which.x < 0.0 else edge.y
		var colour: Color = body.light.hot if index == at else body.light.dim
		moves.dot(canvas, body.at_pixel(&"body", Vector2i(x, top_row + index)), colour)


## The slimes' wave: the pixels of [method wave], drawn a column at a time from the far
## left, each column's hot pixel and then the one above it.
static func ripple(
	moves: MonsterMoves,
	canvas: CanvasItem,
	share: float,
	middle: float,
	reach: float,
	light: DeepglowTone
) -> void:
	var out: float = reach * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = out - 12.0 * (1.0 - share) - 2.0
	for x: int in range(-floori(out), floori(out) + 1):
		var off: float = absf(x)
		if off <= inner:
			continue
		moves.dot(canvas, Vector2(middle + x, 0.0), light.hot)
		if off > out - 4.0:
			moves.dot(canvas, Vector2(middle + x, -1.0), light.colour)


## The columns [param first] to [param last] pixels either side of [param middle] on row
## [param y]: one run when they meet in the middle.
static func _runs_either_side(
	moves: MonsterMoves,
	canvas: CanvasItem,
	middle: float,
	first: int,
	last: int,
	y: float,
	colour: Color
) -> void:
	if first > last:
		return
	if first == 0:
		moves.rect(canvas, Vector2(middle - last, y), Vector2(last * 2 + 1, 1.0), colour)
		return
	moves.rect(canvas, Vector2(middle - last, y), Vector2(last - first + 1, 1.0), colour)
	moves.rect(canvas, Vector2(middle + first, y), Vector2(last - first + 1, 1.0), colour)
