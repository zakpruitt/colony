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

## The trail's band about its middle, row by row, worked out once: each row's height from the
## middle, its first and last column, and the first column of its outer (hot) half.
static var _band_y: PackedInt32Array = []
static var _band_from: PackedInt32Array = []
static var _band_to: PackedInt32Array = []
static var _band_hot: PackedInt32Array = []

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and its posed feet then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
var _drool_was: float = 0.0
## The wind-up and the stroke, and the trail's share (below 0 for none), as last posed.
var _up: float = 0.0
var _down: float = 0.0
var _smear: float = -1.0
var _mock_u: float = 0.0


func hop() -> float:
	return 3.0


func lead() -> float:
	return 0.85


func tail() -> float:
	return 3.1 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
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
		var end: Vector2 = body.at_pixel(&"head_l", DROOL) + Vector2(0.0, _length(_drool_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_drool_was = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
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
		_draw_trail(body, canvas)
	if _drools(_mock_u):
		_draw_drool(body, canvas)
	var crystal: Vector2 = body.at_pixel(&"arm_r", CRYSTAL)
	_draw_crystal(body, canvas, crystal)
	if _up < 0.2 and _down < 0.2:
		_draw_bead(body, canvas)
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
	var age: float = body.t - _struck_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)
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
func _draw_bead(body: MonsterBody, canvas: CanvasItem) -> void:
	var count: int = POLE.y - POLE.x + 1
	var run: float = fposmod(body.t * POLE_RATE + POLE_SEED, 1.0)
	var at: int = mini(count - 1, floori(run * count))
	for i: int in range(maxi(0, at - 1), at + 1):
		var colour: Color = body.light.hot if i == at else body.light.colour
		dot(canvas, body.at_pixel(&"arm_r", Vector2i(POLE_X, POLE.x + i)), colour)


## The slack head's drool: it stretches, thins past seven tenths of its run, and lets go.
func _draw_drool(body: MonsterBody, canvas: CanvasItem) -> void:
	var run: float = fposmod(body.t * DROOL_RATE + DROOL_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = body.at_pixel(&"head_l", DROOL)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), body.light.hot if j == length - 1 else body.light.colour)


## The club's trail: the band between its radii, from where the stroke has reached back to where
## it trails, hot on its outer half. Along a row of the band the angle only rises or only falls,
## so the part of each row inside the sweep is one run of columns.
func _draw_trail(body: MonsterBody, canvas: CanvasItem) -> void:
	if _band_y.is_empty():
		_work_out_trail()
	var reached: float = lerpf(TRAIL_FROM, TRAIL_TO, clampf(_smear * 2.0, 0.0, 1.0))
	var trails: float = lerpf(TRAIL_FROM, TRAIL_TO, clampf(_smear * 1.3 - 0.3, 0.0, 1.0))
	var middle: Vector2 = (body.shift + TRAIL_AT).round()
	var per_trails: float = 1.0 / tan(deg_to_rad(trails)) if not is_zero_approx(trails) else INF
	var per_reached: float = 1.0 / tan(deg_to_rad(reached)) if not is_zero_approx(reached) else INF
	for row: int in _band_y.size():
		var y: int = _band_y[row]
		var left: float = _band_from[row]
		var right: float = _band_to[row]
		if y < 0:
			if trails >= 0.0:
				continue
			left = maxf(left, y * per_trails)
			if reached < 0.0:
				right = minf(right, y * per_reached)
		elif y > 0:
			if reached <= 0.0:
				continue
			left = maxf(left, y * per_reached)
			if trails > 0.0:
				right = minf(right, y * per_trails)
		elif trails > 0.0 or reached < 0.0:
			continue
		var first: int = ceili(left - 0.0001)
		var last: int = floori(right + 0.0001)
		var hot: int = _band_hot[row]
		_row(canvas, middle + Vector2(first, y), mini(last, hot - 1) - first + 1, body.light.colour)
		var from: int = maxi(first, hot)
		_row(canvas, middle + Vector2(from, y), last - from + 1, body.light.hot)


## A wave running both ways along the floor from where the club landed, [param share] of its run.
func _draw_wave(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var reach: float = WAVE_REACH * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = reach - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(reach)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(reach - 4.0) + 1 if reach >= 4.0 else 0
	var from: float = _struck_from.x + WAVE_AHEAD
	_wave_runs(canvas, from, gap, most, 0.0, light.hot)
	_wave_runs(canvas, from, maxi(gap, edge), most, -1.0, light.colour)


## The columns [param first] to [param last] pixels either side of [param middle] on row
## [param y]: one run when they meet in the middle.
func _wave_runs(
	canvas: CanvasItem, middle: float, first: int, last: int, y: float, colour: Color
) -> void:
	if first > last:
		return
	if first == 0:
		_row(canvas, Vector2(middle - last, y), last * 2 + 1, colour)
		return
	_row(canvas, Vector2(middle - last, y), last - first + 1, colour)
	_row(canvas, Vector2(middle + first, y), last - first + 1, colour)


## A row of [param wide] pixels from [param at] in [param colour], drawn as one.
func _row(canvas: CanvasItem, at: Vector2, wide: int, colour: Color) -> void:
	if wide <= 0:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2(wide, 1)), colour)
	if recording:
		for x: int in wide:
			drawn.append(colour)
			drawn_at.append(at.floor() + Vector2(x, 0.0))


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


## The trail's band for [method _draw_trail]: the pixels between its radii and its angles, row by
## row (along a row inside the sweep the band is one run, its inner half first).
static func _work_out_trail() -> void:
	var most: int = ceili(TRAIL_RADII.y) + 1
	for y: int in range(-most, most + 1):
		var first: int = most + 1
		var last: int = -most - 1
		var hot: int = most + 1
		for x: int in range(-most, most + 1):
			var distance: float = Vector2(x, y).length()
			if distance < TRAIL_RADII.x or distance > TRAIL_RADII.y:
				continue
			var angle: float = rad_to_deg(atan2(y, x))
			if angle < TRAIL_FROM or angle > TRAIL_TO:
				continue
			first = mini(first, x)
			last = maxi(last, x)
			if (distance - TRAIL_RADII.x) / (TRAIL_RADII.y - TRAIL_RADII.x) > 0.5:
				hot = mini(hot, x)
		if first <= last:
			_band_y.append(y)
			_band_from.append(first)
			_band_to.append(last)
			_band_hot.append(mini(hot, last + 1))


## True while the slack head drools: not from just before the stroke until it is nearly over.
static func _drools(u: float) -> bool:
	return bump(u, 1.9, 2.08, 2.8) < 0.2


static func _length(run: float) -> int:
	return 1 + floori(run * DROOL_MOST)
