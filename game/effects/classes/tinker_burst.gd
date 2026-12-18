class_name TinkerBurst
extends TinkerLook.Kept
## What a square burst of the Tinker's holds: its squares and its ones and zeros, in packed arrays
## that only grow while it shows. A square opening ([constant Kind.OPENING]) grows from three
## pixels to its size with its hard corners, white and then the class colour, and after half its
## life only its corners stay; a heart ([constant Kind.HEART]) is white, then hot; a pop
## ([constant Kind.POP]) is a small square of the class colour opening on the floor; a flash
## ([constant Kind.FLASH]) a white square two pixels thick held at its size. A one or a zero
## drifts up, slowing, and blinks out over the last quarter of its life.

enum Kind { OPENING, HEART, POP, FLASH }

## A heart's size, as a share of its square's.
const HEART: float = 0.45
## Each kind's seconds.
const LIVES: Array[float] = [0.4, 0.55, 0.3, 0.1]
## The share of its life an opening square takes to reach its size.
const OPEN: float = 0.4
## The share of its life a square is white, and after which an opening square is corners alone.
const WHITE: float = 0.3
const CORNERS: float = 0.5
## Pixels a corner's arms are long.
const CORNER: int = 3
## A one or a zero: seconds it lives at least and at most, pixels it starts from the middle, its
## drift (pixels a second) up and aside, and what slows it (a share a second).
const BIT_SHORT: float = 0.6
const BIT_LONG: float = 1.2
const BIT_SPREAD: Vector2 = Vector2(13, 18)
const BIT_RISE: Vector2 = Vector2(20, 50)
const BIT_ASIDE: float = 15.0
const BIT_SLOW: float = 0.4

## Each square: its middle, the burst's age as it began, its size (pixels from middle to side)
## and its kind.
var at := PackedVector2Array()
var since := PackedFloat32Array()
var half := PackedFloat32Array()
var kind := PackedByteArray()
## Each one or zero: where it starts, its drift, the burst's age as it began, its life, whether
## it is a one, and whether it is hot.
var bit_at := PackedVector2Array()
var bit_drift := PackedVector2Array()
var bit_since := PackedFloat32Array()
var bit_life := PackedFloat32Array()
var bit_one := PackedByteArray()
var bit_hot := PackedByteArray()
var shocked := PackedVector2Array()
var arcs_at: float = -INF
var slag_at: float = -INF
var slag: Vector2


## A square of [param what] at [param centre], [param size] pixels from its middle to a side,
## from the burst's age [param age].
func square(centre: Vector2, age: float, size: float, what: Kind) -> void:
	at.append(centre)
	since.append(age)
	half.append(size)
	kind.append(what)
	busy = maxf(busy, age + LIVES[what])


## [param count] ones and zeros about [param centre] from the burst's age [param age].
func bits(rng: RandomNumberGenerator, centre: Vector2, age: float, count: int) -> void:
	for i: int in count:
		var spot := Vector2(
			rng.randf_range(-BIT_SPREAD.x, BIT_SPREAD.x), -rng.randf_range(0.0, BIT_SPREAD.y)
		)
		bit_at.append(centre + spot)
		bit_drift.append(
			Vector2(
				rng.randf_range(-BIT_ASIDE, BIT_ASIDE), -rng.randf_range(BIT_RISE.x, BIT_RISE.y)
			)
		)
		bit_since.append(age)
		var life: float = rng.randf_range(BIT_SHORT, BIT_LONG)
		bit_life.append(life)
		bit_one.append(rng.randi() % 2)
		bit_hot.append(1 if rng.randf() < 0.3 else 0)
		busy = maxf(busy, age + life)


## The burst's age when the last of its pieces is done.
func ends() -> float:
	return busy


## Draws every piece showing at the burst's age [param age], in [param tone]'s colours (its
## look's).
func draw(d: TinkerDrawer, age: float, tone: DeepglowTone) -> void:
	for i: int in at.size():
		var t: float = age - since[i]
		var what: int = kind[i]
		var life: float = LIVES[what]
		if t < 0.0 or t >= life:
			continue
		var u: float = t / life
		match what:
			Kind.OPENING:
				var open: float = minf(u / OPEN, 1.0)
				var size: int = roundi(lerpf(3.0, half[i], 1.0 - pow(1.0 - open, 3.0)))
				var colour: Color = Color.WHITE if u < WHITE else tone.colour
				var corner: int = CORNER if u > CORNERS else 0
				TinkerPaint.outline(d, TinkerPaint.square(at[i], size), colour, corner)
			Kind.HEART:
				var size: int = roundi(lerpf(1.0, half[i], minf(u * 2.0, 1.0)))
				var colour: Color = Color.WHITE if u < WHITE else tone.hot
				TinkerPaint.outline(d, TinkerPaint.square(at[i], size), colour)
			Kind.POP:
				var size: int = roundi(lerpf(1.0, half[i], minf(u * 2.5, 1.0)))
				var colour: Color = tone.hot if u < WHITE else tone.colour
				var box: Rect2i = TinkerPaint.square(at[i], size)
				TinkerPaint.outline(d, box, colour)
			Kind.FLASH:
				var box: Rect2i = TinkerPaint.square(at[i], roundi(half[i]))
				TinkerPaint.outline(d, box, Color.WHITE, 0, 2)
	if age - arcs_at < 0.48:
		_draw_coil(d, age - arcs_at, tone)
	if age - slag_at < 0.8:
		_draw_slag(d, age - slag_at, tone)
	for i: int in bit_at.size():
		var t: float = age - bit_since[i]
		if t < 0.0 or t >= bit_life[i]:
			continue
		if t > bit_life[i] * 0.75 and int(t * 18.0) % 2 == 1:
			continue
		var spot: Vector2 = bit_at[i] + bit_drift[i] * t * maxf(1.0 - BIT_SLOW * t, 0.3)
		var ink := tone.colour if bit_hot[i] == 1 else tone.dim
		TinkerPaint.digit(d, spot, bit_one[i] == 1, ink)


func _draw_coil(d: TinkerDrawer, elapsed: float, ink: DeepglowTone) -> void:
	var frame := int(elapsed * 16.0)
	for centre: Vector2 in shocked:
		var left := centre + Vector2(-7, -5)
		for band: int in 3:
			var right := centre + Vector2(7 if band % 2 == 0 else -7, -3 + band * 4)
			var bright := ink.hot if (band + frame) % 3 == 0 else ink.colour
			TinkerPaint.arc(d, left, right, 4, frame + band, 4.0, bright)
			left = right


func _draw_slag(d: TinkerDrawer, elapsed: float, ink: DeepglowTone) -> void:
	for i: int in 4:
		var phase := fmod(elapsed * 1.8 + i * 0.22, 1.0)
		var tip := slag + Vector2(i * 3 - 4, phase * phase * 14.0)
		tip.y = minf(tip.y, d.floor_row() - 2.0)
		TinkerPaint.line(d, tip, tip + Vector2.UP * phase * 7, ink.colour)
		TinkerPaint.outline(d, TinkerPaint.square(tip, 1), ink.hot if phase < 0.6 else ink.dim)
