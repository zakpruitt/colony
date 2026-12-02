class_name WraithMoves
extends MonsterMoves
## The wraith (docs/style-bible.md, "Monsters in Deepglow") floats 5 pixels up, drifting and
## leaning, its lamp arm swaying; the lamp is a hot disc under its hand with a pale pixel above,
## and it leaks a strand. Six tatters bob under its hem and smoke falls from it. Its attack: it
## lifts the lamp and leans back as the lamp swells and its eyes go hot; at the blow three wisps
## fly forward from the lamp and a halo opens on it, and it drifts back 4.

const HOVER: float = 5.0
## The arm pixel the lamp hangs under, and how far under it the disc's middle is.
const LAMP: Vector2i = Vector2i(24, 16)
const DISC_BELOW: float = 1.0
const DISC_RADIUS: float = 1.5
## The lamp's leak: how far under the lamp it hangs from, its most pixels, its run and start.
const LEAK_BELOW: float = 3.0
const LEAK_MOST: int = 5
const LEAK_RATE: float = 0.45
const LEAK_SEED: float = 0.2
## Its eyes, body pixels that go hot in the wind-up.
const EYES: Array[Vector2i] = [Vector2i(13, 6), Vector2i(10, 6)]
## The tatters: how many, the body pixel the first hangs from (each further one two columns back
## and a row or so lower).
const TATTERS: int = 6
const TATTER_FROM: Vector2i = Vector2i(15, 25)
## The smoke falling from its hem: so many a second, each for so long, from how far either side
## of its middle and how high over its floating feet.
const SMOKE_RATE: float = 4.0
const SMOKE_LIFE: float = 0.9
const SMOKE_SPREAD: float = 5.0
const SMOKE_HIGH: float = -2.0
## How far back it drifts after the blow.
const DRIFT: float = 4.0
## The wisps thrown at the blow: how many, how fast, how much speed each keeps each sixtieth of a
## second, and their life.
const WISPS: int = 3
const WISP_DRAG: float = 0.97
const WISP_LIFE: float = 0.6
## The halo opening on the lamp: its life, its radius from first to last, and when it is dashed.
const HALO_LIFE: float = 0.45
const HALO_RADII: Vector2 = Vector2(5.0, 16.0)
const HALO_DASHED: float = 0.6
const DASHES: int = 24
## The lamp's flare is kept in the body's nudges under a name no part has, so an ease from a
## cancelled wind-up blends it with the arm.
const GLOW: StringName = &"lamp_glow"

## Every place a ring about its middle can hold, nearer distances first, with its distance and
## whether it is lit once the ring is dashed; where in those the places [code]k[/code] to
## [code]k + 1[/code] pixels out begin, by [code]k[/code]. Worked out as the first wraith is made.
static var _ring_at: PackedVector2Array = []
static var _ring_far: PackedFloat32Array = []
static var _ring_dash: PackedByteArray = []
static var _ring_starts: PackedInt32Array = []
## How fast each wisp leaves, as the sheet faces, and how much a wisp's speed wanes a second.
static var _wisp_speeds: PackedVector2Array = []
static var _wane: float = 0.0
## The sheet's pivot: a pixel of the body (which has no pivot or turn of its own) stands where the
## figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE

## The game's clock when its last blow landed, and where the lamp was then; none before the first.
var _struck_at: float = -INF
var _struck_lamp: Vector2 = Vector2.ZERO
var _leak_was: float = 0.0


func _init() -> void:
	if _ring_at.is_empty():
		_work_out_shapes()
	if _pivot.x < 0.0:
		_pivot = Vector2(PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/wraith.png").pivot)


func hover() -> float:
	return HOVER


func lead() -> float:
	return 0.7


func tail() -> float:
	return 0.8


func pose(body: MonsterBody) -> void:
	var u: float = body.u
	var t: float = body.t
	var glow: float = bump(u, 1.3, 1.95, 2.3)
	var drift: float = bump(u, 1.95, 2.1, 2.8)
	body.shift = Vector2(-sin(t * 1.1) * 2.0 - DRIFT * drift, sin(t * 2.1) * 2.5)
	body.lean = -sin(t * 1.1) * 3.0 - 5.0 * glow
	body.part(&"arm", -sin(t * 2.1) * 4.0 - 18.0 * glow)
	body.part(GLOW, 0.0, Vector2(glow, 0.0))
	var leak: float = fposmod(t * LEAK_RATE + LEAK_SEED, 1.0)
	if leak < _leak_was and glow < 0.5:
		var end: Vector2 = lamp(body) + Vector2(0.0, LEAK_BELOW + _length(_leak_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_leak_was = leak


func landed(body: MonsterBody) -> void:
	_struck_at = body.t - maxf(body.u - 2.0, 0.0)
	_struck_lamp = lamp(body)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var t: float = body.t
	var form: Transform2D = body.figure()
	var glow: float = flare(body)
	var at: Vector2 = lamp(body)
	_draw_disc(canvas, at + Vector2(0.0, DISC_BELOW), DISC_RADIUS + glow, light.hot)
	dot(canvas, at + Vector2(0.0, -1.0 - roundf(glow)), light.colour)
	if glow < 0.5:
		_draw_leak(canvas, at + Vector2(0.0, LEAK_BELOW), t, light)
	if glow > 0.4:
		for eye: Vector2i in EYES:
			dot(canvas, _on_body(form, Vector2(eye)), light.hot)
	for i: int in TATTERS:
		var hangs: Vector2 = _tatter(form, t, i)
		if hangs.is_finite():
			dot(canvas, hangs, light.dim)
	_draw_smoke(body, canvas)
	var age: float = t - _struck_at
	if age >= 0.0 and age < WISP_LIFE:
		_draw_wisps(canvas, age, t, light)
	if age >= 0.0 and age < HALO_LIFE:
		_draw_halo(canvas, _struck_lamp, age / HALO_LIFE, light.colour)


## Where its lamp hangs as [param body] stands (its arm as posed, or as eased once the rig
## settles), from its feet as the sheet faces.
static func lamp(body: MonsterBody) -> Vector2:
	return body.at_pixel(&"arm", LAMP)


## How far its lamp has flared, from 0 to 1, as [param body] stands.
static func flare(body: MonsterBody) -> float:
	return body.nudges[GLOW].x if body.nudges.has(GLOW) else 0.0


## Where tatter [param index] hangs under its hem as [param body] stands, from its feet as the
## sheet faces; not finite while that tatter is hidden.
func tatter(body: MonsterBody, index: int) -> Vector2:
	return _tatter(body.figure(), body.t, index)


func _tatter(form: Transform2D, t: float, index: int) -> Vector2:
	if sin(t * 2.3 + index * 2.1) <= -0.3:
		return Vector2.INF
	var hem := Vector2(TATTER_FROM.x - 2 * index, TATTER_FROM.y + posmod(index * 3, 4))
	var bob := Vector2(
		-roundf(sin(t * 2.0 + index) * 1.5), roundf(2.0 + 2.0 * sin(t * 3.0 + index * 1.3))
	)
	return _on_body(form, hem) + bob


## Where wisp [param index] is [param age] seconds after it left the lamp at [param from]: it
## slows as it goes.
static func wisp_at(from: Vector2, index: int, age: float) -> Vector2:
	return from + _wisp_speeds[index] * (1.0 - exp(-_wane * age)) / _wane


## The three wisps [param age] seconds after the blow: each a hot head with a tail of its
## colour behind it and a dim pixel further back, bobbing as it flies.
func _draw_wisps(canvas: CanvasItem, age: float, t: float, light: DeepglowTone) -> void:
	for i: int in WISPS:
		var head: Vector2 = wisp_at(_struck_lamp, i, age)
		head.y += sin(t * 9.0 + i * 2.0) * 1.5
		head = head.floor()
		dot(canvas, head, light.hot)
		_rect(canvas, head + Vector2(-2.0, 0.0), Vector2(2.0, 1.0), light.colour)
		dot(canvas, head + Vector2(-4.0, 0.0), light.dim)


## A disc of [param radius] about [param middle] in [param colour], a row at a time.
func _draw_disc(canvas: CanvasItem, middle: Vector2, radius: float, colour: Color) -> void:
	var reach: int = ceili(radius)
	var most: float = radius * radius + 0.3
	for y: int in range(-reach, reach + 1):
		var room: float = most - y * y
		if room < 0.0:
			continue
		var half: int = floori(sqrt(room))
		_rect(canvas, middle.floor() + Vector2(-half, y), Vector2(half * 2 + 1, 1.0), colour)


## The lamp's leak hanging from [param top]: it stretches, thins past seven tenths of its run,
## and lets go.
func _draw_leak(canvas: CanvasItem, top: Vector2, t: float, light: DeepglowTone) -> void:
	var run: float = fposmod(t * LEAK_RATE + LEAK_SEED, 1.0)
	var length: int = _length(run)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), light.hot if j == length - 1 else light.colour)


## Smoke falling from its hem, a wisp every quarter of a second, each dim for its life, drifting
## back and wavering. Worked out from its clock alone, so it keeps no state.
func _draw_smoke(body: MonsterBody, canvas: CanvasItem) -> void:
	var slots: int = ceili(SMOKE_RATE * SMOKE_LIFE)
	var every: float = slots / SMOKE_RATE
	var feet: Vector2 = body.shift.round() + Vector2(0.0, -HOVER + SMOKE_HIGH)
	for i: int in slots:
		var cycle: float = body.t / every + float(i) / slots
		var age: float = fposmod(cycle, 1.0) * every
		if age >= SMOKE_LIFE:
			continue
		var luck: float = _luck(floorf(cycle) * 7.0 + i)
		var fall: float = 6.0 + 5.0 * fposmod(luck * 7.0, 1.0)
		var waver: float = sin(age * 3.0 + luck * TAU) * (1.0 + age * 2.0)
		var from: Vector2 = feet + Vector2((luck - 0.5) * 2.0 * SMOKE_SPREAD, 0.0)
		dot(canvas, (from + Vector2(-2.0 * age + waver, fall * age)).round(), body.light.dim)


## A one-pixel ring about [param middle] [param share] of its life, growing, dashed late on:
## whole, each row of it is one or two runs; dashed, its places are taken from the ring.
func _draw_halo(canvas: CanvasItem, middle: Vector2, share: float, colour: Color) -> void:
	var out: float = 1.0 - (1.0 - share) * (1.0 - share)
	var radius: float = HALO_RADII.x + (HALO_RADII.y - HALO_RADII.x) * out
	var dashed: bool = share >= HALO_DASHED
	if not dashed:
		_draw_whole_ring(canvas, middle.round(), radius, colour)
		return
	var last: int = _ring_starts.size() - 1
	var first: int = _ring_starts[clampi(floori(radius - 1.0), 0, last)]
	var end: int = _ring_starts[clampi(floori(radius) + 1, 0, last)]
	for i: int in range(first, end):
		if _ring_far[i] < radius - 1.0 or _ring_far[i] > radius:
			continue
		if _ring_dash[i] == 1:
			dot(canvas, middle.round() + _ring_at[i], colour)


## Every pixel from [param radius] - 1 to [param radius] out from [param middle], a row at a time.
func _draw_whole_ring(canvas: CanvasItem, middle: Vector2, radius: float, colour: Color) -> void:
	var inner: float = radius - 1.0
	var reach: int = floori(radius)
	for y: int in range(-reach, reach + 1):
		var far: int = floori(sqrt(radius * radius - y * y))
		var room: float = inner * inner - y * y
		var near: int = ceili(sqrt(room)) if room > 0.0 else 0
		if near > far:
			continue
		if near == 0:
			_rect(canvas, middle + Vector2(-far, y), Vector2(far * 2 + 1, 1.0), colour)
			continue
		var wide := Vector2(far - near + 1, 1.0)
		_rect(canvas, middle + Vector2(near, y), wide, colour)
		_rect(canvas, middle + Vector2(-far, y), wide, colour)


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


## The wisps' speeds and the halo's ring: two passes over the square, counting each whole
## distance's places and then setting them.
static func _work_out_shapes() -> void:
	for i: int in WISPS:
		_wisp_speeds.append(Vector2(80.0 + i * 20.0, -20.0 + i * 20.0))
	_wane = -60.0 * log(WISP_DRAG)
	var most: int = ceili(HALO_RADII.y) + 1
	var counts: PackedInt32Array = []
	counts.resize(most + 2)
	counts.fill(0)
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var far: float = Vector2(x, y).length()
			if far <= HALO_RADII.y and far >= HALO_RADII.x - 1.0:
				counts[floori(far) + 1] += 1
	_ring_starts.resize(most + 2)
	_ring_starts.fill(0)
	for k: int in range(1, most + 2):
		_ring_starts[k] = _ring_starts[k - 1] + counts[k]
	var size: int = _ring_starts[most + 1]
	_ring_at.resize(size)
	_ring_far.resize(size)
	_ring_dash.resize(size)
	var next: PackedInt32Array = _ring_starts.duplicate()
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var far: float = Vector2(x, y).length()
			if far <= HALO_RADII.y and far >= HALO_RADII.x - 1.0:
				var index: int = next[floori(far)]
				next[floori(far)] += 1
				_ring_at[index] = Vector2(x, y)
				_ring_far[index] = far
				var around: float = (rad_to_deg(atan2(x, -y)) + 180.0) / 360.0
				_ring_dash[index] = 1 if floori(around * DASHES) % 2 == 1 else 0


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2) -> Vector2:
	return (form * (pixel + Vector2(0.5, 0.5) - _pivot)).floor()


## A number from 0 to 1 that [param seed_at] always gives, and its neighbours do not.
static func _luck(seed_at: float) -> float:
	return fposmod(sin(seed_at * 12.9898) * 43758.5453, 1.0)


static func _length(run: float) -> int:
	return 1 + floori(run * LEAK_MOST)
