class_name GoblinMoves
extends MonsterMoves
## The goblin (docs/style-bible.md, "Monsters in Deepglow"): it hops in place, its head lifting a
## pixel at the top of each hop and turning, its arm and jagged blade swaying, and the blade drips.
## Its attack is a stab: the arm draws back and up, then thrusts forward as the body lunges and
## leans in; as it lands a wide streak runs forward from the blade, with six motes and an arc.

## Where the drip hangs from, under the blade's tip, the most pixels it stretches, and its run.
const BLADE_TIP: Vector2i = Vector2i(24, 18)
const DRIP_MOST: int = 4
const DRIP_RATE: float = 0.55
const DRIP_SEED: float = 0.3
## The streak, from its posed feet: where it starts and ends, and its seconds; its second row
## shows for the first [constant STREAK_WIDE] of them.
const STREAK_FROM: Vector2 = Vector2(12.0, -10.0)
const STREAK_TO: Vector2 = Vector2(32.0, -9.0)
const STREAK_LIFE: float = 0.2
const STREAK_WIDE: float = 0.55
## The motes, from where and how many; the arc, from where, how fast it flies and its seconds.
const MOTES_AT: Vector2 = Vector2(30.0, -9.0)
const MOTES: int = 6
const ARC_FROM: Vector2 = Vector2(24.0, -9.0)
const ARC_SPEED: float = 40.0
const ARC_LIFE: float = 0.25
## The blow on the mock-up's clock: its wind-up is stretched to land here, so the stab is furthest
## as the game's blow lands.
const LANDS: float = 2.04

## The lower quarter of the pixels about a middle, out to the arc's widest, nearest first: their
## offsets and their distances, worked out once.
static var _arc_at: PackedVector2Array = []
static var _arc_far: PackedFloat32Array = []

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and its posed feet then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
var _drip_was: float = 0.0


func lead() -> float:
	return 0.55


func tail() -> float:
	return 0.5


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var windup: float = bump(u, 1.45, 1.9, 2.0)
	var stab: float = bump(u, 1.95, 2.04, 2.5)
	var bounce: float = absf(sin(body.t * 5.0))
	body.part(
		&"arm",
		-(6.0 * sin(body.t * 3.0) + 26.0 * windup - 14.0 * stab),
		Vector2(7.0 * stab - 3.0 * windup, 0.0)
	)
	var head_up: float = -1.0 if bounce > 0.6 else 0.0
	body.part(
		&"head", -(5.0 * sin(body.t * 2.5) + 8.0 * windup - 10.0 * stab), Vector2(0.0, head_up)
	)
	body.shift = Vector2(10.0 * stab - 4.0 * windup, -1.5 * bounce * (1.0 - stab))
	body.lean = -(7.0 * windup - 12.0 * stab)
	body.squash = Vector2(1.0, 1.0 - 0.08 * windup)
	var drip: float = fposmod(body.t * DRIP_RATE + DRIP_SEED, 1.0)
	if drip < _drip_was and _drips(u):
		var end: Vector2 = body.at_pixel(&"arm", BLADE_TIP) + Vector2(0.0, _length(_drip_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_drip_was = drip


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_struck_from = body.shift.round()
	for i: int in MOTES:
		var at: Vector2 = _struck_from + MOTES_AT
		at += Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 2.0))
		var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -20.0 * (0.4 + _rng.randf()))
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	if _drips(_mock(body.u)):
		_draw_drip(body, canvas)
	var age: float = body.t - _struck_at
	if age >= 0.0 and age < STREAK_LIFE:
		var colour: Color = light.hot if age < STREAK_LIFE * 0.4 else light.colour
		line(canvas, _struck_from + STREAK_FROM, _struck_from + STREAK_TO, colour)
		if age < STREAK_LIFE * STREAK_WIDE:
			var below := Vector2(0.0, 1.0)
			line(
				canvas,
				_struck_from + STREAK_FROM + below,
				_struck_from + STREAK_TO + below,
				light.colour
			)
	if age >= 0.0 and age < ARC_LIFE:
		var middle: Vector2 = _struck_from + ARC_FROM + Vector2(ARC_SPEED * age, 0.0)
		_draw_arc(canvas, middle.round(), 3.0 + age * 22.0, light.colour)


## The drip from the blade's tip: it stretches, thins past seven tenths of its run, and lets go.
func _draw_drip(body: MonsterBody, canvas: CanvasItem) -> void:
	var run: float = fposmod(body.t * DRIP_RATE + DRIP_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = body.at_pixel(&"arm", BLADE_TIP)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		var colour: Color = body.light.hot if j == length - 1 else body.light.colour
		dot(canvas, top + Vector2(0.0, j), colour)


## The lower quarter of a ring of [param radius] about [param middle], one pixel thick.
func _draw_arc(canvas: CanvasItem, middle: Vector2, radius: float, colour: Color) -> void:
	if _arc_at.is_empty():
		_work_out_arc()
	for i: int in _arc_at.size():
		var distance: float = _arc_far[i]
		if distance > radius:
			break
		if distance >= radius - 1.0:
			dot(canvas, middle + _arc_at[i], colour)


## The places of [method _draw_arc], for every ring it draws in [constant ARC_LIFE].
static func _work_out_arc() -> void:
	var most: int = ceili(3.0 + ARC_LIFE * 22.0) + 1
	var found: Array[Vector3] = []
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var angle: float = rad_to_deg(atan2(x, -y))
			if angle < 0.0:
				angle += 360.0
			if angle >= 135.0 and angle <= 225.0:
				found.append(Vector3(x, y, Vector2(x, y).length()))
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	for place: Vector3 in found:
		_arc_at.append(Vector2(place.x, place.y))
		_arc_far.append(place.z)


## The game's clock [param u] on the mock-up's: from the wind-up's start to 2.0 stretched over the
## way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


## True while the blade drips: not from the wind-up until the stab is nearly over.
static func _drips(u: float) -> bool:
	return bump(u, 1.45, 1.95, 2.5) < 0.15


static func _length(run: float) -> int:
	return 1 + floori(run * DRIP_MOST)
