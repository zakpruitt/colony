class_name DrawerCanvas
extends Node2D
## What a class's drawer and its looks paint with: whole world pixels in the three colours its
## heroes wear (the class's, or a colourway's) and white, and sparks. A spark is a single pixel
## that flies, falls and bounces on the fight's floor. Nothing is faded but by going: a piece
## ends, blinks out or shrinks, never turns translucent. At most [constant MOST_SPARKS] sparks:
## one more ends the oldest. Sparks fly in game time ([constant GamePace.RATE]).
##
## [DrawerFighters] adds the measures of the fighters shown, and [ClassDrawer] the acts, the
## looks and what they are told.

const MOST_SPARKS: int = 160
## What a spark keeps of its speed across the floor as it bounces.
const SPARK_GRIP: float = 0.7
## A colour that [method px_crescent]'s colour callable returns to leave a pixel out.
const NONE: Color = Color(0, 0, 0, 0)
## Points round the unit circle that a [method ring] is drawn from, and how many of them are its
## lower half, its two ends with it.
const RING_POINTS: int = 96
const LOWER_HALF: int = 49

## The unit circle's points, clockwise from the right, worked out for the first ring drawn.
static var _unit := PackedVector2Array()

## The black a shape is cut out of the light with: a rim round it, or a gap inside it.
var dark: Color = Deepglow.colour(&"fill")
## How many times it has asked to be redrawn: a still drawer does not.
var redraws: int = 0
## With it on, each drawing notes every pixel it puts, by place ([member recorded]): for tests.
var recording: bool = false
var recorded: Dictionary[Vector2i, Color] = {}

var _world: World
var _tone: DeepglowTone
var _rng := RandomNumberGenerator.new()

## The sparks, in packed arrays made once: place, velocity, colour, age, life, gravity, what a
## bounce keeps of the fall, and the floor's pixel row.
var _spark_at := PackedVector2Array()
var _spark_velocity := PackedVector2Array()
var _spark_colour := PackedColorArray()
var _spark_age := PackedFloat32Array()
var _spark_life := PackedFloat32Array()
var _spark_gravity := PackedFloat32Array()
var _spark_bounce := PackedFloat32Array()
var _spark_floor := PackedFloat32Array()
## The pixels of each crescent shape drawn, by its measures, worked out once: offsets from the
## centre, and each pixel's share along the sweep (x) and across the band (y).
var _crescents: Dictionary[Vector4, Array] = {}


## The class whose abilities this draws.
func class_id() -> StringName:
	return &""


## The three colours the class's heroes wear ([HeroLooks]): its colourway's, or its own. Kept,
## and worked out again only when the class puts one on or takes it off ([method _follow_looks]).
func tone() -> DeepglowTone:
	if _tone == null:
		var looks: HeroLooks = _world.looks if _world != null else null
		_tone = looks.tone_of(class_id()) if looks != null else HeroLooks.own_tone(class_id())
	return _tone


## Has the tone worked out again as the class's colourway changes in [member _world]'s looks.
func _follow_looks() -> void:
	if _world != null and _world.looks != null:
		_world.looks.changed.connect(_on_looks_changed)


func _on_looks_changed(changed: StringName) -> void:
	if changed == class_id():
		_tone = null


## The world the drawer stands in.
func world() -> World:
	return _world


## The drawer's own randomness, for shapes worked out once.
func rng() -> RandomNumberGenerator:
	return _rng


## The pixel row of the fight's floor.
func floor_row() -> float:
	return _floor()


## Sends a spark from [param at] at [param velocity] (pixels a second) in [param colour] for
## [param life] game seconds, falling by [param gravity] (negative lifts it) and keeping
## [param bounce] of its fall as it meets the fight's floor. One past [constant MOST_SPARKS] ends
## the oldest.
func spark(
	at: Vector2,
	velocity: Vector2,
	colour: Color,
	life: float,
	gravity: float = 0.0,
	bounce: float = 0.0
) -> void:
	if _spark_at.size() >= MOST_SPARKS:
		_drop_spark(0)
	_spark_at.append(at)
	_spark_velocity.append(velocity)
	_spark_colour.append(colour)
	_spark_age.append(0.0)
	_spark_life.append(life)
	_spark_gravity.append(gravity)
	_spark_bounce.append(bounce)
	_spark_floor.append(_floor() - 1.0)
	_redraw()


## Puts one pixel of [param colour] at [param at], rounded to the whole pixel.
func px(at: Vector2, colour: Color) -> void:
	_put(roundi(at.x), roundi(at.y), colour)


## Fills [param rect] with [param colour].
func px_rect(rect: Rect2i, colour: Color) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	draw_rect(Rect2(rect), colour)
	if recording:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				recorded[Vector2i(x, y)] = colour


## A line of whole pixels from [param from] to [param to].
func px_line(from: Vector2, to: Vector2, colour: Color) -> void:
	var steps: int = maxi(roundi(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
	for i: int in steps + 1:
		px(from.lerp(to, float(i) / steps), colour)


## A ring of whole pixels about [param centre], [param radius] across and down.
func px_ring(centre: Vector2, radius: Vector2, colour: Color) -> void:
	var count: int = ceili((radius.x + radius.y) * 4.0) + 4
	for i: int in count:
		var angle: float = TAU * i / count
		px(centre + Vector2(cos(angle) * radius.x, sin(angle) * radius.y), colour)


## A line of whole pixels from [param from] to [param to] in [param colour], painted as runs
## along its longer way. With [param on] above 0 it is dashed: [param on] pixels lit, then
## [param off] dark, the pattern moved on by [param phase] pixels.
func line(
	from: Vector2, to: Vector2, colour: Color, on: int = 0, off: int = 0, phase: int = 0
) -> void:
	var x0: int = roundi(from.x)
	var y0: int = roundi(from.y)
	var x1: int = roundi(to.x)
	var y1: int = roundi(to.y)
	var wide: int = absi(x1 - x0)
	var tall: int = absi(y1 - y0)
	var steps: int = maxi(wide, tall)
	if steps == 0:
		_put(x0, y0, colour)
		return
	var across: bool = wide >= tall
	var main: Vector2i = Vector2i(x0, x1) if across else Vector2i(y0, y1)
	var minor: Vector2i = Vector2i(y0, y1) if across else Vector2i(x0, x1)
	var step: int = signi(main.y - main.x)
	var lanes: int = absi(minor.y - minor.x)
	var lane_step: int = signi(minor.y - minor.x)
	for j: int in lanes + 1:
		# Steps a to b sit on lane j: those whose share of the minor way rounds to it.
		var a: int = 0 if j == 0 else ceili((j - 0.5) * steps / float(lanes))
		var b: int = steps if j == lanes else ceili((j + 0.5) * steps / float(lanes)) - 1
		var lane: int = minor.x + lane_step * j
		if on <= 0:
			_run(across, lane, main.x + step * a, main.x + step * b, colour)
			continue
		var period: int = on + off
		var k: int = a
		while k <= b:
			var into: int = posmod(k + phase, period)
			if into >= on:
				k += period - into
				continue
			var end: int = mini(b, k + on - into - 1)
			_run(across, lane, main.x + step * k, main.x + step * end, colour)
			k = end + 1


## A ring about [param centre], [param radius] across and down, in [param colour], painted as runs
## along its rows from the unit circle's [constant RING_POINTS] points: fewer for a small one.
##
## With [param dashed] it is dashed: of every [code]x[/code] of the circle's points the first
## [code]y[/code] are left out, the pattern moved on by [code]z[/code] ([method dashes] gives
## them for so many lit and so many dark). [param points] is how many of them it runs over,
## clockwise from the right ([constant LOWER_HALF]: the half before a figure), and nothing is drawn
## on row [param under] or below it.
func ring(
	centre: Vector2,
	radius: Vector2,
	colour: Color,
	dashed: Vector3 = Vector3.ZERO,
	points: int = RING_POINTS,
	under: float = INF
) -> void:
	if radius.x < 0.5:
		return
	if _unit.is_empty():
		_work_out_unit()
	var have: bool = false
	var row: int = 0
	var first: int = 0
	var last: int = 0
	for i: int in range(0, points, _ring_step(radius)):
		var x: int = roundi(centre.x + _unit[i].x * radius.x)
		var y: int = roundi(centre.y + _unit[i].y * radius.y)
		var lit: bool = dashed.x <= 0.0 or fposmod(i + dashed.z, dashed.x) >= dashed.y
		lit = lit and y < under
		if lit and have and y == row and absi(x - last) <= 1:
			last = x
			continue
		if have:
			_run(true, row, first, last, colour)
		have = lit
		row = y
		first = x
		last = x
	if have:
		_run(true, row, first, last, colour)


## The dashes of a [method ring] of [param radius]: of every [param on] + [param off] points it is
## drawn from, [param on] lit, the pattern turned by [param turn] radians.
static func dashes(radius: Vector2, on: int, off: int, turn: float = 0.0) -> Vector3:
	var step: int = _ring_step(radius)
	var shift: int = roundi(turn / TAU * RING_POINTS / step)
	return Vector3(on + off, off, shift + off) * step


## A crescent about [param centre] between radii [param inner] and [param outer], swept from
## [param from_degrees] to [param to_degrees] (0 straight up, growing clockwise; a sweep to a
## smaller angle goes the other way round). [param colour] is called with each pixel's share
## along the sweep (0 at its start, 1 at its end), its share across the band (0 inside, 1
## outside) and its place, and returns its colour, or [constant NONE] to leave it out. The
## shape's pixels are worked out once.
func px_crescent(
	centre: Vector2,
	inner: float,
	outer: float,
	from_degrees: float,
	to_degrees: float,
	colour: Callable
) -> void:
	var shape: Array = _crescent(inner, outer, from_degrees, to_degrees)
	var offsets: PackedVector2Array = shape[0]
	var shares: PackedVector2Array = shape[1]
	var x: int = roundi(centre.x)
	var y: int = roundi(centre.y)
	for i: int in offsets.size():
		var share: Vector2 = shares[i]
		var place := Vector2i(x + int(offsets[i].x), y + int(offsets[i].y))
		var each: Color = colour.call(share.x, share.y, place)
		if each.a > 0.0:
			_put(place.x, place.y, each)


## How many sparks are flying.
func sparks() -> int:
	return _spark_at.size()


# --- Inside -------------------------------------------------------------------


## One run of a line: across (a row, [param lane] its y) or upright (a column), from
## [param first] to [param last] along it.
func _run(across: bool, lane: int, first: int, last: int, colour: Color) -> void:
	var low: int = mini(first, last)
	var long: int = absi(last - first) + 1
	if across:
		px_rect(Rect2i(low, lane, long, 1), colour)
	else:
		px_rect(Rect2i(lane, low, 1, long), colour)


## How many of the unit circle's points a ring of [param radius] moves on by.
static func _ring_step(radius: Vector2) -> int:
	return maxi(1, RING_POINTS / maxi(8, ceili((radius.x + radius.y) * 4.0)))


static func _work_out_unit() -> void:
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))


func _fly_sparks(delta: float) -> void:
	var kept: int = 0
	for i: int in _spark_at.size():
		var age: float = _spark_age[i] + delta
		if age >= _spark_life[i]:
			continue
		var velocity: Vector2 = _spark_velocity[i]
		velocity.y += _spark_gravity[i] * delta
		var at: Vector2 = _spark_at[i] + velocity * delta
		if at.y > _spark_floor[i] and velocity.y > 0.0:
			at.y = _spark_floor[i]
			velocity.y = -velocity.y * _spark_bounce[i]
			velocity.x *= SPARK_GRIP
		_spark_at[kept] = at
		_spark_velocity[kept] = velocity
		_spark_colour[kept] = _spark_colour[i]
		_spark_age[kept] = age
		_spark_life[kept] = _spark_life[i]
		_spark_gravity[kept] = _spark_gravity[i]
		_spark_bounce[kept] = _spark_bounce[i]
		_spark_floor[kept] = _spark_floor[i]
		kept += 1
	_spark_at.resize(kept)
	_spark_velocity.resize(kept)
	_spark_colour.resize(kept)
	_spark_age.resize(kept)
	_spark_life.resize(kept)
	_spark_gravity.resize(kept)
	_spark_bounce.resize(kept)
	_spark_floor.resize(kept)


func _drop_spark(index: int) -> void:
	_spark_at.remove_at(index)
	_spark_velocity.remove_at(index)
	_spark_colour.remove_at(index)
	_spark_age.remove_at(index)
	_spark_life.remove_at(index)
	_spark_gravity.remove_at(index)
	_spark_bounce.remove_at(index)
	_spark_floor.remove_at(index)


## The pixel row of the fight's floor under [param drawer], for a shared helper outside the
## drawers.
static func floor_of(drawer: DrawerCanvas) -> float:
	return drawer._floor()


## The pixel row of the fight's floor.
func _floor() -> float:
	return WorldPlaces.fight_line(_world.simulation.expedition)


## The pixels of a crescent's shape, made the first time it is asked for.
func _crescent(inner: float, outer: float, from_degrees: float, to_degrees: float) -> Array:
	var key := Vector4(inner, outer, from_degrees, to_degrees)
	if _crescents.has(key):
		return _crescents[key]
	var offsets := PackedVector2Array()
	var shares := PackedVector2Array()
	var span: float = absf(to_degrees - from_degrees)
	var turn: float = signf(to_degrees - from_degrees)
	var most: int = ceili(outer) + 1
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			var distance: float = sqrt(float(x * x + y * y))
			if distance < inner or distance > outer or span <= 0.0:
				continue
			var angle: float = rad_to_deg(atan2(float(x), float(-y)))
			var along: float = fposmod((angle - from_degrees) * turn, 360.0)
			if along > span:
				continue
			offsets.append(Vector2(x, y))
			shares.append(Vector2(along / span, (distance - inner) / maxf(outer - inner, 0.001)))
	var shape: Array = [offsets, shares]
	_crescents[key] = shape
	return shape


func _put(x: int, y: int, colour: Color) -> void:
	draw_rect(Rect2(x, y, 1, 1), colour)
	if recording:
		recorded[Vector2i(x, y)] = colour


func _redraw() -> void:
	redraws += 1
	queue_redraw()
