class_name MudGolemMoves
extends MonsterMoves
## The mud golem (docs/style-bible.md, "Monsters in Deepglow"): its arm sways and its head dips as
## it breathes; its chest glows, a hot disc that pulses, with a bead of light running down the
## crack and a strand hanging between its legs; bits fall off it. Its attack is an overhead slam:
## the arm goes up and over, the body leans back then forward, and at the blow a small wave runs
## along the floor in front of it with eleven shards.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the slam is lowest
## and furthest forward as the game's blow lands.
const LANDS: float = 2.05
## The chest's disc: its middle in the sheet.
const CHEST: Vector2i = Vector2i(18, 15)
## The chest's crack, top to bottom, the bead's runs a second and where in its run it starts.
const CRACK: Array[Vector2i] = [
	Vector2i(20, 12),
	Vector2i(19, 13),
	Vector2i(18, 14),
	Vector2i(17, 15),
	Vector2i(18, 16),
	Vector2i(18, 17),
	Vector2i(19, 18),
	Vector2i(18, 19),
	Vector2i(17, 20),
	Vector2i(16, 21),
	Vector2i(17, 22),
]
const BEAD_RATE: float = 0.5
const BEAD_SEED: float = 0.5
## The strand between its legs: where it hangs from, the most pixels it stretches, its run.
const STRAND: Vector2i = Vector2i(17, 23)
const STRAND_MOST: int = 6
const STRAND_RATE: float = 0.5
const STRAND_SEED: float = 0.0
## The arm's shoulder (its pivot) and a pixel of its fist, in the sheet.
const SHOULDER: Vector2i = Vector2i(28, 10)
const FIST: Vector2i = Vector2i(29, 28)
## Bits falling off it, so many a second, from how wide and how high over its feet.
const CRUMBS: float = 1.6
const CRUMB_WIDE: float = 18.0
const CRUMB_UP: Vector2 = Vector2(10.0, 20.0)
## The slam: how far ahead of its feet the wave runs from, how many shards it throws, and the
## wave's seconds and reach either way.
const SLAM_AHEAD: float = 14.0
const SHARDS: int = 11
const WAVE_LIFE: float = 0.5
const WAVE_REACH: float = 20.0

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and where along the floor its wave began; none
## before the first.
var _struck_at: float = -INF
var _wave_x: float = 0.0
var _strand_was: float = 0.0
## The chest's glow the slam adds, as last posed.
var _glow: float = 0.0


func lead() -> float:
	return 0.8


func tail() -> float:
	return 2.8 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var up: float = bump(u, 1.2, 1.85, 2.0)
	var down: float = bump(u, 1.95, 2.05, 2.8)
	var breath: float = sin(body.t * 1.6)
	body.part(&"arm", -(3.0 * breath + 125.0 * up - 22.0 * down))
	body.part(&"head", -(6.0 * up - 10.0 * down), Vector2(0.0, 1.0 if breath > 0.5 else 0.0))
	body.lean = -(6.0 * up - 11.0 * down)
	body.squash = Vector2(1.0, 1.0 + 0.02 * breath - 0.06 * down)
	body.shift = Vector2(4.0 * down - 2.0 * up, 0.0)
	_glow = up + down
	var feet: Vector2 = body.shift.round()
	if _rng.randf() < body.delta * CRUMBS:
		var at: Vector2 = (
			feet
			+ Vector2(
				_rng.randf_range(-0.5, 0.5) * CRUMB_WIDE, -_rng.randf_range(CRUMB_UP.x, CRUMB_UP.y)
			)
		)
		body.shed(MonsterMoves.Bit.SHARD, at.round(), Vector2.ZERO, 0.7)
	var run: float = fposmod(body.t * STRAND_RATE + STRAND_SEED, 1.0)
	if run < _strand_was:
		var end: Vector2 = body.at_pixel(&"body", STRAND) + Vector2(0.0, _length(_strand_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_strand_was = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_wave_x = roundf(body.shift.x + SLAM_AHEAD)
	for i: int in SHARDS:
		var at := Vector2(
			_wave_x + _rng.randf_range(-5.0, 5.0), body.shift.y - 2.0 - _rng.randf() * 6.0
		)
		var velocity := Vector2(_rng.randf_range(-50.0, 50.0), -30.0 - _rng.randf() * 60.0)
		body.shed(MonsterMoves.Bit.SHARD, at.round(), velocity, 0.5 + _rng.randf() * 0.4)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var glow: float = 0.5 + 0.5 * sin(body.t * 2.2) + _glow
	var radius: float = 0.8 + 0.7 * minf(1.5, glow)
	var middle: Vector2 = body.at_pixel(&"body", CHEST)
	var reach: int = ceili(radius)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if x * x + y * y <= radius * radius + 0.3:
				dot(canvas, middle + Vector2(x, y), light.hot)
	var run: float = fposmod(body.t * BEAD_RATE + BEAD_SEED, 1.0)
	var at: int = mini(CRACK.size() - 1, floori(run * CRACK.size()))
	for i: int in range(maxi(0, at - 1), at + 1):
		var colour: Color = light.hot if i == at else light.colour
		dot(canvas, body.at_pixel(&"body", CRACK[i]), colour)
	_draw_strand(body, canvas)
	var age: float = body.t - _struck_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)


## The strand between its legs: it stretches, thins past seven tenths of its run, and lets go.
func _draw_strand(body: MonsterBody, canvas: CanvasItem) -> void:
	var run: float = fposmod(body.t * STRAND_RATE + STRAND_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = body.at_pixel(&"body", STRAND)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), body.light.hot if j == length - 1 else body.light.colour)


## A wave running both ways along the floor from in front of it, [param share] of its run.
func _draw_wave(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var reach: float = WAVE_REACH * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = reach - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(reach)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(reach - 4.0) + 1 if reach >= 4.0 else 0
	_wave_runs(canvas, _wave_x, gap, most, 0.0, light.hot)
	_wave_runs(canvas, _wave_x, maxi(gap, edge), most, -1.0, light.colour)


## The columns [param first] to [param last] pixels either side of [param middle] on row
## [param y]: one run when they meet in the middle.
func _wave_runs(
	canvas: CanvasItem, middle: float, first: int, last: int, y: float, colour: Color
) -> void:
	if first > last:
		return
	if first == 0:
		_row(canvas, Vector2(middle - last, y), last * 2 + 1, colour)
		return
	_row(canvas, Vector2(middle - last, y), last - first + 1, colour)
	_row(canvas, Vector2(middle + first, y), last - first + 1, colour)


## A row of [param wide] pixels from [param at] in [param colour], drawn as one.
func _row(canvas: CanvasItem, at: Vector2, wide: int, colour: Color) -> void:
	if wide <= 0:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2(wide, 1)), colour)
	if recording:
		for x: int in wide:
			drawn.append(colour)
			drawn_at.append(at.floor() + Vector2(x, 0.0))


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


static func _length(run: float) -> int:
	return 1 + floori(run * STRAND_MOST)
