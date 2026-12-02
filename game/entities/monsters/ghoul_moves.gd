class_name GhoulMoves
extends MonsterMoves
## The ghoul (docs/style-bible.md, "Monsters in Deepglow") crouches and sways, its jaw hanging open
## on a lit mouth from which two strands drip; now and then its head twitches and its claw
## scratches, and two chain links hang from its manacle. Its attack is a lunge and a rake: it
## crouches lower, its jaw wider and its eye glaring, both claws drawn back; then it lunges 10
## forward as the claws swing through one after the other, three trails behind them, and its jaw
## snaps shut. At the blow seven motes rise and four drops of goo are spat forward.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the lunge is
## furthest as the game's blow lands.
const LANDS: float = 2.06
## The body pixel at the front top corner of its mouth, and the mouth's width.
const MOUTH: Vector2 = Vector2(27.0, 13.0)
const MOUTH_WIDE: int = 5
## The two strands from the mouth: how far behind its front corner each hangs, its most pixels and
## its start; their run a second.
const STRANDS: PackedInt32Array = [0, 3]
const STRAND_MOST: PackedInt32Array = [4, 3]
const STRAND_SEEDS: PackedFloat32Array = [0.2, 0.65]
const STRAND_RATE: float = 0.7
## Its eye, on the head, that glares in the wind-up.
const EYE: Vector2i = Vector2i(27, 9)
## The claw pixel its chain links hang from.
const MANACLE: Vector2i = Vector2i(21, 20)
## The trails: each one's middle from the feet, radii, the angles it sweeps from and to (degrees,
## 0 forward, negative up), and how much of the stroke's share it has reached.
const TRAILS_AT: Array[Vector2] = [Vector2(4.0, -11.0), Vector2(4.0, -11.0), Vector2(0.0, -11.0)]
const TRAILS_RADII: Array[Vector2] = [Vector2(12.0, 14.0), Vector2(15.0, 16.0), Vector2(12.0, 13.0)]
const TRAILS_FROM: PackedFloat32Array = [35.0, 30.0, 25.0]
const TRAILS_TO: PackedFloat32Array = [-40.0, -35.0, -45.0]
const TRAILS_PACE: PackedFloat32Array = [1.0, 1.0, 0.8]
const TRAIL_TIME: Vector2 = Vector2(1.95, 2.2)
## Further than any band reaches from its middle: an open side of a row's span stops here, so
## it rounds to a column.
const BAND_REACH: float = 64.0
## At the blow: the motes, from where and how many; the goo spat forward, how many.
const MOTES_AT: Vector2 = Vector2(18.0, -9.0)
const MOTES: int = 7
const GOO: int = 4
## Its glare is kept in the body's nudges under a name no part has, so an ease from a cancelled
## wind-up blends it with the jaw and head.
const GLARE: StringName = &"glare"

## The trails' bands about their middles row by row, one after another (where each begins in
## them, by trail): each row's height from the middle, its first and last column, and the first
## column of its outer, hot, half. Worked out as the first ghoul is made.
static var _band_starts: PackedInt32Array = []
static var _band_y: PackedInt32Array = []
static var _band_from: PackedInt32Array = []
static var _band_to: PackedInt32Array = []
static var _band_hot: PackedInt32Array = []
## The sheet's pivot: a pixel of the body (which has no pivot or turn of its own) stands where the
## figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed; none before the first.
var _struck_at: float = -INF
var _strands_were: PackedFloat32Array = [0.0, 0.0]
## The trails' share (below 0 for none), as last posed.
var _smear: float = -1.0


func _init() -> void:
	if _band_starts.is_empty():
		_work_out_trails()
	if _pivot.x < 0.0:
		_pivot = Vector2(PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/ghoul.png").pivot)


func lead() -> float:
	return 0.6


func tail() -> float:
	return 2.65 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var t: float = body.t
	var crouch: float = bump(u, 1.4, 1.9, 2.0)
	var lunge: float = bump(u, 1.95, 2.06, 2.6)
	var rake: float = bump(u, 1.99, 2.1, 2.65)
	var snap: float = bump(u, 2.0, 2.05, 2.25)
	var sway: float = sin(t * 1.8)
	var twitch: float = sin(t * 40.0) * 7.0 if sin(t * 0.9 + 2.0) > 0.93 else 0.0
	var scratch: float = sin(t * 11.0) * 6.0 if sin(t * 0.7) > 0.6 else 0.0
	var open: int = maxi(0, roundi((1.4 + 0.6 * sway + 2.0 * crouch) * (1.0 - snap)))
	var nod: float = sway * 4.0 + 8.0 * crouch - 10.0 * lunge + twitch
	body.part(&"head", -nod)
	body.part(&"jaw", -nod, Vector2(0.0, open))
	body.part(GLARE, 0.0, Vector2(crouch, 0.0))
	var swing: float = sway * 5.0 - 55.0 * crouch + 70.0 * lunge
	body.part(&"claw", -(swing + scratch * (1.0 - crouch) * (1.0 - lunge)))
	body.part(&"claw_back", -(-sway * 5.0 - 40.0 * crouch + 62.0 * rake))
	body.shift = Vector2(10.0 * lunge - 3.0 * crouch, 0.0)
	body.lean = 9.0 * lunge - 5.0 * crouch - 1.5 * sway
	body.squash = Vector2(1.0, 1.0 + sway * 0.035 - 0.05 * crouch)
	var trailing: bool = u >= TRAIL_TIME.x and u < TRAIL_TIME.y
	_smear = seg(TRAIL_TIME.x, TRAIL_TIME.y, u) if trailing else -1.0
	var form: Transform2D = body.figure()
	for i: int in STRANDS.size():
		var run: float = fposmod(t * STRAND_RATE + STRAND_SEEDS[i], 1.0)
		if run < _strands_were[i] and open > 0:
			var end: Vector2 = (
				_strand_top(form, open, i) + Vector2(0.0, _length(_strands_were[i], i))
			)
			body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.5)
		_strands_were[i] = run


func landed(body: MonsterBody) -> void:
	_struck_at = body.t - maxf(body.u - 2.0, 0.0)
	var feet: Vector2 = body.shift.round()
	for i: int in MOTES:
		var at: Vector2 = feet + MOTES_AT
		at += Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 2.0))
		var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -18.0 * (0.4 + _rng.randf()))
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)
	var mouth: Vector2 = _strand_top(body.figure(), gape(body), 0)
	for i: int in GOO:
		var velocity := Vector2(30.0 + _rng.randf() * 50.0, -20.0 - _rng.randf() * 40.0)
		body.shed(MonsterMoves.Bit.GOO, mouth, velocity, 1.4)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	var form: Transform2D = body.figure()
	var open: int = gape(body)
	if open > 0:
		var corner: Vector2 = _on_body(form, MOUTH)
		var back: Vector2 = corner - Vector2(MOUTH_WIDE - 1, 0.0)
		_rect(canvas, back, Vector2(MOUTH_WIDE, open), light.colour)
		var deep: Vector2 = Vector2(MOUTH_WIDE - 2, maxi(1, open - 1))
		_rect(canvas, back + Vector2(1.0, 0.0), deep, light.hot)
		for i: int in STRANDS.size():
			var run: float = fposmod(body.t * STRAND_RATE + STRAND_SEEDS[i], 1.0)
			var length: int = _length(run, i)
			var top: Vector2 = _strand_top(form, open, i)
			if length > 1:
				_rect(canvas, top, Vector2(1.0, length - 1), light.colour)
			dot(canvas, top + Vector2(0.0, length - 1), light.hot)
	var glare: float = body.nudges[GLARE].x if body.nudges.has(GLARE) else 0.0
	if glare > 0.3:
		var eye: Vector2 = body.at_pixel(&"head", EYE)
		dot(canvas, eye, light.hot)
		dot(canvas, eye + Vector2(1.0, 0.0), light.colour)
	var manacle: Vector2 = body.at_pixel(&"claw", MANACLE)
	for j: int in range(0, 3, 2):
		var sway: float = -roundf(sin(body.t * 3.2 + j * 0.5) * j * 0.5)
		dot(canvas, manacle + Vector2(sway, j), light.dim)
	if _smear >= 0.0:
		for i: int in TRAILS_AT.size():
			_draw_trail(body, canvas, i)


## How many pixels its jaw hangs open as [param body] stands (as posed, or as eased once the rig
## settles): the jaw's nudge, in the whole pixels the rig places it by.
static func gape(body: MonsterBody) -> int:
	var jaw: Vector2 = body.nudges[&"jaw"] if body.nudges.has(&"jaw") else Vector2.ZERO
	return maxi(0, roundi(jaw.y))


## Trail [param index]: the band between its radii, from where its stroke has reached back to
## where it trails, hot on its outer half; along a row inside the sweep it is one run of columns.
func _draw_trail(body: MonsterBody, canvas: CanvasItem, index: int) -> void:
	var share: float = clampf(_smear * TRAILS_PACE[index], 0.0, 1.0)
	var from: float = TRAILS_FROM[index]
	var to: float = TRAILS_TO[index]
	var reached: float = lerpf(from, to, clampf(share * 2.0, 0.0, 1.0))
	var trails: float = lerpf(from, to, clampf(share * 1.3 - 0.3, 0.0, 1.0))
	var low: float = minf(reached, trails)
	var high: float = maxf(reached, trails)
	var low_cot: float = _cot(low)
	var high_cot: float = _cot(high)
	var middle: Vector2 = (body.shift + TRAILS_AT[index]).round()
	for row: int in range(_band_starts[index], _band_starts[index + 1]):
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
		_rect(canvas, middle + Vector2(first, y), Vector2(pale, 1.0), body.light.colour)
		var outer: int = maxi(first, hot)
		_rect(canvas, middle + Vector2(outer, y), Vector2(last - outer + 1, 1.0), body.light.hot)


## Where strand [param index] hangs from: under a jaw [param open] pixels open, at the mouth's
## columns, in the figure [param form].
func _strand_top(form: Transform2D, open: int, index: int) -> Vector2:
	var corner: Vector2 = _on_body(form, MOUTH)
	return corner + Vector2(-STRANDS[index], open + 2)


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


## The trails' bands for [method _draw_trail].
static func _work_out_trails() -> void:
	for index: int in TRAILS_AT.size():
		_band_starts.append(_band_y.size())
		var radii: Vector2 = TRAILS_RADII[index]
		var low: float = minf(TRAILS_FROM[index], TRAILS_TO[index])
		var high: float = maxf(TRAILS_FROM[index], TRAILS_TO[index])
		var most: int = ceili(radii.y) + 1
		for y: int in range(-most, most + 1):
			var first: int = most + 1
			var last: int = -most - 1
			var hot: int = most + 1
			for x: int in range(-most, most + 1):
				var distance: float = Vector2(x, y).length()
				if distance < radii.x or distance > radii.y:
					continue
				var angle: float = rad_to_deg(atan2(y, x))
				if angle < low or angle > high:
					continue
				first = mini(first, x)
				last = maxi(last, x)
				if (distance - radii.x) / (radii.y - radii.x) > 0.5:
					hot = mini(hot, x)
			if first <= last:
				_band_y.append(y)
				_band_from.append(first)
				_band_to.append(last)
				_band_hot.append(mini(hot, last + 1))
	_band_starts.append(_band_y.size())


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2) -> Vector2:
	return (form * (pixel + Vector2(0.5, 0.5) - _pivot)).floor()


static func _length(run: float, index: int) -> int:
	return 1 + floori(run * STRAND_MOST[index])
