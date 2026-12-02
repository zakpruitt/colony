class_name BoneLordMoves
extends MonsterMoves
## The Bone Lord (docs/style-bible.md, "Monsters in Deepglow") floats 3 pixels up. Its two hands
## are drawn here, not on its sheet: dark hands with pale knuckles, an orb in each palm, circling
## its heart on a flat ring opposite each other, one lap in 3.7 seconds, each leaving a short
## trail; the one behind the body is hidden wherever the body is drawn. It drools, a bead runs down
## its spine and drips off its hem, wisps hang under its hem, smoke falls from it and motes rise
## off its crown. Its attack: both hands rise beside its head and spin, fingers up, their orbs
## larger and its eyes flaring; then both thrust forward and down, and from the blow five bone
## spikes come up out of the floor in front of it one after another, each standing a while and
## sinking, each throwing shards and motes, with a full wave along the floor.

const HOVER: float = 3.0
## The body pixel its hands circle (its heart), the ring's half width and half height, how far
## below the heart its middle is, and its turn's speed in radians a second.
const HEART: Vector2i = Vector2i(32, 28)
const RING: Vector2 = Vector2(26.0, 6.0)
const RING_LOW: float = 2.0
const RING_SPEED: float = 1.7
## The cast: each hand beside its head this far from the heart (forward for the second), spinning
## in a circle of this radius at this many radians a second.
const CAST_AT: Vector2 = Vector2(20.0, -24.0)
const SPIN: float = 5.0
const SPIN_SPEED: float = 13.0
## The thrust: where each hand ends, from the heart, forward and down.
const THRUST: Array[Vector2] = [Vector2(30.0, 3.0), Vector2(18.0, 9.0)]
## A hand, palm down, seven wide and eight tall about the point it is drawn at: `#` is fill, `m`
## its area's light. Fingers up is the same rows upside down.
const HAND: PackedStringArray = [
	"..#m#..", ".#####.", "m#####m", "#######", "m#####m", "#.#.#.#", "#.#.#.#", "m.m.m.m"
]
## The trail behind each hand on the ring: how many points, how far apart (radians).
const TRAIL: int = 5
const TRAIL_STEP: float = 0.13
## The drips: from the mouth, from each hand in front, and the strand off the hem: where on the
## body, most pixels, run a second and start.
const MOUTH: Vector2i = Vector2i(32, 16)
const MOUTH_MOST: int = 3
const DROOL_RATE: float = 0.7
const MOUTH_SEED: float = 0.4
const HAND_MOST: int = 4
const HAND_SEEDS: PackedFloat32Array = [0.15, 0.65]
const HEM: Vector2i = Vector2i(32, 53)
const HEM_MOST: int = 3
const HEM_RATE: float = 0.4
## The bead down its spine: its column, first and last row, its run a second.
const SPINE_X: int = 32
const SPINE: Vector2i = Vector2i(27, 52)
const SPINE_RATE: float = 0.4
## The eyes that flare in the cast: the top-left body pixel of each bar, and the bars' size.
const EYE_BARS: Array[Vector2] = [Vector2(27.0, 10.0), Vector2(34.0, 10.0)]
const EYE_BAR: Vector2 = Vector2(3.0, 2.0)
## The wisps under its hem: how many, and the body pixel the first hangs from (each further one
## three columns back and a row or so lower).
const WISPS: int = 9
const WISP_FROM: Vector2i = Vector2i(43, 52)
## The smoke falling from its hem: so many a second, each for so long, from how far either side
## of its middle and how high over its floating feet. Motes rising off its crown, a second, from
## how high over its floating feet.
const SMOKE_RATE: float = 4.0
const SMOKE_LIFE: float = 0.9
const SMOKE_SPREAD: float = 7.0
const SMOKE_HIGH: float = -6.0
const CROWN_MOTES: float = 2.0
const CROWN_HIGH: float = -54.0
## Motes off its hands each second while it casts.
const HAND_MOTES: float = 14.0
## The spikes: how many, the first's place ahead of its feet and the step to each next, how long
## after the one before each rises, how long it takes to rise, stands and sinks, and its heights
## (alternately short and tall); what each throws.
const SPIKES: int = 5
const SPIKE_AHEAD: float = 22.0
const SPIKE_STEP: float = 7.0
const SPIKE_GAP: float = 0.07
const SPIKE_RISE: float = 0.07
const SPIKE_STANDS: float = 0.6
const SPIKE_SINKS: float = 0.3
const SPIKE_HEIGHTS: PackedInt32Array = [8, 13]
const SPIKE_SHARDS: int = 3
const SPIKE_MOTES: int = 3
## The full wave at the blow: its middle ahead of its feet, its reach either way and its life.
const WAVE_AHEAD: float = 30.0
const WAVE_REACH: float = 40.0
const WAVE_LIFE: float = 0.5
## Where each hand stands from the heart, and the rise and thrust, are kept in the body's nudges
## under names no part has: the rig places only its parts, and an ease from a cancelled wind-up
## blends every nudge, so the hands go home with the body.
const HAND_KEYS: Array[StringName] = [&"hand_0", &"hand_1"]
const CAST_KEY: StringName = &"cast"
## A hand's top left from where it is drawn, and how finely the ring is walked to find every place
## a hand behind the body can stand at rest; the orb's radius in its palm at rest.
const HAND_CORNER: Vector2i = Vector2i(-3, -4)
const ORB_RADIUS: float = 1.2
const RING_STEPS: int = 2048
## How far its hands have risen when the one behind the body comes in front of it: nearly beside
## its head, clear of the body, so it does not show through as it rises.
const RISEN: float = 0.9

## A hand's runs of one colour, palm down then fingers up (where each begins in them): each one's
## row, first column (from the hand's left) and width, and 1 for its area's light. The body's
## opaque runs, by sheet row (where each row's begin): each one's first and last column. Worked
## out as the first Bone Lord is made.
static var _hand_starts: PackedInt32Array = []
static var _hand_row: PackedInt32Array = []
static var _hand_column: PackedInt32Array = []
static var _hand_wide: PackedInt32Array = []
static var _hand_lit: PackedByteArray = []
static var _body_starts: PackedInt32Array = []
static var _body_from: PackedInt32Array = []
static var _body_to: PackedInt32Array = []
## A hand at rest (palm down, its orb in its palm) as runs of one colour, four numbers each (row,
## column, width, and 0 for fill, 1 for its area's light, 2 for its hot), and as three white
## masks, one a colour, to draw it tinted: first in front of the body, then behind it at every
## place on the sheet its top left falls at rest, every pixel the body is drawn on left out (by
## that place, which of them it is). Worked out as the first Bone Lord is made; a hand behind
## the body anywhere else is clipped run by run as it is drawn.
static var _rest_runs: Array[PackedInt32Array] = []
static var _rest_masks: Array[ImageTexture] = []
static var _rest_at: Dictionary[Vector2i, int] = {}
## Each hand shape drawn white, its dark pixels in the first and its lit ones in the second: a
## hand in front is the two, tinted.
static var _hand_dark: Array[ImageTexture] = []
static var _hand_lit_mask: Array[ImageTexture] = []
## The sheet's pivot: a pixel of the body (which has no pivot or turn of its own) stands where the
## figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE
static var _fill: Color = Color.BLACK

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, where its feet stood then, and how many spikes
## have thrown their shards since; none before the first.
var _struck_at: float = -INF
var _struck_x: float = 0.0
var _thrown: int = SPIKES
## The hands as last posed: where each is drawn, whether it is behind the body, and its turn on
## the ring; the heart; the rise, the thrust and both together.
var _hands: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO]
var _behind: PackedByteArray = [0, 0]
var _turns: PackedFloat32Array = [0.0, 0.0]
var _heart: Vector2 = Vector2.ZERO
var _up: float = 0.0
var _down: float = 0.0
var _cast: float = 0.0
var _posed: bool = false
## While its figure is only moved (no lean, no squash), what takes a drawn place to its sheet
## pixel: added to it.
var _plain: bool = false
var _to_sheet: Vector2 = Vector2.ZERO
var _hands_were: PackedFloat32Array = [0.0, 0.0]
var _hem_was: float = 0.0


func _init() -> void:
	if _hand_starts.is_empty():
		_fill = Deepglow.colour(&"fill")
		_work_out_hands()
		_make_hand_textures()
	if _pivot.x < 0.0:
		var sheet: PixelSheet = PixelSheet.load_sheet(
			CharacterSprite.MONSTERS_DIR + "/bone_lord.png"
		)
		_pivot = Vector2(sheet.pivot)
		_work_out_body(sheet)
		_work_out_rest()


func hover() -> float:
	return HOVER


func lead() -> float:
	return 1.0


func tail() -> float:
	return 0.8


func pose(body: MonsterBody) -> void:
	_posed = true
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = body.u
	var t: float = body.t
	_up = bump(u, 1.0, 1.8, 1.95)
	_down = bump(u, 1.92, 2.05, 2.8)
	_cast = _up + _down
	body.shift = Vector2(0.0, roundf(sin(t * 1.5) * 1.6))
	body.lean = 2.0 * _down
	var form: Transform2D = body.figure()
	for i: int in 2:
		var turn: float = t * RING_SPEED + i * PI
		_turns[i] = turn
		var side: float = 1.0 if i == 1 else -1.0
		var at := Vector2(-cos(turn) * RING.x, sin(turn) * RING.y + RING_LOW)
		var spin: float = t * SPIN_SPEED + i * PI
		var raised := Vector2(-side * CAST_AT.x - cos(spin) * SPIN, CAST_AT.y + sin(spin) * SPIN)
		at = at.lerp(raised, _up).lerp(THRUST[i], _down)
		body.part(HAND_KEYS[i], 0.0, at)
	body.part(CAST_KEY, 0.0, Vector2(_up, _down))
	_place_hands(body)
	if _cast >= 0.3 and _rng.randf() < body.delta * HAND_MOTES:
		var from: Vector2 = _hands[_rng.randi_range(0, 1)]
		var velocity := Vector2(_rng.randf_range(-10.0, 10.0), -20.0 - _rng.randf() * 20.0)
		from.x += _rng.randf_range(-3.0, 3.0)
		body.shed(MonsterMoves.Bit.MOTE, from.round(), velocity, 0.5)
	if _rng.randf() < body.delta * CROWN_MOTES:
		var crown := Vector2(_rng.randf_range(-2.0, 2.0), CROWN_HIGH - HOVER)
		body.shed(MonsterMoves.Bit.MOTE, (body.shift + crown).round(), Vector2(0.0, -8.0), 0.6)
	for i: int in 2:
		var run: float = fposmod(t * DROOL_RATE + HAND_SEEDS[i], 1.0)
		if run < _hands_were[i] and _drips(i):
			var end: Vector2 = _hands[i] + Vector2(0.0, 4.0 + _length(_hands_were[i], HAND_MOST))
			body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.5)
		_hands_were[i] = run
	var hem: float = fposmod(t * HEM_RATE, 1.0)
	if hem < _hem_was:
		var end: Vector2 = _on_body(form, Vector2(HEM)) + Vector2(0.0, _length(_hem_was, HEM_MOST))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_hem_was = hem
	_throw(body)


func landed(body: MonsterBody) -> void:
	_struck_at = body.t - maxf(body.u - 2.0, 0.0)
	_struck_x = roundf(body.shift.x)
	_thrown = 0
	_throw(body)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	# Its hands are placed as it is posed: before that there are none to draw.
	if not _posed:
		return
	_place_hands(body)
	var light: DeepglowTone = body.light
	var t: float = body.t
	var form: Transform2D = body.figure()
	var to_sheet: Transform2D = form.affine_inverse()
	_plain = body.lean == 0.0 and body.squash == Vector2.ONE
	_to_sheet = _pivot - form.origin
	for i: int in 2:
		_draw_hand(canvas, i, t, light, to_sheet)
	if _cast < 0.3:
		_draw_strand(
			canvas, _on_body(form, Vector2(MOUTH)), t, DROOL_RATE, MOUTH_SEED, MOUTH_MOST, light
		)
	if _cast > 0.5:
		for corner: Vector2 in EYE_BARS:
			_rect(canvas, _on_body(form, corner), EYE_BAR, light.hot)
	for i: int in WISPS:
		if sin(t * 2.3 + i * 2.1) <= -0.3:
			continue
		var hem := Vector2(WISP_FROM.x - 3 * i, WISP_FROM.y + posmod(i * 5, 4))
		var at: Vector2 = _on_body(form, hem)
		at += Vector2(-roundf(sin(t * 2.0 + i) * 1.5), roundf(2.0 + 2.0 * sin(t * 3.0 + i * 1.3)))
		dot(canvas, at, light.dim)
	var count: int = SPINE.y - SPINE.x + 1
	var bead: int = mini(count - 1, floori(fposmod(t * SPINE_RATE, 1.0) * count))
	if bead > 0:
		dot(canvas, _on_body(form, Vector2(SPINE_X, SPINE.x + bead - 1)), light.colour)
	dot(canvas, _on_body(form, Vector2(SPINE_X, SPINE.x + bead)), light.hot)
	_draw_ooze(canvas, _on_body(form, Vector2(HEM)), t, light)
	_draw_smoke(body, canvas)
	var age: float = t - _struck_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)
	if age >= 0.0 and age < spikes_last():
		for i: int in SPIKES:
			_draw_spike(canvas, i, spike_height(i, age), light)


## Where hand [param index] is drawn, as last posed, from its feet as the sheet faces.
func hand(index: int) -> Vector2:
	return _hands[index]


## True while hand [param index] passes behind its body, as last posed.
func behind(index: int) -> bool:
	return _behind[index] == 1


## Its heart, as last posed: the middle of the ring its hands circle.
func heart() -> Vector2:
	return _heart


## How many pixels tall spike [param index] stands [param age] seconds after the blow.
static func spike_height(index: int, age: float) -> int:
	var start: float = index * SPIKE_GAP
	var rise: float = clampf((age - start) / SPIKE_RISE, 0.0, 1.0)
	var sink: float = clampf((age - start - SPIKE_STANDS) / SPIKE_SINKS, 0.0, 1.0)
	return roundi(SPIKE_HEIGHTS[index % 2] * rise * (1.0 - sink))


## How long after the blow the last spike has sunk.
static func spikes_last() -> float:
	return (SPIKES - 1) * SPIKE_GAP + SPIKE_STANDS + SPIKE_SINKS


## Where spike [param index] stands, from its feet as they were at its last blow.
func spike_x(index: int) -> float:
	return _struck_x + SPIKE_AHEAD + SPIKE_STEP * index


## The shards and motes of each spike that has risen since the blow and not yet thrown them.
func _throw(body: MonsterBody) -> void:
	while _thrown < SPIKES and body.t - _struck_at >= _thrown * SPIKE_GAP:
		var x: float = spike_x(_thrown)
		for i: int in SPIKE_SHARDS:
			var at := Vector2(x + _rng.randf_range(-5.0, 5.0), -1.0 - _rng.randf() * 6.0)
			var velocity := Vector2(_rng.randf_range(-35.0, 35.0), -30.0 - _rng.randf() * 60.0)
			body.shed(MonsterMoves.Bit.SHARD, at.round(), velocity, 0.5 + _rng.randf() * 0.4)
		for i: int in SPIKE_MOTES:
			var at := Vector2(x + _rng.randf_range(-2.0, 2.0), -5.0 + _rng.randf_range(-2.0, 2.0))
			var velocity := Vector2(_rng.randf_range(-12.0, 12.0), -40.0 * (0.4 + _rng.randf()))
			body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.4 + _rng.randf() * 0.5)
		_thrown += 1


## The heart, the hands, whether each is behind the body, and the rise and thrust, from
## [param body]'s nudges as they stand: as posed, or as eased once the rig settles.
func _place_hands(body: MonsterBody) -> void:
	var cast: Vector2 = body.nudges[CAST_KEY] if body.nudges.has(CAST_KEY) else Vector2.ZERO
	_up = cast.x
	_down = cast.y
	_cast = _up + _down
	_heart = _on_body(body.figure(), Vector2(HEART))
	for i: int in 2:
		var key: StringName = HAND_KEYS[i]
		var at: Vector2 = body.nudges[key] if body.nudges.has(key) else Vector2.ZERO
		_hands[i] = (_heart + at).round()
		_behind[i] = 1 if _down < 0.05 and _up < RISEN and sin(_turns[i]) < 0.0 else 0


## True while hand [param index] drips: in front, and not casting.
func _drips(index: int) -> bool:
	return _cast < 0.3 and _behind[index] == 0


## Hand [param index]: its trail on the ring (or, raised, about its spin), the hand itself palm
## down or fingers up, and the orb in its palm; behind the body, nothing where the body is drawn.
func _draw_hand(
	canvas: CanvasItem, index: int, t: float, light: DeepglowTone, to_sheet: Transform2D
) -> void:
	var hidden: bool = _behind[index] == 1
	var at: Vector2 = _hands[index]
	if _cast < 0.3:
		var turn: float = _turns[index]
		var now := Vector2(-cos(turn) * RING.x, sin(turn) * RING.y)
		for j: int in range(1, TRAIL + 1):
			var back: float = turn - j * TRAIL_STEP
			var point := Vector2(-cos(back) * RING.x, sin(back) * RING.y) - now
			var colour: Color = light.colour if j < 3 else light.dim
			_put(canvas, (at + point).round(), 1, colour, hidden, to_sheet)
	elif _up > 0.3 and _down < 0.3:
		var side: float = 1.0 if index == 1 else -1.0
		var middle: Vector2 = _heart + Vector2(-side * CAST_AT.x, CAST_AT.y)
		for j: int in range(1, 5):
			var spin: float = t * SPIN_SPEED + index * PI - j * 0.5
			var point := Vector2(-cos(spin) * SPIN, sin(spin) * SPIN)
			dot(canvas, (middle + point).round(), light.colour)
	var up: bool = _up > 0.4 and _down < 0.5
	var shape: int = 1 if up else 0
	var corner: Vector2 = at + Vector2(HAND_CORNER)
	var at_rest: bool = shape == 0 and _cast == 0.0
	var stamp: int = -1
	if at_rest and not hidden:
		stamp = 0
	elif at_rest and _plain:
		stamp = _rest_at.get(Vector2i(corner + _to_sheet), -1)
	if stamp >= 0:
		_stamp(canvas, stamp, corner, light)
	elif not hidden:
		if canvas != null:
			canvas.draw_texture(_hand_dark[shape], corner.floor(), _fill)
			canvas.draw_texture(_hand_lit_mask[shape], corner.floor(), light.colour)
		if recording:
			for run: int in range(_hand_starts[shape], _hand_starts[shape + 1]):
				var start := Vector2(_hand_column[run], _hand_row[run])
				var colour: Color = light.colour if _hand_lit[run] == 1 else _fill
				_rect(null, corner + start, Vector2(_hand_wide[run], 1.0), colour)
	else:
		for run: int in range(_hand_starts[shape], _hand_starts[shape + 1]):
			var start := Vector2(_hand_column[run], _hand_row[run])
			var colour: Color = light.colour if _hand_lit[run] == 1 else _fill
			_put(canvas, corner + start, _hand_wide[run], colour, hidden, to_sheet)
	if stamp < 0:
		var orb: Vector2 = at if up else at + Vector2(0.0, -1.0)
		var radius: float = ORB_RADIUS + 0.5 * minf(1.0, _cast)
		var reach: int = ceili(radius)
		for y: int in range(-reach, reach + 1):
			var room: float = radius * radius + 0.3 - y * y
			if room < 0.0:
				continue
			var half: int = floori(sqrt(room))
			_put(canvas, orb + Vector2(-half, y), half * 2 + 1, light.colour, hidden, to_sheet)
		_put(canvas, orb, 1, light.hot, hidden, to_sheet)
	if _drips(index):
		var top: Vector2 = at + Vector2(0.0, 4.0)
		_draw_strand(canvas, top, t, DROOL_RATE, HAND_SEEDS[index], HAND_MOST, light)


## Resting hand [param index] (0 in front of the body) with its top left at [param corner]: three
## masks tinted, and its runs while recording.
func _stamp(canvas: CanvasItem, index: int, corner: Vector2, light: DeepglowTone) -> void:
	var at: Vector2 = corner.floor()
	if canvas != null:
		canvas.draw_texture(_rest_masks[index * 3], at, _fill)
		canvas.draw_texture(_rest_masks[index * 3 + 1], at, light.colour)
		canvas.draw_texture(_rest_masks[index * 3 + 2], at, light.hot)
	if recording:
		var runs: PackedInt32Array = _rest_runs[index]
		for k: int in range(0, runs.size(), 4):
			var tone: int = runs[k + 3]
			var colour: Color = _fill if tone == 0 else (light.colour if tone == 1 else light.hot)
			_rect(null, at + Vector2(runs[k + 1], runs[k]), Vector2(runs[k + 2], 1.0), colour)


## A run of [param wide] pixels from [param at] in [param colour]; [param hidden], it leaves out
## every pixel the body is drawn on ([param to_sheet] takes a place to the sheet's pixels).
func _put(
	canvas: CanvasItem, at: Vector2, wide: int, colour: Color, hidden: bool, to_sheet: Transform2D
) -> void:
	if not hidden:
		_rect(canvas, at, Vector2(wide, 1.0), colour)
		return
	var sheet: Vector2 = (to_sheet * (at.floor() + Vector2(0.5, 0.5)) + _pivot).floor()
	var row: int = int(sheet.y)
	if row < 0 or row >= _body_starts.size() - 1:
		_rect(canvas, at, Vector2(wide, 1.0), colour)
		return
	var first: int = int(sheet.x)
	var last: int = first + wide - 1
	var from: int = first
	for run: int in range(_body_starts[row], _body_starts[row + 1]):
		if _body_to[run] < from:
			continue
		if _body_from[run] > last:
			break
		_rect(canvas, at + Vector2(from - first, 0.0), Vector2(_body_from[run] - from, 1.0), colour)
		from = _body_to[run] + 1
	_rect(canvas, at + Vector2(from - first, 0.0), Vector2(last - from + 1, 1.0), colour)


## Spike [param index] standing [param tall] pixels: three wide at its foot with a pale edge on
## its front, then a pale shaft, a hot tip and a pale pixel over that.
func _draw_spike(canvas: CanvasItem, index: int, tall: int, light: DeepglowTone) -> void:
	if tall <= 0:
		return
	var x: float = spike_x(index)
	var wide: int = ceili(tall * 0.4)
	_rect(canvas, Vector2(x - 1.0, 1.0 - wide), Vector2(2.0, wide), _fill)
	_rect(canvas, Vector2(x + 1.0, 1.0 - wide), Vector2(1.0, wide), light.colour)
	_rect(canvas, Vector2(x, 1.0 - tall), Vector2(1.0, tall - wide), light.colour)
	if tall > 1:
		dot(canvas, Vector2(x, -tall), light.hot)
		dot(canvas, Vector2(x, -tall - 1.0), light.colour)


## A strand from [param top], [param most] pixels at most, its last hot: it stretches and lets
## go over its run.
func _draw_strand(
	canvas: CanvasItem,
	top: Vector2,
	t: float,
	rate: float,
	start: float,
	most: int,
	light: DeepglowTone
) -> void:
	var length: int = _length(fposmod(t * rate + start, 1.0), most)
	if length > 1:
		_rect(canvas, top, Vector2(1.0, length - 1), light.colour)
	dot(canvas, top + Vector2(0.0, length - 1), light.hot)


## The strand off its hem from [param top]: it stretches, thins past seven tenths of its run, and
## lets go.
func _draw_ooze(canvas: CanvasItem, top: Vector2, t: float, light: DeepglowTone) -> void:
	var run: float = fposmod(t * HEM_RATE, 1.0)
	var length: int = _length(run, HEM_MOST)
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


## The full wave running both ways along the floor ahead of it, [param share] of its run.
func _draw_wave(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var reach: float = WAVE_REACH * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = reach - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(reach)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(reach - 4.0) + 1 if reach >= 4.0 else 0
	var middle: float = _struck_x + WAVE_AHEAD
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


## A hand's runs, palm down and then fingers up.
static func _work_out_hands() -> void:
	for shape: int in 2:
		_hand_starts.append(_hand_row.size())
		for j: int in HAND.size():
			var row: String = HAND[j] if shape == 0 else HAND[HAND.size() - 1 - j]
			var x: int = 0
			while x < row.length():
				var mark: String = row[x]
				var wide: int = 1
				while x + wide < row.length() and row[x + wide] == mark:
					wide += 1
				if mark != ".":
					_hand_row.append(j)
					_hand_column.append(x)
					_hand_wide.append(wide)
					_hand_lit.append(1 if mark == "m" else 0)
				x += wide
	_hand_starts.append(_hand_row.size())


## The hand shapes as white masks, one for their dark pixels and one for their lit.
static func _make_hand_textures() -> void:
	var wide: int = HAND[0].length()
	for shape: int in 2:
		var dark: Image = Image.create_empty(wide, HAND.size(), false, Image.FORMAT_RGBA8)
		var lit: Image = Image.create_empty(wide, HAND.size(), false, Image.FORMAT_RGBA8)
		for run: int in range(_hand_starts[shape], _hand_starts[shape + 1]):
			var into: Image = lit if _hand_lit[run] == 1 else dark
			into.fill_rect(
				Rect2i(_hand_column[run], _hand_row[run], _hand_wide[run], 1), Color.WHITE
			)
		_hand_dark.append(ImageTexture.create_from_image(dark))
		_hand_lit_mask.append(ImageTexture.create_from_image(lit))


## The hand at rest in front of the body, and behind it at every place on the sheet a hand's top
## left falls as it goes round the back of the ring.
static func _work_out_rest() -> void:
	var front: Image = _rest_image()
	_add_rest(front)
	for step: int in RING_STEPS:
		var turn: float = TAU * step / RING_STEPS
		if sin(turn) >= 0.0:
			continue
		var point := Vector2(-cos(turn) * RING.x, sin(turn) * RING.y + RING_LOW).round()
		var key: Vector2i = HEART + Vector2i(point) + HAND_CORNER
		if _rest_at.has(key):
			continue
		var clipped: Image = front.duplicate()
		for y: int in clipped.get_height():
			for x: int in clipped.get_width():
				if _body_has(key + Vector2i(x, y)):
					clipped.set_pixel(x, y, Color.BLACK)
		_rest_at[key] = _rest_runs.size()
		_add_rest(clipped)


## A palm-down hand with its orb at rest, each pixel's red its colour: 1 fill, 2 its area's
## light, 3 its hot, 0 nothing.
static func _rest_image() -> Image:
	var image: Image = Image.create_empty(HAND[0].length(), HAND.size(), false, Image.FORMAT_R8)
	for run: int in range(_hand_starts[0], _hand_starts[1]):
		var row := Rect2i(_hand_column[run], _hand_row[run], _hand_wide[run], 1)
		image.fill_rect(row, Color8(1 + _hand_lit[run], 0, 0))
	var middle := Vector2i(-HAND_CORNER.x, -HAND_CORNER.y - 1)
	var reach: int = ceili(ORB_RADIUS)
	for y: int in range(-reach, reach + 1):
		var room: float = ORB_RADIUS * ORB_RADIUS + 0.3 - y * y
		if room < 0.0:
			continue
		var half: int = floori(sqrt(room))
		image.fill_rect(Rect2i(middle.x - half, middle.y + y, half * 2 + 1, 1), Color8(2, 0, 0))
	image.set_pixelv(middle, Color8(3, 0, 0))
	return image


## Adds [param image] (a hand at rest, as [method _rest_image] gives it) as runs and three masks.
static func _add_rest(image: Image) -> void:
	var runs: PackedInt32Array = []
	for y: int in image.get_height():
		var x: int = 0
		while x < image.get_width():
			var tone: int = image.get_pixel(x, y).r8
			var from: int = x
			while x < image.get_width() and image.get_pixel(x, y).r8 == tone:
				x += 1
			if tone > 0:
				runs.append_array(PackedInt32Array([y, from, x - from, tone - 1]))
	_rest_runs.append(runs)
	for tone: int in range(1, 4):
		var mask: Image = Image.create_empty(
			image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8
		)
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).r8 == tone:
					mask.set_pixel(x, y, Color.WHITE)
		_rest_masks.append(ImageTexture.create_from_image(mask))


## True where sheet pixel [param pixel] is one the body is drawn on.
static func _body_has(pixel: Vector2i) -> bool:
	if pixel.y < 0 or pixel.y >= _body_starts.size() - 1:
		return false
	for run: int in range(_body_starts[pixel.y], _body_starts[pixel.y + 1]):
		if pixel.x >= _body_from[run] and pixel.x <= _body_to[run]:
			return true
	return false


## The body's opaque runs, row by row, read from [param sheet] once.
static func _work_out_body(sheet: PixelSheet) -> void:
	var part: AtlasTexture = sheet.part(&"body")
	var image: Image = SpriteBounds.image_of(part.atlas)
	if image == null:
		return
	var corner := Vector2i(part.region.position)
	var size := Vector2i(part.region.size)
	for y: int in size.y:
		_body_starts.append(_body_from.size())
		var x: int = 0
		while x < size.x:
			if image.get_pixel(corner.x + x, corner.y + y).a < 0.5:
				x += 1
				continue
			var from: int = x
			while x < size.x and image.get_pixel(corner.x + x, corner.y + y).a >= 0.5:
				x += 1
			_body_from.append(from)
			_body_to.append(x - 1)
	_body_starts.append(_body_from.size())


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2) -> Vector2:
	return (form * (pixel + Vector2(0.5, 0.5) - _pivot)).floor()


## A number from 0 to 1 that [param seed_at] always gives, and its neighbours do not.
static func _luck(seed_at: float) -> float:
	return fposmod(sin(seed_at * 12.9898) * 43758.5453, 1.0)


static func _length(run: float, most: int) -> int:
	return 1 + floori(run * most)
