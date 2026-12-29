class_name CharmerCoil
extends RefCounted
## The Charmer's snake grown as big as the party it lies round: its body in loops, each over the
## one before, half of each behind the figures and half before them, and its head over the last. It
## is laid from the end of its tail on, the head going round before it; its loops ripple from a
## blow; and it draws together into a scarf round its hero's neck ([method draw_together]).
##
## Whoever shows it says where the party is ([method place]), moves it on ([method advance]) and
## has it laid ([method lay]).

## How many times it goes round, in how many seconds it is laid, and how much its head slows down on
## the way: not at all for 1.
const TURNS: float = 2.55
const GROWS: float = 0.95
const SLOWS: float = 1.4
## Where its tail lies, as a turn along a loop: 0 at the end the enemies are at, then on before the
## party to the other end.
const STARTS: float = 0.8 * PI
## How far its middle is over the floor where it begins, how much more where it ends, with
## [constant TURNS] loops and for each more, how deep a loop goes, and how thick its body is each
## way.
const LIES: float = 3.5
const HIGH := Vector2(13.5, 2.0)
const DEEP: float = 5.2
const THICK: float = 3.6
## The same as it is a scarf: how far that is over the floor, how wide each way, and how thick.
const SCARF: float = 18.0
const SCARF_WIDE: float = 7.0
const SCARF_THICK: float = 1.0
## How far each way it reaches at the least, and past the first and the last of the party.
const LEAST: float = 37.0
const PAST: float = 16.0
## How fast it follows the party, and its head a new place, a second.
const FOLLOWS: float = 7.0
const SLIDES: float = 7.0
const LIFTS: float = 6.0
## Where its head is raised over its loops: how far from the end the enemies are at, and how high
## over the end of its body; how far it nods and how fast.
const HEAD: float = 6.0
const HEAD_UP: float = 8.5
const NODS := Vector2(0.8, 2.2)
## Where its nape is when it lies on them: how far behind the middle of its head, and how high over
## the scales for its chin to lie on those; how far behind that its body ends, and within how many
## radians from there it lays its head down.
const NAPE := Vector2(2.5, 3.0)
const ENDS: float = 3.0
const NEAR: float = 0.2
## How fast its bands run, in pixels a second.
const RUNS: float = 16.0
## A blow: how long it ripples for, how far a loop goes in where it was struck and how far it goes
## up and down, how fast that swings, and how much later it does with each pixel from there.
const RIPPLES: float = 0.4
const DENTS: float = 2.0
const WAVES: float = 1.7
const SWINGS: float = 26.0
const LATER: float = 0.28
const DENTED: float = 22.0
## Its tongue: how often it flicks, and for how long.
const FLICKS := Vector2(0.8, 0.3)
## In how many stretches half a loop is laid.
const STRETCHES: int = 12

## Which way the enemies are: 1 to the right, -1 to the left.
var way: float = 1.0
var turns: float = TURNS
## How much of it is laid, from 0 to 1, how far it has slid on along its loops, as a turn, and how
## much its head is raised over the end of its body, from 0 to 1.
var grown: float = 0.0
var slid: float = 0.0
var up: float = 0.0
## Where the middle of its head lies on the loops, and which way it looks there, 1 to the right; NAN
## while it is raised over them. And how far it is laid down on top of them, from 0 to 1.
var lap: float = NAN
var looks: float = 1.0
var rests: float = 0.0
## Where its middle is and how far it reaches each way, in pixels, and the lowest row it lies in.
var middle: float = NAN
var half: float = LEAST
var floor_at: float = 0.0
## Where its hero's neck is, and how far it has drawn together into a scarf there, from 0 to 1.
var neck: Vector2 = Vector2.ZERO
var together: float = 0.0
## Seconds it has been there.
var age: float = 0.0

var _within: float = 0.0
var _struck: float = -INF
var _struck_at: float = 0.0
var _line: PackedVector2Array = []
var _radii: PackedFloat32Array = []
## What its loops were laid for last: how far their bands had run, where and how wide they lay, how
## far round and how far drawn together, and whether they were pale.
var _laid := Vector4.INF
var _laid_as := Vector2.INF


func _init() -> void:
	_line.resize(STRETCHES + 1)
	_radii.resize(STRETCHES + 1)


## The party stands from [param least] to [param most], its feet over row [param lowest], and its
## hero's neck is at [param at]; it follows them over [param delta] seconds.
func place(least: float, most: float, lowest: float, at: Vector2, delta: float) -> void:
	var share: float = 1.0 if is_nan(middle) else 1.0 - exp(-FOLLOWS * delta)
	var now: float = (least + most) / 2.0 if is_nan(middle) else middle
	middle = lerpf(now, (least + most) / 2.0, share)
	half = lerpf(half, maxf((most - least) / 2.0 + PAST, LEAST), share)
	floor_at = lowest
	neck = at


## Whether it has gone round the party.
func is_laid() -> bool:
	return age >= GROWS


## Something struck it at [param x].
func strike(x: float) -> void:
	_struck = age
	_struck_at = clampf(x, middle - half, middle + half)


## Seconds since something struck it.
func since_struck() -> float:
	return age - _struck


## The upper edge of the uppermost of its loops before the party at [param x].
func back_at(x: float) -> Vector2:
	var tip: float = _tip()
	var turn: float = floorf(tip / TAU) * TAU + acos(clampf((x - middle) * way / half, -1.0, 1.0))
	return _on_loop(turn if turn <= tip else turn - TAU) - Vector2(0.0, THICK)


## Where along the end the enemies are at a blow meets it.
func struck_place() -> Vector2:
	return Vector2(middle + way * (half + THICK), floor_at - LIES - HIGH.x / 2.0)


## Where the end of its body is, as a turn along its loops.
func _tip() -> float:
	return STARTS + slid + turns * TAU * grown


## It draws together into a scarf within [param seconds].
func draw_together(seconds: float) -> void:
	_within = seconds


## Moves it on by [param delta] seconds.
func advance(delta: float) -> void:
	age += delta
	if _within > 0.0:
		together = minf(together + delta / _within, 1.0)
	grown = 1.0 - pow(maxf(1.0 - age / GROWS, 0.0), SLOWS)
	if is_laid():
		var lies: bool = not is_nan(lap)
		var goes: float = _as_far_as_lap() if lies else 0.0
		slid = move_toward(slid, goes, SLIDES * delta)
		up = move_toward(up, 0.0 if lies else 1.0, LIFTS * delta)
		var there: bool = lies and up == 0.0 and absf(slid - goes) < NEAR
		rests = move_toward(rests, 1.0 if there else 0.0, LIFTS * delta)


## How far it slides on for its body to end behind its head, which lies at [member lap].
func _as_far_as_lap() -> float:
	var rest: float = STARTS + turns * TAU
	var at: float = (lap - looks * (NAPE.x + ENDS) - middle) * way
	return ceilf(rest / TAU) * TAU + acos(clampf(at / half, -0.95, 0.95)) - rest


## Lays it in [param snake], the loops only when something of them has moved. Each has half a band
## more than whole ones, so that the bands of one lie between those of the next.
func lay(snake: CharmerSnake) -> void:
	snake.run = -roundf(RUNS * age)
	var tip: float = _tip()
	var lies := Vector4(snake.run, roundf(middle), roundf(half), snappedf(tip, 0.01))
	var lies_as := Vector2(together, 1.0 if snake.pale else 0.0)
	if lies == _laid and lies_as == _laid_as and since_struck() > RIPPLES + 0.1:
		return
	_laid = lies
	_laid_as = lies_as
	snake.clear()
	snake.floor_at = floor_at
	snake.thick = Vector2.ONE * lerpf(THICK, SCARF_THICK, together)
	if together == 0.0:
		var round_once: float = PI * (1.5 * (half + DEEP) - sqrt(half * DEEP))
		snake.apart = round_once / (roundf(round_once / snake.apart) + 0.5)
	var gone: float = 0.0
	var starts: float = STARTS + slid
	var from: float = starts
	while from < tip - 0.001:
		var to: float = minf((floorf(from / PI + 0.001) + 1.0) * PI, tip)
		var before: bool = sin((from + to) / 2.0) > 0.0
		var count: int = maxi(ceili(STRETCHES * (to - from) / PI), 1) + 1
		for i: int in count:
			var turn: float = lerpf(from, to, float(i) / (count - 1))
			_line[i] = _on_loop(turn)
			_radii[i] = snake.thick.x * minf(1.0, 9.0 * (turn - starts) / (turns * TAU) + 0.2)
		gone = snake.lay_part(_line, _radii, count, gone, snake.over if before else snake.behind)
		from = to


## Lays its head in [param ink], as [param snake] has it, over its loops.
func lay_head(snake: CharmerSnake, ink: CharmerInk) -> void:
	if together > 0.0:
		return
	var tip: float = _tip()
	var end: Vector2 = _on_loop(tip)
	var turned: float = -signf(sin(tip)) * way
	var at: Vector2 = end
	var bow: float = 0.0
	if up > 0.0:
		turned = way if up > 0.5 else turned
		at = Vector2(middle + way * (half - HEAD), end.y - HEAD_UP + NODS.x * sin(NODS.y * age))
		at = end.lerp(at, smoothstep(0.0, 1.0, up))
		bow = way * 3.0
	elif rests > 0.0:
		turned = looks if rests > 0.5 else turned
		at = Vector2(lap - looks * NAPE.x, back_at(lap).y - NAPE.y)
		at = end.lerp(at, smoothstep(0.0, 1.0, rests))
		bow = -looks * 2.0
	if at != end:
		_line[0] = end
		_line[1] = end.lerp(at, 0.5) + Vector2(bow, 0.0)
		_line[2] = at
		_radii[0] = THICK
		_radii[1] = THICK
		_radii[2] = THICK - 1.0
		snake.lay_part(_line, _radii, 3, 0.0, ink)
	snake.lay_big_head(ink, at, turned, 0.0, rests == 1.0)
	if up == 1.0 and fposmod(age, FLICKS.x) < FLICKS.y:
		snake.lay_tongue(ink, at, turned, 1.0 if fposmod(age, 0.16) < 0.08 else -1.0)


## Whether its head is behind the party, on its way round.
func is_head_behind() -> bool:
	return up == 0.0 and sin(_tip()) < 0.0


## The place of its body a turn of [param turn] along, ripple and all.
func _on_loop(turn: float) -> Vector2:
	var share: float = (turn - STARTS - slid) / (turns * TAU)
	var reach: float = lerpf(half + 1.5 * sin(9.0 * share), SCARF_WIDE, together)
	var high: float = lerpf(HIGH.x + HIGH.y * (turns - TURNS), 4.0, together)
	var deep: float = lerpf(DEEP, 2.0, together)
	var low: float = lerpf(floor_at - LIES, neck.y, together)
	var at := Vector2(
		lerpf(middle, neck.x, together) + way * cos(turn) * reach,
		low - high * share + deep * sin(turn)
	)
	var since: float = age - _struck
	if since < RIPPLES and together == 0.0:
		var off: float = absf(at.x - _struck_at)
		var left: float = 1.0 - since / RIPPLES
		at.x -= way * DENTS * sin(SWINGS * since) * left * clampf(1.0 - off / DENTED, 0.0, 1.0)
		at.y += WAVES * sin(SWINGS * since - LATER * off) * left
	return at
