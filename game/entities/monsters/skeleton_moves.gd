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
## How long before its blow its wind-up begins, on the mock-up's clock.
const LEAD: float = 0.7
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

## Which way each ray points, as the sheet faces, and the trail: worked out as the first skeleton
## is made.
static var _ray_ways: PackedVector2Array = []
static var _trail: MonsterBand
static var _fill: Color = Color.BLACK

## Its sheet's pivot, which a pixel of the body is placed from ([method on_body]).
var _pivot: Vector2 = pivot_of(&"skeleton")
## How long before it was told its last blow had landed, and its posed feet then.
var _late: float = 0.0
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
	_ray_lengths.resize(RAYS)


func lead() -> float:
	return LEAD


func tail() -> float:
	return 2.7 - LANDS


func pose(body: MonsterBody) -> void:
	_seed_luck(body)
	var u: float = mock(body.u, LEAD, LANDS)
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
			end.y += strand_length(_drips_were[i], DRIP_MOST[i])
			body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.5)
		_drips_were[i] = run


func landed(body: MonsterBody) -> void:
	_late = maxf(body.u - 2.0, 0.0)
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
		_trail.draw(self, canvas, (body.shift + TRAIL_AT).round(), _smear, light)
	if _at_rest():
		for i: int in DRIPS.size():
			var top: Vector2 = body.at_pixel(&"blade", DRIPS[i])
			_draw_rune_drip(
				canvas, top, fposmod(t * DRIP_RATE + DRIP_SEEDS[i], 1.0), DRIP_MOST[i], light
			)
		if fposmod(t * GLINT_RATE, GLINT_EVERY) < GLINT_FOR:
			dot(canvas, body.at_pixel(&"blade", TIP), light.hot)
	_draw_rag(body, canvas)
	_draw_eye_smoke(body, canvas)
	var age: float = body.struck + _late
	if age >= 0.0 and age < WAVE_LIFE:
		MonsterPieces.wave(
			self, canvas, age / WAVE_LIFE, _struck_from.x + WAVE_AHEAD, WAVE_REACH, light
		)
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
		var at: Vector2 = on_body(form, Vector2(RAG_FROM.x - i, row), _pivot)
		rect(canvas, at, Vector2(1.0, 3.0 if i < 4 else 2.0), _fill)
		if i == RAG - 1:
			dot(canvas, at + Vector2(0.0, -1.0), body.light.dim)
			dot(canvas, at + Vector2(0.0, 2.0), body.light.dim)


## Smoke rising off its eyes, a wisp every fifth of a second, each dim for its life, drifting
## back and wavering. Worked out from its clock alone, so it keeps no state.
func _draw_eye_smoke(body: MonsterBody, canvas: CanvasItem) -> void:
	var slots: int = ceili(SMOKE_RATE * SMOKE_LIFE)
	var every: float = slots / SMOKE_RATE
	var eyes: float = body.shift.round().x
	for i: int in slots:
		var cycle: float = body.t / every + float(i) / slots
		var age: float = fposmod(cycle, 1.0) * every
		if age >= SMOKE_LIFE:
			continue
		var luck: float = luck_of(floorf(cycle) * 7.0 + i)
		var from := Vector2(eyes + (SMOKE_EYES.x if luck < 0.5 else SMOKE_EYES.y), SMOKE_HIGH)
		var rise: float = -9.0 - 5.0 * luck
		var waver: float = sin(age * 3.0 + luck * TAU) * (1.0 + age * 2.0)
		var at: Vector2 = from + Vector2(SMOKE_DRIFT * age + waver, rise * age)
		dot(canvas, at.round(), body.light.dim)


## A rune's drip of [param most] pixels at most hanging from [param top], [param run] of its way:
## a solid line, its last pixel hot.
func _draw_rune_drip(
	canvas: CanvasItem, top: Vector2, run: float, most: int, light: DeepglowTone
) -> void:
	var length: int = strand_length(run, most)
	if length > 1:
		rect(canvas, top, Vector2(1.0, length - 1), light.colour)
	dot(canvas, top + Vector2(0.0, length - 1), light.hot)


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


## True while it stands at rest, neither lifting nor cutting.
func _at_rest() -> bool:
	return _up < 0.05 and _down < 0.05


## The rays' ways and the trail.
static func _work_out_shapes() -> void:
	_trail = MonsterBand.new(TRAIL_RADII, TRAIL_FROM, TRAIL_TO)
	for i: int in RAYS:
		var angle: float = PI * (0.3 + i * 0.1)
		_ray_ways.append(Vector2(-cos(angle), -sin(angle)))
