class_name OgreMoves
extends MonsterMoves
## The ogre (docs/style-bible.md, "Monsters in Deepglow"): two heads that look opposite ways, the
## right one nodding, the left one drooling; a club that sways; a staff whose crystal pulses with a
## bead of light running down its pole. Its attack: the club goes up as the crystal swells and its
## light streams in an arc to the club, whose nine studs turn white one after another; the club
## comes down with a trail, and at the blow a full wave, twelve shards and a hot flash with twelve
## motes where it lands. After, the slack head laughs.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the club is down
## and the ogre furthest forward as the game's blow lands.
const LANDS: float = 2.08
## How long before its blow its wind-up begins, on the mock-up's clock.
const LEAD: float = 0.85
## The crystal on the staff, and the club's head the light streams to.
const CRYSTAL: Vector2i = Vector2i(2, 10)
const CLUB_END: Vector2i = Vector2i(47, 5)
## The club's studs, in the order they turn white.
const STUDS: Array[Vector2i] = [
	Vector2i(48, 1),
	Vector2i(44, 2),
	Vector2i(52, 3),
	Vector2i(47, 4),
	Vector2i(42, 5),
	Vector2i(50, 6),
	Vector2i(45, 7),
	Vector2i(41, 9),
	Vector2i(47, 9),
]
## The bead down the staff's pole: its column, first and last row, runs a second and its start.
const POLE_X: int = 2
const POLE: Vector2i = Vector2i(14, 27)
const POLE_RATE: float = 0.5
const POLE_SEED: float = 0.3
## The stream: how many dots, how high its arc rises, and its passes a second.
const STREAM: int = 16
const STREAM_HIGH: float = 8.0
const STREAM_RATE: float = 1.6
## The slack head's drool: where it hangs from, the most pixels, its run.
const DROOL: Vector2i = Vector2i(26, 26)
const DROOL_MOST: int = 5
const DROOL_RATE: float = 0.4
const DROOL_SEED: float = 0.1
## The trail: its middle from the feet, its radii, the angles it sweeps from and to (degrees,
## 0 forward, negative up) and when, on the mock-up's clock.
const TRAIL_AT: Vector2 = Vector2(3.0, -24.0)
const TRAIL_RADII: Vector2 = Vector2(30.0, 40.0)
const TRAIL_FROM: float = -75.0
const TRAIL_TO: float = 13.0
const TRAIL_TIME: Vector2 = Vector2(1.95, 2.25)
## Where the club lands ahead of its feet: the wave's middle, the shards; and the flash and the
## motes, its radius and seconds.
const WAVE_AHEAD: float = 28.0
const SHARDS: int = 12
const WAVE_LIFE: float = 0.5
const WAVE_REACH: float = 40.0
const FLASH_AT: Vector2 = Vector2(34.0, -4.0)
const FLASH_RADIUS: float = 3.0
const FLASH_LIFE: float = 0.15
const MOTES: int = 12

static var _trail: MonsterBand

## Its posed feet as its last blow landed.
var _struck_from: Vector2 = Vector2.ZERO
var _drool_was: float = 0.0
## The wind-up and the stroke, and the trail's share (below 0 for none), as last posed.
var _up: float = 0.0
var _down: float = 0.0
var _smear: float = -1.0
var _mock_u: float = 0.0


func _init() -> void:
	if _trail == null:
		_trail = MonsterBand.new(TRAIL_RADII, TRAIL_FROM, TRAIL_TO)


func hop() -> float:
	return 3.0


func lead() -> float:
	return LEAD


func tail() -> float:
	return 3.1 - LANDS


func pose(body: MonsterBody) -> void:
	_seed_luck(body)
	var u: float = mock(body.u, LEAD, LANDS)
	var t: float = body.t
	_mock_u = u
	_up = bump(u, 1.15, 1.85, 2.0)
	_down = bump(u, 1.95, 2.08, 2.8)
	var laugh: float = absf(sin(t * 14.0)) if u > 2.3 and u < 3.1 else 0.0
	var look: float = sin(t * 0.7)
	body.part(&"club", -(sin(t * 1.6) * 3.0 + 48.0 * _up - 88.0 * _down))
	body.part(
		&"head_l", -(look * 6.0 + 8.0 * _up - 6.0 * _down), Vector2(0.0, roundf(-2.0 * laugh))
	)
	var nod: float = 1.0 if sin(t * 1.6) > 0.6 else 0.0
	body.part(&"head_r", -(-look * 7.0 + 10.0 * _up - 8.0 * _down), Vector2(0.0, nod))
	body.part(
		&"arm_r", -(sin(t * 1.3) * 1.5 - 5.0 * _up + 3.0 * _down), Vector2(0.0, roundf(-3.0 * _up))
	)
	body.lean = -(5.0 * _up - 9.0 * _down)
	body.shift = Vector2(6.0 * _down - 3.0 * _up, 0.0)
	body.squash = Vector2(1.0, 1.0 + 0.03 * _up - 0.05 * _down)
	var trailing: bool = u >= TRAIL_TIME.x and u < TRAIL_TIME.y
	_smear = seg(TRAIL_TIME.x, TRAIL_TIME.y, u) if trailing else -1.0
	var run: float = fposmod(t * DROOL_RATE + DROOL_SEED, 1.0)
	if run < _drool_was and _drools(u):
		var end: Vector2 = (
			body.at_pixel(&"head_l", DROOL) + Vector2(0.0, strand_length(_drool_was, DROOL_MOST))
		)
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_drool_was = run


func landed(body: MonsterBody) -> void:
	_struck_from = body.shift.round()
	for i: int in SHARDS:
		var at := Vector2(
			_struck_from.x + WAVE_AHEAD + _rng.randf_range(-5.0, 5.0),
			_struck_from.y - 2.0 - _rng.randf() * 6.0
		)
		var velocity := Vector2(_rng.randf_range(-55.0, 55.0), -30.0 - _rng.randf() * 60.0)
		body.shed(MonsterMoves.Bit.SHARD, at.round(), velocity, 0.5 + _rng.randf() * 0.4)
	for i: int in MOTES:
		var at: Vector2 = _struck_from + FLASH_AT + Vector2(0.0, -1.0)
		at += Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-2.0, 2.0))
		var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -40.0 * (0.4 + _rng.randf()))
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	if _smear >= 0.0:
		_trail.draw(self, canvas, (body.shift + TRAIL_AT).round(), _smear, light)
	if _drools(_mock_u):
		MonsterPieces.strand(
			self,
			canvas,
			body.at_pixel(&"head_l", DROOL),
			body.t,
			DROOL_RATE,
			DROOL_SEED,
			DROOL_MOST,
			body.light
		)
	var crystal: Vector2 = body.at_pixel(&"arm_r", CRYSTAL)
	_draw_crystal(body, canvas, crystal)
	if _up < 0.2 and _down < 0.2:
		_draw_pole_bead(body, canvas)
	if _up > 0.1 and _down < 0.2:
		var club: Vector2 = body.at_pixel(&"club", CLUB_END)
		for i: int in STREAM:
			var share: float = fposmod(float(i) / STREAM + body.t * STREAM_RATE, 1.0)
			if share > _up * 1.2:
				continue
			var at: Vector2 = (
				crystal.lerp(club, share) - Vector2(0.0, sin(share * PI) * STREAM_HIGH)
			)
			dot(canvas, at.round(), light.hot if i % 3 == 0 else light.colour)
	var lit: float = maxf(_up, _down)
	if lit > 0.15:
		for i: int in STUDS.size():
			if float(i) / STUDS.size() > lit * 1.3:
				break
			dot(canvas, body.at_pixel(&"club", STUDS[i]), light.hot)
	var age: float = body.struck
	if age >= 0.0 and age < WAVE_LIFE:
		MonsterPieces.wave(
			self, canvas, age / WAVE_LIFE, _struck_from.x + WAVE_AHEAD, WAVE_REACH, light
		)
	if age >= 0.0 and age < FLASH_LIFE:
		var radius: float = FLASH_RADIUS * (1.0 - age / FLASH_LIFE) + 0.5
		_draw_disc(canvas, _struck_from + FLASH_AT, radius, light.hot, light.hot)


## The crystal: a hot disc that swells on the wind-up, its rim stepping down and up as it
## pulses, and two hot pixels at its heart.
func _draw_crystal(body: MonsterBody, canvas: CanvasItem, middle: Vector2) -> void:
	var pulse: float = 0.8 + 0.2 * sin(body.t * 5.0)
	var rim: Color = body.light.hot if pulse > 0.9 else body.light.colour
	_draw_disc(canvas, middle, 1.2 + 1.2 * _up, body.light.hot, rim)
	dot(canvas, middle + Vector2(-1.0, 0.0), body.light.hot)


## A disc of [param radius] about [param middle]: [param core] at its middle, [param rim] about.
func _draw_disc(
	canvas: CanvasItem, middle: Vector2, radius: float, core: Color, rim: Color
) -> void:
	var reach: int = ceili(radius)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if x * x + y * y <= radius * radius + 0.3:
				dot(canvas, middle + Vector2(x, y), core if x == 0 and y == 0 else rim)


## A bead of light running down the staff's pole, hot, with a pale pixel behind it.
func _draw_pole_bead(body: MonsterBody, canvas: CanvasItem) -> void:
	var count: int = POLE.y - POLE.x + 1
	var run: float = fposmod(body.t * POLE_RATE + POLE_SEED, 1.0)
	var at: int = mini(count - 1, floori(run * count))
	for i: int in range(maxi(0, at - 1), at + 1):
		var colour: Color = body.light.hot if i == at else body.light.colour
		dot(canvas, body.at_pixel(&"arm_r", Vector2i(POLE_X, POLE.x + i)), colour)


## True while the slack head drools: not from just before the stroke until it is nearly over.
static func _drools(u: float) -> bool:
	return bump(u, 1.9, 2.08, 2.8) < 0.2
