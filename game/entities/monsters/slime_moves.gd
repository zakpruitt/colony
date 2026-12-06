class_name SlimeMoves
extends MonsterMoves
## The slime (docs/style-bible.md, "Monsters in Deepglow"): it breathes, three dim bubbles rise
## in it, two beads slide down its skin and a drop of goo falls from it now and then. Its attack
## is a crouch, a hop and a squashed landing that sends a small wave along the floor and throws
## up goo.

## Seconds between two drops of goo, at least and at most: about 0.8 a second.
const DRIP_EVERY: Vector2 = Vector2(0.6, 1.9)
## Where a drop falls from, either side of the feet.
const DRIP_AT: Vector2 = Vector2(8.0, -4.0)
## How many drops the landing throws up.
const SPLASH: int = 7
## Seconds a wave runs, and how far either way it reaches.
const WAVE_LIFE: float = 0.5
const WAVE_REACH: float = 20.0
## Where the mock-up's clock lands the hop: its wind-up runs on to here and the rest comes this
## much later than the blow, so the slime comes down as its blow lands.
const LANDS: float = 2.1
## The bubbles: their column in the sheet and where in their rise each starts.
const BUBBLE_X: Array[int] = [19, 16, 8]
const BUBBLE_SEED: Array[float] = [0.0, 0.37, 0.74]
## The sheet's body, row by row from its top row, as its leftmost and rightmost pixel.
const TOP_ROW: int = 10
const SKIN: Array[Vector2i] = [
	Vector2i(10, 13),
	Vector2i(8, 15),
	Vector2i(7, 16),
	Vector2i(6, 17),
	Vector2i(5, 18),
	Vector2i(4, 18),
	Vector2i(4, 19),
	Vector2i(4, 19),
	Vector2i(3, 20),
	Vector2i(3, 20),
	Vector2i(3, 20),
	Vector2i(3, 20),
	Vector2i(3, 20),
	Vector2i(4, 19),
]
## The two beads: the side (-1 the leftmost pixel, 1 the rightmost), the first and last row,
## the runs a second and where in its run each starts.
const BEADS: Array[Vector4] = [Vector4(-1, 11, 23, 0.42), Vector4(1, 13, 23, 0.31)]
const BEAD_SEED: Array[float] = [0.1, 0.62]

var _rng: RandomNumberGenerator
var _drip_in: float = 0.0
## The game's clock when its last wave began, and where along the floor; none before the first.
var _wave_at: float = -INF
var _wave_x: float = 0.0


func hop() -> float:
	return 3.0


func lead() -> float:
	return 0.65


func tail() -> float:
	return 0.8


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
		_drip_in = _rng.randf_range(DRIP_EVERY.x, DRIP_EVERY.y)
	var u: float = _mock(body.u)
	var breath: float = sin(body.t * 5.0)
	var bounce: float = bump(u, 1.75, 2.0, 2.3)
	var crouch: float = bump(u, 1.35, 1.75, 1.85)
	var land: float = bump(u, 2.1, 2.16, 2.5)
	body.squash = Vector2(
		1.0 - 0.07 * breath + 0.22 * crouch - 0.12 * bounce + 0.2 * land,
		1.0 + 0.08 * breath - 0.28 * crouch + 0.2 * bounce - 0.22 * land
	)
	body.shift = Vector2(8.0 * bump(u, 1.75, 2.1, 2.8), -11.0 * sin(PI * seg(1.75, 2.1, u)))
	_drip_in -= body.delta
	if _drip_in <= 0.0:
		_drip_in = _rng.randf_range(DRIP_EVERY.x, DRIP_EVERY.y)
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var at: Vector2 = body.shift.round() + Vector2(side * DRIP_AT.x, DRIP_AT.y)
		body.shed(MonsterMoves.Bit.GOO, at, Vector2.ZERO, 1.4)


func landed(body: MonsterBody) -> void:
	_wave_at = body.t
	_wave_x = roundf(body.shift.x)
	for i: int in SPLASH:
		var at := Vector2(body.shift.x + _rng.randf_range(-8.0, 8.0), body.shift.y - 3.0)
		var velocity := Vector2(_rng.randf_range(-45.0, 45.0), -50.0 - _rng.randf() * 50.0)
		body.shed(MonsterMoves.Bit.GOO, at.round(), velocity, 1.2)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	for i: int in BUBBLE_X.size():
		var rise: float = fposmod(body.t * 0.5 + BUBBLE_SEED[i], 1.0)
		if rise < 0.85:
			var row: int = floori(12.0 - rise * 7.0)
			dot(canvas, body.at_pixel(&"body", Vector2i(BUBBLE_X[i], row)), light.dim)
	for i: int in BEADS.size():
		_draw_bead(body, canvas, BEADS[i], BEAD_SEED[i])
	var age: float = body.t - _wave_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)


## A bead of light sliding down one side of the skin, hot, with a dim pixel behind it.
func _draw_bead(body: MonsterBody, canvas: CanvasItem, bead: Vector4, start: float) -> void:
	var first: int = int(bead.y) - TOP_ROW
	var count: int = int(bead.z) - int(bead.y) + 1
	var run: float = fposmod(body.t * bead.w + start, 1.0)
	var at: int = first + mini(count - 1, floori(run * count))
	for index: int in range(maxi(first, at - 1), at + 1):
		var edge: Vector2i = SKIN[index]
		var x: int = edge.x if bead.x < 0.0 else edge.y
		var colour: Color = body.light.hot if index == at else body.light.dim
		dot(canvas, body.at_pixel(&"body", Vector2i(x, TOP_ROW + index)), colour)


## A small wave running both ways along the floor from where it landed, [param share] of its run.
func _draw_wave(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var reach: float = WAVE_REACH * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = reach - 12.0 * (1.0 - share) - 2.0
	for x: int in range(-floori(reach), floori(reach) + 1):
		var off: float = absf(x)
		if off <= inner:
			continue
		dot(canvas, Vector2(_wave_x + x, 0.0), light.hot)
		if off > reach - 4.0:
			dot(canvas, Vector2(_wave_x + x, -1.0), light.colour)


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)
