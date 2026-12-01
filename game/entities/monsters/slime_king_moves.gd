class_name SlimeKingMoves
extends MonsterMoves
## The Slime King (docs/style-bible.md, "Monsters in Deepglow"): it breathes; its crown bobs and
## rocks over it; five dim bubbles rise in it, three dim motes circle its core and three beads run
## down its flanks; goo drips along its width and motes rise off the crown. Its attack is a jump:
## it crouches, jumps up and forward, the crown lifting a pixel more at the top, and comes down on
## the blow with a wave along the floor both ways and twelve goo thrown up.

## Where the mock-up's clock lands the jump: its wind-up runs on to here and the rest comes this
## much later than the blow, so the King comes down as its blow lands.
const LANDS: float = 2.15
## How many goo the landing throws, from how wide; seconds a wave runs and how far either way.
const SPLASH: int = 12
const SPLASH_WIDE: float = 36.0
const WAVE_LIFE: float = 0.5
const WAVE_REACH: float = 40.0
## Goo dripping along its width and motes rising off the crown, each so many a second, from
## where about its feet, and how wide.
const DRIPS: float = 1.6
const DRIP_AT: Vector2 = Vector2(0.0, -6.0)
const DRIP_WIDE: float = 38.0
const MOTES: float = 2.0
const MOTE_AT: Vector2 = Vector2(0.0, -36.0)
const MOTE_WIDE: float = 8.0
## The bubbles: the first one's column and the step to the next, the row they rise from, and
## how far each rises (a third of them further).
const BUBBLES: int = 5
const BUBBLE_X: int = 39
const BUBBLE_STEP: int = -6
const BUBBLE_FROM: int = 42
## The motes about its core: its middle in the sheet, how far across and up they swing, and how
## fast they go round.
const CORE: Vector2 = Vector2(14.0, 35.0)
const CORE_REACH: Vector2 = Vector2(8.0, 6.0)
const CORE_SPEED: float = 1.3
## The sheet's body, row by row from its top row, as its leftmost and rightmost pixel.
const TOP_ROW: int = 17
const SKIN: Array[Vector2i] = [
	Vector2i(23, 23),
	Vector2i(17, 29),
	Vector2i(14, 32),
	Vector2i(12, 34),
	Vector2i(11, 35),
	Vector2i(10, 36),
	Vector2i(9, 37),
	Vector2i(8, 38),
	Vector2i(7, 39),
	Vector2i(7, 39),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(5, 41),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(6, 40),
	Vector2i(4, 42),
	Vector2i(3, 43),
	Vector2i(2, 44),
	Vector2i(2, 44),
	Vector2i(2, 44),
	Vector2i(3, 43),
	Vector2i(4, 42),
	Vector2i(6, 40),
	Vector2i(8, 38),
]
## The three beads: the side (-1 the leftmost pixel, 1 the rightmost), the first and last row,
## the runs a second and where in its run each starts.
const BEADS: Array[Vector4] = [
	Vector4(-1, 19, 45, 0.26), Vector4(-1, 24, 45, 0.19), Vector4(1, 20, 45, 0.22)
]
const BEAD_SEED: Array[float] = [0.0, 0.55, 0.35]

var _rng: RandomNumberGenerator
## The game's clock when its last wave began, and where along the floor; none before the first.
var _wave_at: float = -INF
var _wave_x: float = 0.0


func lead() -> float:
	return 0.7


func tail() -> float:
	return 3.0 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var breath: float = sin(body.t * 3.4)
	var crouch: float = bump(u, 1.3, 1.7, 1.8)
	var jump: float = sin(PI * seg(1.7, LANDS, u))
	body.squash = Vector2(
		1.0 - 0.04 * breath + 0.14 * crouch - 0.08 * jump,
		1.0 + 0.05 * breath - 0.2 * crouch + 0.12 * jump
	)
	body.shift = Vector2(5.0 * bump(u, 1.7, LANDS, 3.0), -14.0 * jump)
	var bob: float = roundf(1.5 * sin(body.t * 2.2) - jump)
	body.part(&"crown", -4.0 * sin(body.t * 1.4), Vector2(0.0, bob))
	var feet: Vector2 = body.shift.round()
	if _rng.randf() < body.delta * DRIPS:
		var at: Vector2 = feet + DRIP_AT + Vector2(_rng.randf_range(-0.5, 0.5) * DRIP_WIDE, 0.0)
		body.shed(MonsterMoves.Bit.GOO, at.round(), Vector2.ZERO, 1.6)
	if _rng.randf() < body.delta * MOTES:
		var at: Vector2 = feet + MOTE_AT + Vector2(_rng.randf_range(-0.5, 0.5) * MOTE_WIDE, 0.0)
		body.shed(MonsterMoves.Bit.MOTE, at.round(), Vector2(0.0, -8.0), 0.7)


func landed(body: MonsterBody) -> void:
	_wave_at = body.t
	_wave_x = roundf(body.shift.x)
	for i: int in SPLASH:
		var spread: float = _rng.randf_range(-0.5, 0.5) * SPLASH_WIDE
		var at := Vector2(body.shift.x + spread, body.shift.y - 4.0)
		var velocity := Vector2(_rng.randf_range(-65.0, 65.0), -60.0 - _rng.randf() * 70.0)
		body.shed(MonsterMoves.Bit.GOO, at.round(), velocity, 1.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	if body.ceiling <= 0.0:
		return  # dead: nothing of its own goes on as it falls
	var light: DeepglowTone = body.light
	for i: int in BUBBLES:
		var rise: float = fposmod(body.t * 0.35 + i * 0.23, 1.0)
		if rise < 0.9:
			var row: int = floori(BUBBLE_FROM - rise * (12.0 + (i % 3) * 4.0))
			var column: int = BUBBLE_X + BUBBLE_STEP * i
			dot(canvas, body.at_pixel(&"body", Vector2i(column, row)), light.dim)
	for i: int in 3:
		var angle: float = body.t * CORE_SPEED + i * TAU / 3.0
		var at: Vector2 = CORE + Vector2(-cos(angle), sin(angle)) * CORE_REACH
		dot(canvas, body.at_pixel(&"body", Vector2i(at.round())), light.dim)
	for i: int in BEADS.size():
		_draw_bead(body, canvas, BEADS[i], BEAD_SEED[i])
	var age: float = body.t - _wave_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)


## A bead of light running down one flank, hot, with a dim pixel behind it.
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


## A wave running both ways along the floor from where it landed, [param share] of its run.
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
