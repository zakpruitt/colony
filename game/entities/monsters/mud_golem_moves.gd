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
## How long before its blow its wind-up begins, on the mock-up's clock.
const LEAD: float = 0.8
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
## Where along the floor its last blow's wave began.
var _wave_x: float = 0.0
var _strand_was: float = 0.0
## The chest's glow the slam adds, as last posed.
var _glow: float = 0.0


func lead() -> float:
	return LEAD


func tail() -> float:
	return 2.8 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = mock(body.u, LEAD, LANDS)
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
		var end: Vector2 = (
			body.at_pixel(&"body", STRAND) + Vector2(0.0, strand_length(_strand_was, STRAND_MOST))
		)
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_strand_was = run


func landed(body: MonsterBody) -> void:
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
	MonsterPieces.strand(
		self,
		canvas,
		body.at_pixel(&"body", STRAND),
		body.t,
		STRAND_RATE,
		STRAND_SEED,
		STRAND_MOST,
		body.light
	)
	var age: float = body.struck
	if age >= 0.0 and age < WAVE_LIFE:
		MonsterPieces.wave(self, canvas, age / WAVE_LIFE, _wave_x, WAVE_REACH, light)
