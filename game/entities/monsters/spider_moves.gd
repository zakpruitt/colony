class_name SpiderMoves
extends MonsterMoves
## The spider (docs/style-bible.md, "Monsters in Deepglow"): it hangs 16 pixels up on a thread
## that runs from its back to the ceiling over it, beads of light running down the thread; it bobs
## and sways, tucks its legs now and then, and a strand of venom hangs under it. Its attack pulls
## up and tucks, drops it to the floor by the blow and bites, throwing three web lines forward and
## five motes; it climbs back with its legs tucked.

## How high it hangs, and how far its back is over its feet.
const HANGS: float = 16.0
const BACK: int = 16
## The thread: a bead every so many pixels, running down it so many pixels a second; it is never
## longer than [constant LONGEST], and a thread cut there shows no bead in its top
## [constant DARK_END] pixels, so it ends dim in the dark.
const BEAD_EVERY: int = 7
const BEAD_SPEED: float = 20.0
const LONGEST: int = 96
const DARK_END: int = 7
## Where the venom hangs from, under the fangs, and the most pixels it stretches.
const VENOM: Vector2i = Vector2i(15, 15)
const VENOM_MOST: int = 3
const VENOM_RATE: float = 0.45
const VENOM_SEED: float = 0.5
## The bite: two hot pixels under the fangs, from the venom's place, for this long after the blow.
const BITE: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-2, 1)]
const BITE_UNTIL: float = 2.25
## The web lines thrown at the blow, from its posed feet: where each starts and ends, and its
## seconds; the last, across the other two, is dim.
const WEB_FROM: Array[Vector2] = [Vector2(3, -1), Vector2(3, -1), Vector2(24, -9)]
const WEB_TO: Array[Vector2] = [Vector2(26, 3), Vector2(26, -8), Vector2(25, 4)]
const WEB_LIFE: Array[float] = [0.3, 0.24, 0.3]
## The motes thrown with them, from where, and how many.
const MOTES_AT: Vector2 = Vector2(25.0, -2.0)
const MOTES: int = 5

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and its posed feet then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
var _venom_was: float = 0.0


func hover() -> float:
	return HANGS


func lead() -> float:
	return 0.8


func tail() -> float:
	return 0.9


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = body.u
	var drop: float = bump(u, 1.55, 2.0, 2.9)
	var windup: float = bump(u, 1.2, 1.55, 1.65)
	# The bob fades as it drops, as the sway does, so it lands on the floor at the blow.
	body.shift = Vector2(
		0.0, (2.0 * sin(body.t * 2.2)) * (1.0 - drop) - 4.0 * windup + HANGS * drop
	)
	body.lean = -6.0 * sin(body.t * 1.7) * (1.0 - drop)
	var tucked: bool = windup > 0.4 or (u > BITE_UNTIL and u < 2.9)
	body.frame = 1 if tucked or sin(body.t * 2.2 + 1.0) > 0.93 else 0
	var venom: float = fposmod(body.t * VENOM_RATE + VENOM_SEED, 1.0)
	if venom < _venom_was and _hangs_venom(u):
		var end: Vector2 = body.at_pixel(&"body", VENOM) + Vector2(0.0, _length(_venom_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_venom_was = venom


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_struck_from = _feet(body)
	for i: int in MOTES:
		var at: Vector2 = _struck_from + MOTES_AT
		at += Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 2.0))
		var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -16.0 * (0.4 + _rng.randf()))
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	_draw_thread(body, canvas)
	if _hangs_venom(body.u):
		_draw_venom(body, canvas)
	if body.u >= 2.0 and body.u < BITE_UNTIL:
		var fangs: Vector2 = body.at_pixel(&"body", VENOM)
		for offset: Vector2i in BITE:
			dot(canvas, fangs + Vector2(offset), light.hot)
	var age: float = body.t - _struck_at
	for i: int in WEB_FROM.size():
		if age >= 0.0 and age < WEB_LIFE[i]:
			var colour: Color = light.dim if i == WEB_FROM.size() - 1 else light.colour
			if age < WEB_LIFE[i] * 0.4:
				colour = light.hot
			line(canvas, _struck_from + WEB_FROM[i], _struck_from + WEB_TO[i], colour)


## The thread from the ceiling over it down to its back: one dim pixel wide, a pale bead every
## [constant BEAD_EVERY] pixels counted from the ceiling, the beads running down.
func _draw_thread(body: MonsterBody, canvas: CanvasItem) -> void:
	var back: int = roundi(body.shift.y) - int(HANGS) - BACK
	var ceiling: int = -floori(minf(body.ceiling, 4096.0))
	var top: int = maxi(ceiling, back - LONGEST)
	var dark_until: int = top + DARK_END if top > ceiling else top
	if back <= top:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(0.0, top, 1.0, back - top), body.light.dim)
	if recording:
		for y: int in range(top, back):
			drawn.append(body.light.dim)
			drawn_at.append(Vector2(0.0, y))
	var run: int = floori(body.t * BEAD_SPEED)
	var first: int = dark_until + posmod(ceiling + run - dark_until, BEAD_EVERY)
	for y: int in range(first, back, BEAD_EVERY):
		dot(canvas, Vector2(0.0, y), body.light.colour)


## The venom from under its fangs: it stretches, thins past seven tenths of its run, and lets go.
func _draw_venom(body: MonsterBody, canvas: CanvasItem) -> void:
	var run: float = fposmod(body.t * VENOM_RATE + VENOM_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = body.at_pixel(&"body", VENOM)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		var colour: Color = body.light.hot if j == length - 1 else body.light.colour
		dot(canvas, top + Vector2(0.0, j), colour)


## Its feet as it stands now, from where they rest on the floor.
func _feet(body: MonsterBody) -> Vector2:
	return body.shift.round() + Vector2(0.0, -HANGS)


static func _hangs_venom(u: float) -> bool:
	return bump(u, 1.2, 2.0, 2.9) < 0.15


static func _length(run: float) -> int:
	return 1 + floori(run * VENOM_MOST)
