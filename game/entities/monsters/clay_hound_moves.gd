class_name ClayHoundMoves
extends MonsterMoves
## The clay hound (docs/style-bible.md, "Monsters in Deepglow"), drawn in three frames: sitting,
## bowing and leaping, each with its own pivots for tail, body and head. It sits, wagging and
## panting, tilting its head now and then, and drools. Its attack: it bows, shivering and creeping
## back; leaps forward and up; bites (a hot bar at its mouth, two streaks closing like jaws and
## five motes); lands, trots back in three hops and bounces, happy, its tail wagging. Dust flies
## as it takes off and as it lands.

## Its blow is its bite: the mock-up's clock is mapped so the jaws close as the game's blow lands.
const LANDS: float = 2.04
## Each frame's tail and head (sit, bow, leap), and its mouth on that frame's head.
const TAILS: Array[StringName] = [&"tail", &"tail_f1", &"tail_f2"]
const HEADS: Array[StringName] = [&"head", &"head_f1", &"head_f2"]
const MOUTHS: Array[Vector2i] = [Vector2i(22, 12), Vector2i(25, 18), Vector2i(25, 14)]
## The leap, on the mock-up's clock: the bow, the leap, the landing, the trot back, the bounce.
const BOW: float = 1.3
const LEAP: float = 1.92
const LAND: float = 2.3
const BACK: float = 2.55
const HAPPY: float = 3.05
const DONE: float = 3.7
## How far it leaps forward and up, and how far it creeps back as it bows.
const FORWARD: float = 17.0
const UP: float = 9.0
const CREEP: float = 2.0
## The bite's bar about the mouth, from the bar's corner, and its size. It shows from the blow
## until the hound lands.
const BAR_FROM: Vector2 = Vector2(-2.0, -1.0)
const BAR: Vector2i = Vector2i(5, 2)
## The jaws: two streaks from above and below the mouth closing ahead of it, and their seconds.
const JAW_TOP: Vector2 = Vector2(2.0, -5.0)
const JAW_BOTTOM: Vector2 = Vector2(2.0, 5.0)
const JAW_TO: Vector2 = Vector2(6.0, 0.0)
const JAW_LIFE: float = 0.22
## The motes the bite throws, from ahead of the mouth, and how many.
const MOTES_AT: Vector2 = Vector2(5.0, 0.0)
const MOTES: int = 5
## The dust: how many shards at take-off (from behind its feet) and at landing.
const DUST: int = 5
const DUST_BEHIND: float = 8.0
## The drool from its mouth as it sits: the most pixels it stretches, and its run.
const DROOL_MOST: int = 3
const DROOL_RATE: float = 0.7
const DROOL_SEED: float = 0.3

var _rng: RandomNumberGenerator
## The game's clock when its last bite landed, and its mouth then; none before the first.
var _struck_at: float = -INF
var _bit_at: Vector2 = Vector2.ZERO
var _drool_was: float = 0.0
## The mock-up's clock as last posed, to tell when the leap's moments pass.
var _was: float = 0.0
## True while it bites, and while it pants (sitting).
var _biting: bool = false
var _panting: bool = false


func lead() -> float:
	return 2.0 - BOW


func tail() -> float:
	return DONE - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var t: float = body.t
	var bowing: bool = u >= BOW and u < LEAP
	var leaping: bool = u >= LEAP and u < LAND
	var landing: bool = u >= LAND and u < BACK
	var trotting: bool = u >= BACK and u < HAPPY
	var happy: bool = u >= HAPPY and u < DONE
	var leap: float = seg(LEAP, LAND, u)
	var air: float = sin(PI * leap)
	var ahead: float = (1.0 - (1.0 - leap) * (1.0 - leap)) * (1.0 - seg(BACK, HAPPY, u))
	body.frame = 2 if leaping else (1 if bowing or landing else 0)
	var back: float = 0.0
	if bowing:
		back = sin(t * 32.0) * 0.7 + CREEP * seg(BOW, 1.9, u)
	var bounce: float = 0.0
	if trotting:
		bounce = absf(sin(seg(BACK, HAPPY, u) * PI * 3.0)) * 3.0
	if happy:
		bounce = absf(sin(t * 13.0)) * 1.5
	body.shift = Vector2(FORWARD * ahead - back, -(UP * air + bounce))
	body.lean = -(-14.0 + 26.0 * leap) if leaping else 0.0
	var breath: float = sin(t * 6.0) * 0.025 if body.frame == 0 else 0.0
	var settle: float = 0.1 * (1.0 - seg(LAND, BACK, u)) if landing else 0.0
	body.squash = Vector2(1.0, 1.0 + breath - settle)
	var wagging: bool = bowing or happy or sin(t * 0.9) > 0.55
	var wag: float = sin(t * (26.0 if bowing else 16.0)) * 22.0 if wagging else 0.0
	body.part(TAILS[body.frame], -wag)
	var turn: float = 0.0
	if body.frame == 0:
		turn = (10.0 if sin(t * 0.6 + 1.0) > 0.8 else 0.0) + (sin(t * 13.0) * 5.0 if happy else 0.0)
	if leaping:
		turn -= 12.0
	var nod: float = 1.0 if body.frame == 0 and sin(t * 6.0) > 0.6 else 0.0
	body.part(HEADS[body.frame], -turn, Vector2(0.0, nod))
	_biting = u >= LANDS and u < LAND
	_panting = body.frame == 0
	var feet: Vector2 = body.shift.round()
	if _was < LEAP and u >= LEAP:
		_dust(body, feet + Vector2(-DUST_BEHIND, -1.0), 50.0)
	if _was < LAND and u >= LAND:
		_dust(body, feet + Vector2(0.0, -1.0), 40.0)
	_was = u
	var run: float = fposmod(t * DROOL_RATE + DROOL_SEED, 1.0)
	if run < _drool_was and _panting:
		var end: Vector2 = mouth(body) + Vector2(0.0, 1.0 + _length(_drool_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.5)
	_drool_was = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_bit_at = mouth(body)
	for i: int in MOTES:
		var at: Vector2 = _bit_at + MOTES_AT
		at += Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 2.0))
		var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -20.0 * (0.4 + _rng.randf()))
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var at: Vector2 = mouth(body)
	if _biting:
		for y: int in BAR.y:
			for x: int in BAR.x:
				dot(canvas, at + BAR_FROM + Vector2(x, y), light.hot)
	elif _panting:
		var run: float = fposmod(body.t * DROOL_RATE + DROOL_SEED, 1.0)
		var length: int = _length(run)
		for j: int in length:
			var colour: Color = light.hot if j == length - 1 else light.colour
			dot(canvas, at + Vector2(0.0, 1.0 + j), colour)
	var age: float = body.t - _struck_at
	if age >= 0.0 and age < JAW_LIFE:
		var colour: Color = light.hot if age < JAW_LIFE * 0.4 else light.colour
		line(canvas, _bit_at + JAW_TOP, _bit_at + JAW_TO, colour)
		line(canvas, _bit_at + JAW_BOTTOM, _bit_at + JAW_TO, colour)


## Its mouth as it stands now, from the feet, as the sheet faces.
func mouth(body: MonsterBody) -> Vector2:
	var frame: int = clampi(body.frame, 0, HEADS.size() - 1)
	return body.at_pixel(HEADS[frame], MOUTHS[frame])


## Dust thrown up from [param at], spreading at [param speed].
func _dust(body: MonsterBody, at: Vector2, speed: float) -> void:
	for i: int in DUST:
		var from: Vector2 = at + Vector2(_rng.randf_range(-5.0, 5.0), -_rng.randf() * 6.0)
		var velocity := Vector2(_rng.randf_range(-0.5, 0.5) * speed, -30.0 - _rng.randf() * 60.0)
		body.shed(MonsterMoves.Bit.SHARD, from.round(), velocity, 0.5 + _rng.randf() * 0.4)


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
	return 1 + floori(run * DROOL_MOST)
