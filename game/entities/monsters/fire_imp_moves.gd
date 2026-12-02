class_name FireImpMoves
extends MonsterMoves
## The fire imp (docs/style-bible.md, "Monsters in Deepglow") hovers 10 pixels up, bobbing and
## drifting, its wings beating between its two frames and its head turning; a flame of two tongues
## stands between its horns and follows the head, sparks rising off it, and it drools from its
## grin. Its attack is a fireball: it rises and leans back as the flame grows and a ball gathers at
## its hand, then lunges, and at the blow the ball flies forward and down for half a second.

const HOVER: float = 10.0
## The head pixel the tall flame stands on (the small one stands a pixel behind it), how tall
## each is, and their sways' starts.
const FLAME: Vector2i = Vector2i(14, 7)
const FLAME_TALL: int = 5
const FLAME_SMALL: int = 3
const FLAME_SEED: float = 2.0
const SMALL_SEED: float = 5.0
## Sparks rising off the flame: so many a second, from so many pixels over its foot.
const SPARKS: float = 5.0
const SPARK_OVER: float = 4.0
## The drool from its grin: where it hangs from on the head, the most pixels, its run.
const DROOL: Vector2i = Vector2i(16, 14)
const DROOL_MOST: int = 4
const DROOL_RATE: float = 0.5
const DROOL_SEED: float = 0.4
## The hand the ball gathers at, a pixel of the body.
const HAND: Vector2i = Vector2i(22, 19)
## The ball: where it leaves from, ahead of and over its feet (less the hover), its speed, its
## life, its radius and the dots of its tail.
const BALL_FROM: Vector2 = Vector2(9.0, -7.0)
const BALL_SPEED: Vector2 = Vector2(95.0, 14.0)
const BALL_LIFE: float = 0.55
const BALL_RADIUS: float = 2.2
const TAIL_DOTS: int = 5

## The ball's disc about its middle, worked out once.
static var _ball: PackedVector2Array = []

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and where the ball left from; none before the first.
var _struck_at: float = -INF
var _ball_from: Vector2 = Vector2.ZERO
var _drool_was: float = 0.0
## The wind-up (the ball gathering, the flame growing), as last posed.
var _gather: float = 0.0


func _init() -> void:
	if _ball.is_empty():
		var reach: int = ceili(BALL_RADIUS)
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				if x * x + y * y <= BALL_RADIUS * BALL_RADIUS + 0.3:
					_ball.append(Vector2(x, y))


func hover() -> float:
	return HOVER


func lead() -> float:
	return 0.65


func tail() -> float:
	return BALL_LIFE


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = body.u
	var t: float = body.t
	_gather = bump(u, 1.35, 1.9, 2.0)
	var lunge: float = bump(u, 1.95, 2.05, 2.5)
	body.frame = 0 if sin(t * 15.0) > 0.0 else 1
	var lift: float = -1.0 if body.frame == 0 else 0.0
	body.part(&"head", -(sin(t * 2.3) * 5.0 + 8.0 * _gather - 10.0 * lunge), Vector2(0.0, lift))
	body.shift = Vector2(
		-(sin(t * 1.9) * 2.0 + 4.0 * _gather - 6.0 * lunge),
		sin(t * 3.4) * 2.5 - 3.0 * _gather + (1.0 if body.frame == 1 else 0.0)
	)
	body.lean = -(6.0 * _gather - 10.0 * lunge)
	if _rng.randf() < body.delta * SPARKS:
		var at: Vector2 = body.at_pixel(&"head", FLAME) + Vector2(0.0, -SPARK_OVER)
		var velocity := Vector2(_rng.randf_range(-5.0, 5.0), -14.0 - _rng.randf() * 16.0)
		body.shed(MonsterMoves.Bit.MOTE, at, velocity, 0.5)
	var run: float = fposmod(t * DROOL_RATE + DROOL_SEED, 1.0)
	if run < _drool_was and _gather < 0.3:
		var end: Vector2 = body.at_pixel(&"head", DROOL) + Vector2(0.0, _length(_drool_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_drool_was = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_ball_from = body.shift.round() + BALL_FROM + Vector2(0.0, -HOVER)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var foot: Vector2 = body.at_pixel(&"head", FLAME)
	var tall: int = FLAME_TALL + roundi(3.0 * _gather)
	_draw_flame(canvas, foot, tall, body.t, FLAME_SEED, light)
	_draw_flame(canvas, foot + Vector2(-1.0, 0.0), FLAME_SMALL, body.t, SMALL_SEED, light)
	if _gather < 0.3:
		_draw_drool(body, canvas)
	if _gather > 0.15:
		var hand: Vector2 = body.at_pixel(&"body", HAND)
		_draw_disc(canvas, hand, _gather * 2.6, _gather * 1.2, light)
	if flying(body):
		_draw_ball(canvas, body.t, body.t - _struck_at, light)


## True while its last ball is in the air.
func flying(body: MonsterBody) -> bool:
	var age: float = body.t - _struck_at
	return age >= 0.0 and age < BALL_LIFE


## A flame of [param tall] pixels standing on [param foot]: three wide in its lower part, hot
## below, swaying at the top, its top pixel out every third ninth of a second.
func _draw_flame(
	canvas: CanvasItem, foot: Vector2, tall: int, t: float, seed_at: float, light: DeepglowTone
) -> void:
	for j: int in tall:
		if j == tall - 1 and posmod(floori(t * 9.0 + seed_at), 3) == 0:
			continue
		var colour: Color = light.hot if j < tall * 0.4 else light.colour
		var sway: float = roundf(sin(t * 11.0 + seed_at + j * 0.6)) if j > tall * 0.5 else 0.0
		var at: Vector2 = foot + Vector2(-sway, -j)
		if j < tall * 0.45:
			_row(canvas, at + Vector2(-1.0, 0.0), 3, colour)
		else:
			dot(canvas, at, colour)


## The ball gathering at its hand: a disc of [param radius], its middle of [param core] hot.
func _draw_disc(
	canvas: CanvasItem, middle: Vector2, radius: float, core: float, light: DeepglowTone
) -> void:
	var reach: int = ceili(radius)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var far: int = x * x + y * y
			if far <= radius * radius + 0.3:
				var colour: Color = light.hot if far <= core * core + 0.3 else light.colour
				dot(canvas, middle + Vector2(x, y), colour)


## The ball [param age] seconds after it left: a hot disc and a dotted tail behind it, flickering.
func _draw_ball(canvas: CanvasItem, t: float, age: float, light: DeepglowTone) -> void:
	var middle: Vector2 = _ball_from + BALL_SPEED * age
	for offset: Vector2 in _ball:
		dot(canvas, middle + offset, light.hot)
	var flicker: int = floori(t * 30.0)
	for i: int in range(1, TAIL_DOTS + 1):
		if (i + flicker) % 2 == 0:
			continue
		var behind := Vector2(-i * 2.0, -i * 0.5 + sin(t * 20.0 + i) * 1.2)
		dot(canvas, middle + behind, light.colour)


## The drool from its grin: it stretches, thins past seven tenths of its run, and lets go.
func _draw_drool(body: MonsterBody, canvas: CanvasItem) -> void:
	var run: float = fposmod(body.t * DROOL_RATE + DROOL_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = body.at_pixel(&"head", DROOL)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), body.light.hot if j == length - 1 else body.light.colour)


## A row of [param wide] pixels from [param at] in [param colour], drawn as one.
func _row(canvas: CanvasItem, at: Vector2, wide: int, colour: Color) -> void:
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2(wide, 1)), colour)
	if recording:
		for x: int in wide:
			drawn.append(colour)
			drawn_at.append(at.floor() + Vector2(x, 0.0))


static func _length(run: float) -> int:
	return 1 + floori(run * DROOL_MOST)
