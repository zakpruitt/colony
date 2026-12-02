class_name DeepHorrorMoves
extends MonsterMoves
## The deep horror (docs/style-bible.md, "Monsters in Deepglow") floats 4 pixels up and breathes;
## its four tentacles sway, each out of step; its big eye is a pale disc whose pupil looks left
## and right, and six small eyes open and shut each in its own time; it drools from under its
## mouth and two tentacles drip. Its attack: it swells and rises, the tentacles draw together, the
## big eye brightens and every small eye opens; at the blow a big halo and six rays fan forward.

const HOVER: float = 4.0
const TENTACLES: Array[StringName] = [&"t1", &"t2", &"t3", &"t4"]
## The big eye: its middle on the body, its radius, its pupil's radius, and the radius its middle
## burns hot to as it brightens.
const EYE: Vector2i = Vector2i(20, 12)
const EYE_RADIUS: float = 3.3
const PUPIL_RADIUS: float = 1.4
const EYE_HOT_RADIUS: float = 2.3
## The six small eyes on the body, and each one's own phase.
const SMALL_EYES: Array[Vector2i] = [
	Vector2i(25, 8),
	Vector2i(14, 7),
	Vector2i(11, 13),
	Vector2i(26, 15),
	Vector2i(16, 17),
	Vector2i(21, 6)
]
const EYE_PHASES: PackedFloat32Array = [0.3, 1.9, 3.1, 4.4, 5.2, 2.5]
## The drool from under its mouth, and the drips off two tentacles' tips: where, the most pixels,
## the runs and their starts.
const MOUTH: Vector2i = Vector2i(18, 25)
const MOUTH_MOST: int = 5
const MOUTH_RATE: float = 0.4
const MOUTH_SEED: float = 0.0
const DRIPS: Array[StringName] = [&"t1", &"t4"]
const DRIP_AT: Array[Vector2i] = [Vector2i(27, 34), Vector2i(9, 34)]
const DRIP_MOST: int = 2
const DRIP_RATES: PackedFloat32Array = [0.7, 0.55]
const DRIP_SEEDS: PackedFloat32Array = [0.3, 0.8]
## Goo dropping off its underside: so many a second, from how high over its feet, how wide.
const GOO: float = 1.5
const GOO_FROM: float = -6.0
const GOO_WIDE: float = 9.0
## At the blow: the halo's middle over its feet (less the hover), its life and radius from first
## to last; the rays' start, how many, their speed and life.
const HALO_AT: Vector2 = Vector2(0.0, -20.0)
const HALO_LIFE: float = 0.6
const HALO_RADII: Vector2 = Vector2(8.0, 38.0)
const HALO_DASHED: float = 0.6
const DASHES: int = 24
const RAY_FROM: Vector2 = Vector2(4.0, -20.0)
const RAYS: int = 6
const RAY_SPEED: float = 60.0
const RAY_LIFE: float = 0.35

## Every place a ring about its middle can hold, nearer distances first, with its distance and
## whether it is lit once the ring is dashed; and the big eye's disc, its hot middle and its
## pupil, each as rows (first column, row, width): worked out as the first horror is made.
static var _ring_at: PackedVector2Array = []
static var _ring_far: PackedFloat32Array = []
static var _ring_dash: PackedByteArray = []
## Where in those the places [code]k[/code] to [code]k + 1[/code] pixels out begin, by
## [code]k[/code].
static var _ring_starts: PackedInt32Array = []
static var _eye_rows: PackedVector3Array = []
static var _hot_rows: PackedVector3Array = []
static var _pupil_rows: PackedVector3Array = []
## The sheet's pivot: a pixel of the body (which has no pivot of its own) stands where the
## figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE
static var _fill: Color = Color.BLACK

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and its posed feet then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
## Each ray's length for the last blow, drawn as it lands.
var _ray_lengths: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _mouth_was: float = 0.0
var _drips_were: PackedFloat32Array = [0.0, 0.0]
## How far its eyes are open for the attack, as last posed.
var _open: float = 0.0


func _init() -> void:
	if _ring_at.is_empty():
		_work_out_ring()
		_eye_rows = _disc(EYE_RADIUS)
		_hot_rows = _disc(EYE_HOT_RADIUS)
		_pupil_rows = _disc(PUPIL_RADIUS)
		_fill = Deepglow.colour(&"fill")
	if _pivot.x < 0.0:
		_pivot = Vector2(
			PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/deep_horror.png").pivot
		)


func hover() -> float:
	return HOVER


func lead() -> float:
	return 0.7


func tail() -> float:
	return 0.6


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var t: float = body.t
	_open = bump(body.u, 1.3, 1.9, 2.6)
	for i: int in TENTACLES.size():
		var step: float = i + 1 - 2.5
		# The attack adds to the rest's inward splay, so the tips draw together.
		var turn: float = sin(t * 2.2 + (i + 1) * 1.1) * 16.0 + step * (6.0 + 8.0 * _open)
		body.part(TENTACLES[i], -turn)
	var breath: float = sin(t * 1.6)
	body.shift = Vector2(0.0, breath * 2.5 - 3.0 * _open)
	body.squash = Vector2(1.0 + breath * 0.03 + 0.08 * _open, 1.0 - breath * 0.03 + 0.06 * _open)
	if _rng.randf() < body.delta * GOO:
		var at: Vector2 = body.shift.round() + Vector2(0.0, GOO_FROM - HOVER)
		at.x += _rng.randf_range(-GOO_WIDE, GOO_WIDE)
		body.shed(MonsterMoves.Bit.GOO, at.round(), Vector2.ZERO, 1.2)
	var mouth: float = fposmod(t * MOUTH_RATE + MOUTH_SEED, 1.0)
	if mouth < _mouth_was and _open < 0.4:
		var end: Vector2 = body.at_pixel(&"body", MOUTH)
		body.shed(
			MonsterMoves.Bit.GOO,
			end + Vector2(0.0, _length(_mouth_was, MOUTH_MOST)),
			Vector2(0.0, 10.0),
			1.6
		)
	_mouth_was = mouth
	for i: int in DRIPS.size():
		var run: float = fposmod(t * DRIP_RATES[i] + DRIP_SEEDS[i], 1.0)
		if run < _drips_were[i]:
			var end: Vector2 = body.at_pixel(DRIPS[i], DRIP_AT[i])
			end.y += _length(_drips_were[i], DRIP_MOST)
			body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
		_drips_were[i] = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_struck_from = body.shift.round() + Vector2(0.0, -HOVER)
	for i: int in RAYS:
		_ray_lengths[i] = 10.0 + _rng.randf() * 8.0


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var t: float = body.t
	var form: Transform2D = body.figure()
	_draw_eye(body, canvas, _on_body(form, EYE))
	for i: int in SMALL_EYES.size():
		if _eye_open(i, t):
			var at: Vector2 = _on_body(form, SMALL_EYES[i])
			_row(canvas, at + Vector2(-1.0, 0.0), 1, light.colour)
			_row(canvas, at, 1, light.hot)
	if _open < 0.4:
		_draw_strand(canvas, _on_body(form, MOUTH), t, MOUTH_RATE, MOUTH_SEED, MOUTH_MOST, light)
	for i: int in DRIPS.size():
		var tip: Vector2 = body.at_pixel(DRIPS[i], DRIP_AT[i])
		_draw_strand(canvas, tip, t, DRIP_RATES[i], DRIP_SEEDS[i], DRIP_MOST, light)
	var age: float = t - _struck_at
	if age >= 0.0 and age < RAY_LIFE:
		_draw_rays(canvas, age, light)
	if age >= 0.0 and age < HALO_LIFE:
		_draw_halo(canvas, _struck_from + HALO_AT, age / HALO_LIFE, light.colour)


## How many of its small eyes are open in [param body] as last posed.
func open_eyes(body: MonsterBody) -> int:
	var found: int = 0
	for i: int in SMALL_EYES.size():
		found += 1 if _eye_open(i, body.t) else 0
	return found


## Which way ray [param index] points, as the sheet faces: they fan forward.
static func ray_way(index: int) -> Vector2:
	var angle: float = PI * (0.75 + index * 0.1)
	return Vector2(-cos(angle), sin(angle))


## True while small eye [param index] is open at [param t]: always in the attack.
func _eye_open(index: int, t: float) -> bool:
	return _open >= 0.5 or sin(t * 1.3 + EYE_PHASES[index] * 3.0) >= 0.1


## The big eye: a pale disc, hot within as it brightens, a black pupil looking left and right
## and a glint.
func _draw_eye(body: MonsterBody, canvas: CanvasItem, middle: Vector2) -> void:
	var light: DeepglowTone = body.light
	_rows(canvas, middle, _eye_rows, light.colour)
	if _open > 0.5:
		_rows(canvas, middle, _hot_rows, light.hot)
	var look: float = roundf(sin(body.t * 0.8) * 1.2)
	_rows(canvas, middle + Vector2(1.0 - look, 0.0), _pupil_rows, _fill)
	_row(canvas, middle + Vector2(2.0 - look, -1.0), 1, light.hot)


## [param rows] (first column, row, width) about [param middle] in [param colour].
func _rows(canvas: CanvasItem, middle: Vector2, rows: PackedVector3Array, colour: Color) -> void:
	for row: Vector3 in rows:
		_row(canvas, middle + Vector2(row.x, row.y), int(row.z), colour)


## A row of [param wide] pixels from [param at] in [param colour], drawn as one.
func _row(canvas: CanvasItem, at: Vector2, wide: int, colour: Color) -> void:
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2(wide, 1)), colour)
	if recording:
		for x: int in wide:
			drawn.append(colour)
			drawn_at.append(at.floor() + Vector2(x, 0.0))


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, worked out with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2i) -> Vector2:
	return (form * (Vector2(pixel) + Vector2(0.5, 0.5) - _pivot)).floor()


## A strand hanging from [param top]: it stretches, thins past seven tenths of its run, and lets go.
func _draw_strand(
	canvas: CanvasItem,
	top: Vector2,
	t: float,
	rate: float,
	start: float,
	most: int,
	light: DeepglowTone
) -> void:
	var run: float = fposmod(t * rate + start, 1.0)
	var length: int = _length(run, most)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), light.hot if j == length - 1 else light.colour)


## The six rays [param age] seconds after the blow: each a streak running out from its start,
## hot at first.
func _draw_rays(canvas: CanvasItem, age: float, light: DeepglowTone) -> void:
	var share: float = age / RAY_LIFE
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var colour: Color = light.hot if share < 0.4 else light.colour
	for i: int in RAYS:
		var way: Vector2 = ray_way(i)
		var from: Vector2 = _struck_from + RAY_FROM + way * RAY_SPEED * age
		var length: float = _ray_lengths[i]
		line(
			canvas,
			(from + way * length * out * 0.8).round(),
			(from + way * length * (0.3 + out)).round(),
			colour
		)


## A one-pixel ring about [param middle] [param share] of its life, growing, dashed late on.
func _draw_halo(canvas: CanvasItem, middle: Vector2, share: float, colour: Color) -> void:
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var radius: float = HALO_RADII.x + (HALO_RADII.y - HALO_RADII.x) * out
	var dashed: bool = share >= HALO_DASHED
	var last: int = _ring_starts.size() - 1
	var first: int = _ring_starts[clampi(floori(radius - 1.0), 0, last)]
	var end: int = _ring_starts[clampi(floori(radius) + 1, 0, last)]
	for i: int in range(first, end):
		if _ring_far[i] < radius - 1.0 or _ring_far[i] > radius:
			continue
		if not dashed or _ring_dash[i] == 1:
			dot(canvas, middle.round() + _ring_at[i], colour)


## The rows (first column, row, width) of a disc of [param radius] about its middle.
static func _disc(radius: float) -> PackedVector3Array:
	var found: PackedVector3Array = []
	var reach: int = ceili(radius)
	for y: int in range(-reach, reach + 1):
		var first: int = reach + 1
		var last: int = -reach - 1
		for x: int in range(-reach, reach + 1):
			if x * x + y * y <= radius * radius + 0.3:
				first = mini(first, x)
				last = maxi(last, x)
		if first <= last:
			found.append(Vector3(first, y, last - first + 1))
	return found


## The places of [method _draw_halo], for every radius it grows through, grouped by whole
## distance: two passes over the square, counting each distance's places and then setting them.
static func _work_out_ring() -> void:
	var most: int = ceili(HALO_RADII.y) + 1
	var counts: PackedInt32Array = []
	counts.resize(most + 2)
	counts.fill(0)
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var far: float = Vector2(x, y).length()
			if far <= HALO_RADII.y and far >= HALO_RADII.x - 1.0:
				counts[floori(far) + 1] += 1
	_ring_starts.resize(most + 2)
	_ring_starts.fill(0)
	for k: int in range(1, most + 2):
		_ring_starts[k] = _ring_starts[k - 1] + counts[k]
	var size: int = _ring_starts[most + 1]
	_ring_at.resize(size)
	_ring_far.resize(size)
	_ring_dash.resize(size)
	var next: PackedInt32Array = _ring_starts.duplicate()
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var far: float = Vector2(x, y).length()
			if far <= HALO_RADII.y and far >= HALO_RADII.x - 1.0:
				var index: int = next[floori(far)]
				next[floori(far)] += 1
				_ring_at[index] = Vector2(x, y)
				_ring_far[index] = far
				var around: float = (rad_to_deg(atan2(x, -y)) + 180.0) / 360.0
				_ring_dash[index] = 1 if floori(around * DASHES) % 2 == 1 else 0


static func _length(run: float, most: int) -> int:
	return 1 + floori(run * most)
