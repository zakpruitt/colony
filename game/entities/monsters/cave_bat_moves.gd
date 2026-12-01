class_name CaveBatMoves
extends MonsterMoves
## The cave bat (docs/style-bible.md, "Monsters in Deepglow"): it floats, bobbing and drifting,
## beating its three drawn wings (up, level, down, level), with a strand hanging from one fang.
## Its attack pulls up and back, then swoops down and forward, leaning in; as it lands three
## screech arcs fly forward and a dim streak is left behind it.

## The fang the strand hangs from, in the sheet, and the most pixels it stretches.
const FANG: Vector2i = Vector2i(19, 13)
const STRAND_MOST: int = 3
const STRAND_RATE: float = 0.5
const STRAND_SEED: float = 0.2
## Where the arcs start from its posed feet, how fast each flies forward and how long it lasts.
const ARC_FROM: Vector2 = Vector2(8.0, -8.0)
const ARC_SPEEDS: Array[float] = [70.0, 84.0, 98.0]
const ARC_LIFE: float = 0.3
const ARC_LIFE_STEP: float = 0.07
## The streak, from behind and above it to its front, from its posed feet, and its seconds.
const STREAK_FROM: Vector2 = Vector2(-10.0, -22.0)
const STREAK_TO: Vector2 = Vector2(6.0, -8.0)
const STREAK_LIFE: float = 0.18

## The game's clock when its last blow landed, and where it was then; none before the first.
var _struck_at: float = -INF
var _struck_from: Vector2 = Vector2.ZERO
var _strand_was: float = 0.0


func hover() -> float:
	return 22.0


func lead() -> float:
	return 0.8


func tail() -> float:
	return 0.7


func pose(body: MonsterBody) -> void:
	var u: float = body.u
	var swoop: float = bump(u, 1.55, 2.0, 2.7)
	var windup: float = bump(u, 1.2, 1.55, 1.7)
	var flap: float = sin(body.t * (13.0 + 8.0 * swoop))
	if swoop > 0.75 or flap > 0.35:
		body.frame = 0
	elif flap < -0.35:
		body.frame = 2
	else:
		body.frame = 1
	body.shift = Vector2(
		-4.0 * sin(body.t * 1.3) - 5.0 * windup + 16.0 * swoop,
		3.0 * sin(body.t * 3.1) - 5.0 * windup + 15.0 * swoop - (1.0 if body.frame == 2 else 0.0)
	)
	body.lean = -8.0 * windup + 22.0 * swoop
	var strand: float = fposmod(body.t * STRAND_RATE + STRAND_SEED, 1.0)
	if strand < _strand_was and not body.attacking:
		var end: Vector2 = body.at_pixel(&"body", FANG) + Vector2(0.0, _length(_strand_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_strand_was = strand


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_struck_from = body.shift.round() + Vector2(0.0, -hover())


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	if not body.attacking:
		_draw_strand(body, canvas)
	var age: float = body.t - _struck_at
	for i: int in ARC_SPEEDS.size():
		var life: float = ARC_LIFE + i * ARC_LIFE_STEP
		if age >= 0.0 and age < life:
			var middle: Vector2 = _struck_from + ARC_FROM + Vector2(ARC_SPEEDS[i] * age, 0.0)
			_draw_arc(canvas, middle.round(), 3.0 + age * 22.0, light.colour)
	if age >= 0.0 and age < STREAK_LIFE:
		var colour: Color = light.hot if age < STREAK_LIFE * 0.4 else light.dim
		line(canvas, _struck_from + STREAK_FROM, _struck_from + STREAK_TO, colour)


## The strand from its fang: it stretches, thins past seven tenths of its run, and lets go.
func _draw_strand(body: MonsterBody, canvas: CanvasItem) -> void:
	var run: float = fposmod(body.t * STRAND_RATE + STRAND_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = body.at_pixel(&"body", FANG)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		var colour: Color = body.light.hot if j == length - 1 else body.light.colour
		dot(canvas, top + Vector2(0.0, j), colour)


## The lower half of a ring of [param radius] about [param middle], one pixel thick: a screech.
func _draw_arc(canvas: CanvasItem, middle: Vector2, radius: float, colour: Color) -> void:
	var most: int = ceili(radius) + 1
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var distance: float = Vector2(x, y).length()
			if distance < radius - 1.0 or distance > radius:
				continue
			var angle: float = rad_to_deg(atan2(x, -y))
			if angle < 0.0:
				angle += 360.0
			if angle >= 135.0 and angle <= 225.0:
				dot(canvas, middle + Vector2(x, y), colour)


static func _length(run: float) -> int:
	return 1 + floori(run * STRAND_MOST)
