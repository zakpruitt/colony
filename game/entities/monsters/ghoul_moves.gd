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
## How long before its blow its wind-up begins, on the mock-up's clock.
const LEAD: float = 0.6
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
## At the blow: the motes, from where and how many; the goo spat forward, how many.
const MOTES_AT: Vector2 = Vector2(18.0, -9.0)
const MOTES: int = 7
const GOO: int = 4
## Its glare is kept in the body's nudges under a name no part has, so an ease from a cancelled
## wind-up blends it with the jaw and head.
const GLARE: StringName = &"glare"

## The three trails, worked out as the first ghoul is made.
static var _trails: Array[MonsterBand] = []

## Its sheet's pivot, which a pixel of the body is placed from ([method on_body]).
var _pivot: Vector2 = pivot_of(&"ghoul")
var _strands_were: PackedFloat32Array = [0.0, 0.0]
## The trails' share (below 0 for none), as last posed.
var _smear: float = -1.0


func _init() -> void:
	if _trails.is_empty():
		for i: int in TRAILS_AT.size():
			_trails.append(MonsterBand.new(TRAILS_RADII[i], TRAILS_FROM[i], TRAILS_TO[i]))


func lead() -> float:
	return LEAD


func tail() -> float:
	return 2.65 - LANDS


func pose(body: MonsterBody) -> void:
	_seed_luck(body)
	var u: float = mock(body.u, LEAD, LANDS)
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
				_strand_top(form, open, i)
				+ Vector2(0.0, strand_length(_strands_were[i], STRAND_MOST[i]))
			)
			body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.5)
		_strands_were[i] = run


func landed(body: MonsterBody) -> void:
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
		var corner: Vector2 = on_body(form, MOUTH, _pivot)
		var back: Vector2 = corner - Vector2(MOUTH_WIDE - 1, 0.0)
		rect(canvas, back, Vector2(MOUTH_WIDE, open), light.colour)
		var deep: Vector2 = Vector2(MOUTH_WIDE - 2, maxi(1, open - 1))
		rect(canvas, back + Vector2(1.0, 0.0), deep, light.hot)
		for i: int in STRANDS.size():
			var run: float = fposmod(body.t * STRAND_RATE + STRAND_SEEDS[i], 1.0)
			var length: int = strand_length(run, STRAND_MOST[i])
			var top: Vector2 = _strand_top(form, open, i)
			if length > 1:
				rect(canvas, top, Vector2(1.0, length - 1), light.colour)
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
		for i: int in _trails.size():
			var share: float = clampf(_smear * TRAILS_PACE[i], 0.0, 1.0)
			_trails[i].draw(self, canvas, (body.shift + TRAILS_AT[i]).round(), share, light)


## How many pixels its jaw hangs open as [param body] stands (as posed, or as eased once the rig
## settles): the jaw's nudge, in the whole pixels the rig places it by.
static func gape(body: MonsterBody) -> int:
	var jaw: Vector2 = body.nudges[&"jaw"] if body.nudges.has(&"jaw") else Vector2.ZERO
	return maxi(0, roundi(jaw.y))


## Where strand [param index] hangs from: under a jaw [param open] pixels open, at the mouth's
## columns, in the figure [param form].
func _strand_top(form: Transform2D, open: int, index: int) -> Vector2:
	var corner: Vector2 = on_body(form, MOUTH, _pivot)
	return corner + Vector2(-STRANDS[index], open + 2)
