class_name CrystalBeetleMoves
extends MonsterMoves
## The crystal beetle (docs/style-bible.md, "Monsters in Deepglow") scuttles in place; its horn's
## tip twinkles now and then, and four shards on its back twinkle in turn. Its attack is a
## charge: it draws back and squats, every twinkle on and the horn's edge hot, then lunges 15
## forward with dust behind it, and at the blow four rays and a halo at the horn.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the lunge is
## furthest as the game's blow lands.
const LANDS: float = 2.1
## The horn's tip, and the four shards on its back in the order they twinkle.
const HORN_TIP: Vector2i = Vector2i(32, 5)
const SHARDS: Array[Vector2i] = [Vector2i(21, 7), Vector2i(18, 6), Vector2i(15, 5), Vector2i(11, 6)]
## The horn's edge: its top pixel, and how many run down and back from it.
const HORN_EDGE: Vector2i = Vector2i(31, 6)
const EDGE: int = 6
## Dust behind it as it lunges: when on the mock-up's clock, how many, from where.
const DUST_AT: float = 1.95
const DUST: int = 5
const DUST_FROM: Vector2 = Vector2(-10.0, -1.0)
## The rays at the blow: how many, from where ahead of its feet, how long they last.
const RAYS: int = 4
const RAY_FROM: Vector2 = Vector2(14.0, -12.0)
const RAY_LIFE: float = 0.4
## The halo at the horn: its middle from its feet, its life and its radius from first to last.
const HALO_AT: Vector2 = Vector2(15.0, -11.0)
const HALO_LIFE: float = 0.45
const HALO_RADII: Vector2 = Vector2(5.0, 16.0)
## Its ring's dashes once it is past this share of its life, so many about the ring.
const HALO_DASHED: float = 0.6
const DASHES: int = 24

## Every place a ring about its middle can hold, nearest first, with its distance and whether it
## is lit once the ring is dashed: worked out once.
static var _ring_at: PackedVector2Array = []
static var _ring_far: PackedFloat32Array = []
static var _ring_dash: PackedByteArray = []

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and its posed feet then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
## The mock-up's clock as last posed, so the dust goes once.
var _was: float = 0.0
## The charge and the lunge together, as last posed.
var _flare: float = 0.0


func lead() -> float:
	return 0.7


func tail() -> float:
	return 2.8 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var charge: float = bump(u, 1.3, 1.9, 2.0)
	var lunge: float = bump(u, 1.95, 2.1, 2.8)
	var step: float = 1.0 if sin(body.t * 5.0) > 0.0 else 0.0
	body.shift = Vector2(-(6.0 * charge - 15.0 * lunge + step * 0.6), -step * (1.0 - charge) * 0.6)
	body.lean = -(5.0 * charge - 9.0 * lunge)
	body.squash = Vector2(1.0, 1.0 - 0.06 * charge)
	_flare = charge + lunge
	if _was < DUST_AT and u >= DUST_AT:
		var feet: Vector2 = body.shift.round() + DUST_FROM
		for i: int in DUST:
			var at := Vector2(feet.x + _rng.randf_range(-5.0, 5.0), feet.y - _rng.randf() * 6.0)
			var velocity := Vector2(_rng.randf_range(-25.0, 25.0), -30.0 - _rng.randf() * 60.0)
			body.shed(MonsterMoves.Bit.SHARD, at.round(), velocity, 0.5 + _rng.randf() * 0.4)
	_was = u


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_struck_from = body.shift.round()


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var t: float = body.t
	var charged: bool = _flare > 0.4
	var twinkle: float = fposmod(t * 0.6, 1.6) / 0.35
	if charged or (twinkle > 0.0 and twinkle < 1.0):
		var tip: Vector2 = body.at_pixel(&"body", HORN_TIP)
		dot(canvas, tip, light.hot)
		dot(canvas, tip + Vector2(0.0, -1.0), light.colour)
		dot(canvas, tip + Vector2(1.0, 0.0), light.colour)
	for i: int in SHARDS.size():
		if charged or fposmod(t * 0.9 + i * 0.3, 1.8) < 0.3:
			dot(canvas, body.at_pixel(&"body", SHARDS[i]), light.hot)
	if _flare > 0.6:
		for i: int in EDGE:
			dot(canvas, body.at_pixel(&"body", HORN_EDGE + Vector2i(-i, i)), light.hot)
	var age: float = t - _struck_at
	if age >= 0.0 and age < RAY_LIFE:
		_draw_rays(canvas, age, light)
	if age >= 0.0 and age < HALO_LIFE:
		_draw_halo(canvas, _struck_from + HALO_AT, age / HALO_LIFE, light.colour)


## Which way ray [param index] points, as the sheet faces.
static func ray_way(index: int) -> Vector2:
	var angle: float = PI * (0.85 + index * 0.1)
	return Vector2(-cos(angle), sin(angle))


## How fast ray [param index] moves, in pixels a second, as the sheet faces.
static func ray_speed(index: int) -> Vector2:
	return Vector2(60.0, -20.0 + index * 12.0)


## The four rays [param age] seconds after the blow: each a streak running out from its start,
## hot at first.
func _draw_rays(canvas: CanvasItem, age: float, light: DeepglowTone) -> void:
	var share: float = age / RAY_LIFE
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var colour: Color = light.hot if share < 0.4 else light.colour
	for i: int in RAYS:
		var length: float = 10.0 + i * 2.0
		var way: Vector2 = ray_way(i)
		var from: Vector2 = _struck_from + RAY_FROM + ray_speed(i) * age
		var near: Vector2 = (from + way * length * out * 0.8).round()
		var far: Vector2 = (from + way * length * (0.3 + out)).round()
		line(canvas, near, far, colour)


## A one-pixel ring about [param middle] [param share] of its life, growing, dashed late on.
func _draw_halo(canvas: CanvasItem, middle: Vector2, share: float, colour: Color) -> void:
	if _ring_at.is_empty():
		_work_out_ring()
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var radius: float = HALO_RADII.x + (HALO_RADII.y - HALO_RADII.x) * out
	var dashed: bool = share >= HALO_DASHED
	for i: int in range(_ring_far.bsearch(radius - 1.0), _ring_far.size()):
		if _ring_far[i] > radius:
			break
		if not dashed or _ring_dash[i] == 1:
			dot(canvas, middle.round() + _ring_at[i], colour)


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


## The places of [method _draw_halo], for every radius it grows through.
static func _work_out_ring() -> void:
	var most: int = ceili(HALO_RADII.y) + 1
	var found: Array[Vector3] = []
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var far: float = Vector2(x, y).length()
			if far <= HALO_RADII.y and far >= HALO_RADII.x - 1.0:
				found.append(Vector3(x, y, far))
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	for place: Vector3 in found:
		_ring_at.append(Vector2(place.x, place.y))
		_ring_far.append(place.z)
		var around: float = (rad_to_deg(atan2(place.x, -place.y)) + 180.0) / 360.0
		_ring_dash.append(1 if floori(around * DASHES) % 2 == 1 else 0)
