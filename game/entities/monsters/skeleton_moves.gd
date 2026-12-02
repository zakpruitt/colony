class_name SkeletonMoves
extends MonsterMoves
## The skeleton (docs/style-bible.md, "Monsters in Deepglow") holds its greatsword upright in both
## hands; blade and head sway, and now and then its head chatters. The sword's runes drip, its tip
## glints, a rag of ten dark segments streams from its neck and waves, and smoke rises from its
## eyes. Its attack is a cut: the blade lifts back, then sweeps down through more than a quarter
## turn as it steps in 7, its jaw dropping, a trail along the sweep; at the blow a small wave
## ahead of it, five rays and eight motes.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the blade is
## furthest down its cut and the skeleton furthest forward as the game's blow lands.
const LANDS: float = 2.05
## Its head chatters for the first part of every so many seconds of its idle: from, to and every.
const CHATTER: Vector3 = Vector3(0.4, 1.0, 4.0)
## The runes' two drips: where each hangs from on the blade, its most pixels and its start; their
## run a second.
const DRIPS: Array[Vector2i] = [Vector2i(26, 19), Vector2i(20, 19)]
const DRIP_MOST: PackedInt32Array = [4, 3]
const DRIP_SEEDS: PackedFloat32Array = [0.1, 0.55]
const DRIP_RATE: float = 0.7
## The glint over the blade's tip: where, how often and for what share of that it shows.
const TIP: Vector2i = Vector2i(23, 1)
const GLINT_RATE: float = 0.5
const GLINT_EVERY: float = 1.5
const GLINT_FOR: float = 0.3
## The rag: how many segments, the body pixel the first hangs from (each further one a column
## back and 0.35 rows lower), its wave's speed and the lag of each segment along it.
const RAG: int = 10
const RAG_FROM: Vector2 = Vector2(9.0, 17.0)
const RAG_DROP: float = 0.35
const RAG_SPEED: float = 5.0
const RAG_LAG: float = 0.8
## The smoke off its eyes: so many a second, each for so long, from either eye's column (from its
## feet) at this height, drifting back and rising.
const SMOKE_RATE: float = 5.0
const SMOKE_LIFE: float = 0.6
const SMOKE_EYES: Vector2 = Vector2(-1.0, -4.0)
const SMOKE_HIGH: float = -28.0
const SMOKE_DRIFT: float = -3.0
## The trail: its middle from the feet, its radii, the angles it sweeps from and to (degrees, 0
## forward, negative up) and when, on the mock-up's clock.
const TRAIL_AT: Vector2 = Vector2(1.0, -19.0)
const TRAIL_RADII: Vector2 = Vector2(13.0, 18.0)
const TRAIL_FROM: float = -100.0
const TRAIL_TO: float = -2.0
const TRAIL_TIME: Vector2 = Vector2(1.94, 2.2)
## Further than any band reaches from its middle: an open side of a row's span stops here, so
## it rounds to a column.
const BAND_REACH: float = 64.0
## At the blow, ahead of its feet: the small wave's middle, its reach either way and life; the
## rays' start, how many and their life; the motes, how many.
const WAVE_AHEAD: float = 17.0
const WAVE_REACH: float = 20.0
const WAVE_LIFE: float = 0.5
const RAY_FROM: Vector2 = Vector2(17.0, -2.0)
const RAYS: int = 5
const RAY_LIFE: float = 0.35
const MOTES_AT: Vector2 = Vector2(17.0, -3.0)
const MOTES: int = 8

## Which way each ray points, as the sheet faces, and the trail's band about its middle row by
## row (each row's height from the middle, its first and last column, and the first column of its
## outer, hot, half): worked out as the first skeleton is made.
static var _ray_ways: PackedVector2Array = []
static var _band_y: PackedInt32Array = []
static var _band_from: PackedInt32Array = []
static var _band_to: PackedInt32Array = []
static var _band_hot: PackedInt32Array = []
## The sheet's pivot: a pixel of the body (which has no pivot or turn of its own) stands where the
## figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE
static var _fill: Color = Color.BLACK

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and its posed feet then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
## Each ray's length, drawn at the blow.
var _ray_lengths: PackedFloat32Array = []
var _drips_were: PackedFloat32Array = [0.0, 0.0]
## The lift and the cut, and the trail's share (below 0 for none), as last posed.
var _up: float = 0.0
var _down: float = 0.0
var _smear: float = -1.0


func _init() -> void:
	if _ray_ways.is_empty():
		_work_out_shapes()
		_fill = Deepglow.colour(&"fill")
	if _pivot.x < 0.0:
		_pivot = Vector2(
			PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/skeleton.png").pivot
		)
	_ray_lengths.resize(RAYS)


func lead() -> float:
	return 0.7


func tail() -> float:
	return 2.7 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var t: float = body.t
	_up = bump(u, 1.3, 1.85, 1.97)
	_down = bump(u, 1.95, 2.05, 2.7)
	var sway: float = sin(t * 2.2)
	var idle: float = fposmod(t, CHATTER.z)
	var chatter: float = 0.0
	if not body.attacking and idle >= CHATTER.x and idle < CHATTER.y:
		chatter = float(posmod(floori(t * 12.0), 2))
	body.part(&"blade", -(sway * 1.5 + 28.0 * _up - 96.0 * _down), Vector2(0.0, roundf(-2.0 * _up)))
	body.part(&"head", -(sway * 3.0 + 8.0 * _up - 9.0 * _down), Vector2(0.0, -chatter))
	body.part(&"jaw", 0.0, Vector2(0.0, 1.0 if _down > 0.4 else 0.0))
	body.shift = Vector2(7.0 * _down - 3.0 * _up, 0.0)
	body.lean = 9.0 * _down - 5.0 * _up
	body.squash = Vector2(1.0, 1.0 + 0.03 * _up - 0.04 * _down)
	var trailing: bool = u >= TRAIL_TIME.x and u < TRAIL_TIME.y
	_smear = seg(TRAIL_TIME.x, TRAIL_TIME.y, u) if trailing else -1.0
	for i: int in DRIPS.size():
		var run: float = fposmod(t * DRIP_RATE + DRIP_SEEDS[i], 1.0)
		if run < _drips_were[i] and _at_rest():
			var end: Vector2 = body.at_pixel(&"blade", DRIPS[i])
			end.y += _length(_drips_were[i], DRIP_MOST[i])
			body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.5)
		_drips_were[i] = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t - maxf(body.u - 2.0, 0.0)
	_struck_from = body.shift.round()
	for i: int in RAYS:
		_ray_lengths[i] = 7.0 + _rng.randf() * 5.0
	for i: int in MOTES:
		var at: Vector2 = _struck_from + MOTES_AT
		at += Vector2(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-2.0, 2.0))
		var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -30.0 * (0.4 + _rng.randf()))
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var t: float = body.t
	if _smear >= 0.0:
		_draw_trail(body, canvas)
	if _at_rest():
		for i: int in DRIPS.size():
			var top: Vector2 = body.at_pixel(&"blade", DRIPS[i])
			_draw_strand(
				canvas, top, fposmod(t * DRIP_RATE + DRIP_SEEDS[i], 1.0), DRIP_MOST[i], light
			)
		if fposmod(t * GLINT_RATE, GLINT_EVERY) < GLINT_FOR:
			dot(canvas, body.at_pixel(&"blade", TIP), light.hot)
	_draw_rag(body, canvas)
	_draw_smoke(body, canvas)
	var age: float = t - _struck_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)
	if age >= 0.0 and age < RAY_LIFE:
		_draw_rays(canvas, age / RAY_LIFE, light)


## The angle in degrees its blade stands turned forward of upright, as last posed.
func blade_turn(body: MonsterBody) -> float:
	return body.turns[&"blade"] if body.turns.has(&"blade") else 0.0


## The rag: ten segments of two pixels (three for the four nearest the neck) trailing back from
## the neck, waving more toward the end, its end dim above and below.
func _draw_rag(body: MonsterBody, canvas: CanvasItem) -> void:
	var form: Transform2D = body.figure()
	for i: int in RAG:
		var wave: float = sin(body.t * RAG_SPEED - i * RAG_LAG) * (i / 3.0)
		var row: float = roundf(RAG_FROM.y + i * RAG_DROP + wave)
		var at: Vector2 = _on_body(form, Vector2(RAG_FROM.x - i, row))
		_rect(canvas, at, Vector2(1.0, 3.0 if i < 4 else 2.0), _fill)
		if i == RAG - 1:
			dot(canvas, at + Vector2(0.0, -1.0), body.light.dim)
			dot(canvas, at + Vector2(0.0, 2.0), body.light.dim)


## Smoke rising off its eyes, a wisp every fifth of a second, each dim for its life, drifting
## back and wavering. Worked out from its clock alone, so it keeps no state.
func _draw_smoke(body: MonsterBody, canvas: CanvasItem) -> void:
	var slots: int = ceili(SMOKE_RATE * SMOKE_LIFE)
	var every: float = slots / SMOKE_RATE
	var eyes: float = body.shift.round().x
	for i: int in slots:
		var cycle: float = body.t / every + float(i) / slots
		var age: float = fposmod(cycle, 1.0) * every
		if age >= SMOKE_LIFE:
			continue
		var luck: float = _luck(floorf(cycle) * 7.0 + i)
		var from := Vector2(eyes + (SMOKE_EYES.x if luck < 0.5 else SMOKE_EYES.y), SMOKE_HIGH)
		var rise: float = -9.0 - 5.0 * luck
		var waver: float = sin(age * 3.0 + luck * TAU) * (1.0 + age * 2.0)
		var at: Vector2 = from + Vector2(SMOKE_DRIFT * age + waver, rise * age)
		dot(canvas, at.round(), body.light.dim)


## The cut's trail: the band between its radii, from where the stroke has reached back to where
## it trails, hot on its outer half; along a row inside the sweep it is one run of columns.
func _draw_trail(body: MonsterBody, canvas: CanvasItem) -> void:
	var reached: float = lerpf(TRAIL_FROM, TRAIL_TO, clampf(_smear * 2.0, 0.0, 1.0))
	var trails: float = lerpf(TRAIL_FROM, TRAIL_TO, clampf(_smear * 1.3 - 0.3, 0.0, 1.0))
	var low: float = minf(reached, trails)
	var high: float = maxf(reached, trails)
	var low_cot: float = _cot(low)
	var high_cot: float = _cot(high)
	var middle: Vector2 = (body.shift + TRAIL_AT).round()
	var light: DeepglowTone = body.light
	for row: int in _band_y.size():
		var y: int = _band_y[row]
		var span: Vector2 = _within(y, low, high, low_cot, high_cot)
		var first: int = maxi(
			_band_from[row], ceili(clampf(span.x, -BAND_REACH, BAND_REACH) - 0.0001)
		)
		var last: int = mini(
			_band_to[row], floori(clampf(span.y, -BAND_REACH, BAND_REACH) + 0.0001)
		)
		if first > last:
			continue
		var hot: int = _band_hot[row]
		var pale: int = mini(last, hot - 1) - first + 1
		_rect(canvas, middle + Vector2(first, y), Vector2(pale, 1.0), light.colour)
		var from: int = maxi(first, hot)
		_rect(canvas, middle + Vector2(from, y), Vector2(last - from + 1, 1.0), light.hot)


## A strand of [param most] pixels at most hanging from [param top], [param run] of its way.
func _draw_strand(
	canvas: CanvasItem, top: Vector2, run: float, most: int, light: DeepglowTone
) -> void:
	var length: int = _length(run, most)
	if length > 1:
		_rect(canvas, top, Vector2(1.0, length - 1), light.colour)
	dot(canvas, top + Vector2(0.0, length - 1), light.hot)


## The small wave running both ways along the floor ahead of it, [param share] of its run.
func _draw_wave(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var reach: float = WAVE_REACH * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = reach - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(reach)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(reach - 4.0) + 1 if reach >= 4.0 else 0
	var middle: float = _struck_from.x + WAVE_AHEAD
	_wave_runs(canvas, middle, gap, most, 0.0, light.hot)
	_wave_runs(canvas, middle, maxi(gap, edge), most, -1.0, light.colour)


## The columns [param first] to [param last] pixels either side of [param middle] on row
## [param y]: one run when they meet in the middle.
func _wave_runs(
	canvas: CanvasItem, middle: float, first: int, last: int, y: float, colour: Color
) -> void:
	if first > last:
		return
	if first == 0:
		_rect(canvas, Vector2(middle - last, y), Vector2(last * 2 + 1, 1.0), colour)
		return
	_rect(canvas, Vector2(middle - last, y), Vector2(last - first + 1, 1.0), colour)
	_rect(canvas, Vector2(middle + first, y), Vector2(last - first + 1, 1.0), colour)


## The five rays [param share] of their life: each a streak running out from ahead of its feet,
## hot at first.
func _draw_rays(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var colour: Color = light.hot if share < 0.4 else light.colour
	var from: Vector2 = _struck_from + RAY_FROM
	for i: int in RAYS:
		var length: float = _ray_lengths[i]
		var near: Vector2 = (from + _ray_ways[i] * length * out * 0.8).round()
		var far: Vector2 = (from + _ray_ways[i] * length * (0.3 + out)).round()
		line(canvas, near, far, colour)


## A rectangle of [param size] pixels from [param at] in [param colour], drawn as one.
func _rect(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), size), colour)
	if recording:
		for y: int in int(size.y):
			for x: int in int(size.x):
				drawn.append(colour)
				drawn_at.append(at.floor() + Vector2(x, y))


## True while it stands at rest, neither lifting nor cutting.
func _at_rest() -> bool:
	return _up < 0.05 and _down < 0.05


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


## The cotangent of [param degrees]; 0 for none, where [method _within] never asks it.
static func _cot(degrees: float) -> float:
	return 1.0 / tan(deg_to_rad(degrees)) if degrees != 0.0 else 0.0


## The columns of row [param y] (from the trail's middle) whose angle lies from [param low] to
## [param high] degrees, whose cotangents are [param low_cot] and [param high_cot] (taken once a
## draw): along a row above the middle the angle rises with x, below it falls.
static func _within(y: int, low: float, high: float, low_cot: float, high_cot: float) -> Vector2:
	var span := Vector2(-INF, INF)
	if y < 0:
		if low >= 0.0:
			return Vector2(INF, -INF)
		span.x = y * low_cot
		if high < 0.0:
			span.y = y * high_cot
	elif y > 0:
		if high <= 0.0:
			return Vector2(INF, -INF)
		span.x = y * high_cot
		if low > 0.0:
			span.y = y * low_cot
	elif low > 0.0 or high < 0.0:
		return Vector2(INF, -INF)
	else:
		span.x = 0.0
	return span


## The rays' ways and the trail's band.
static func _work_out_shapes() -> void:
	for i: int in RAYS:
		var angle: float = PI * (0.3 + i * 0.1)
		_ray_ways.append(Vector2(-cos(angle), -sin(angle)))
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


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2) -> Vector2:
	return (form * (pixel + Vector2(0.5, 0.5) - _pivot)).floor()


## A number from 0 to 1 that [param seed_at] always gives, and its neighbours do not.
static func _luck(seed_at: float) -> float:
	return fposmod(sin(seed_at * 12.9898) * 43758.5453, 1.0)


static func _length(run: float, most: int) -> int:
	return 1 + floori(run * most)
