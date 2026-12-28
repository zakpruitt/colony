class_name LamplighterFlash
extends RefCounted
## The flash of the Lamplighter's lamp: rays drawn into it before it goes off ([method gather]),
## then white at the lamp for a moment, long thin rays that fly off it, the longest toward the
## enemies, and a ring ([method draw]). The floor is lit for as long, but where the shadows of all
## who stand on it are thrown along it, away from the lamp ([method light_floor]). Neither the rays
## nor the lit floor go past the walls. Short, thin and never the whole window, so that numbers stay
## readable over it.

## Its seconds, and those of the white at the lamp, with how far that reaches.
const LASTS: float = 0.42
const WHITE_FOR: float = 0.16
const WHITE_OUT: float = 9.0
## The rays: how many, how long, how much longer toward the enemies and how far up and down those
## may go; how far off the lamp they begin, and how far they fly.
const RAYS: int = 16
const RAY: Vector2 = Vector2(30, 52)
const LONGER: float = 1.9
const AHEAD: float = 0.4
const RAY_FROM: float = 7.0
const RAY_FLIES: float = 34.0
## The ring: from how far out to how far, and the gaps it breaks into by the end.
const RING: Vector2 = Vector2(8, 58)
const RING_GAPS: float = 9.0
## The rays drawn in before it: how many, from how far out, how long; and the light they make.
const DRAWN_IN: int = 9
const DRAWN_FROM: float = 26.0
const DRAWN_RAY: float = 8.0
const HEART: float = 3.0
## The lit floor: how far to each side, and the seconds it is whole for before it closes; the share
## of it that is hot, and that is in the tone's colour.
const FLOOR: float = 150.0
const FLOOR_WHOLE: float = 0.16
const FLOOR_HOT: float = 0.35
const FLOOR_LIT: float = 0.7
## A shadow on it: how long at least and at most, and how much of its way off the lamp.
const SHADOW: Vector2 = Vector2(8, 20)
const SHADOW_FAR: float = 0.12

## The way each ray goes and how far off the lamp the room ends there; the first and the last
## column of its floor.
var _ways := PackedVector2Array()
var _ends := PackedFloat32Array()
var _walls: Vector2


## Goes off at [param lamp] in the room of [param stage], whose floor is open between
## [param walls]. [param salt] is its steady randomness.
func _init(stage: World, lamp: Vector2, walls: Vector2, salt: int) -> void:
	_walls = walls
	var room: Array = ClericDrawer.room_of(stage)
	for i: int in RAYS:
		var turned: float = TAU * i / RAYS + 0.2 * LamplighterLook.chance(salt, i)
		_ways.append(Vector2.from_angle(turned))
		_ends.append(lamp.distance_to(ClericDrawer.ray_end(room, lamp, _ways[i])))


## Draws the light gathering at [param lamp], [param share] of the way to the flash.
static func gather(canvas: DrawerCanvas, tone: DeepglowTone, lamp: Vector2, share: float) -> void:
	for i: int in DRAWN_IN:
		var turn: float = fposmod(share * 2.0 + float(i * 4 % DRAWN_IN) / DRAWN_IN, 1.0)
		var way: Vector2 = Vector2.from_angle(TAU * i / DRAWN_IN + 0.3)
		var far: float = DRAWN_FROM * (1.0 - turn)
		var end: Vector2 = lamp + way * (far + DRAWN_RAY * (1.0 - turn))
		_ray(canvas, lamp + way * far, end, tone.hot if turn > 0.6 else tone.colour)
	_disc(canvas, lamp, roundf(1.0 + HEART * share * share), Color.WHITE)


## Draws the flash at [param age] off [param lamp], [param facing] the enemies. [param salt] is its
## steady randomness.
func draw(
	canvas: DrawerCanvas, tone: DeepglowTone, lamp: Vector2, facing: float, age: float, salt: int
) -> void:
	var share: float = age / LASTS
	if share >= 1.0:
		return
	var colour: Color = tone.colour
	if share < 0.25:
		colour = Color.WHITE
	elif share < 0.6:
		colour = tone.hot
	var out: float = DrawerMath.ease_out(share)
	for i: int in RAYS:
		var way: Vector2 = _ways[i]
		var long: float = lerpf(RAY.x, RAY.y, LamplighterLook.chance(salt, i))
		if way.x * facing > 0.0 and absf(way.y) < AHEAD:
			long *= LONGER
		var from: float = RAY_FROM + RAY_FLIES * out
		var to: float = minf(from + long * (1.0 - share), _ends[i])
		if from < to:
			_ray(canvas, lamp + way * from, lamp + way * to, colour)
	var size := Vector2.ONE * lerpf(RING.x, RING.y, out)
	var gaps: int = roundi(share * RING_GAPS)
	var dashed: Vector3 = Vector3.ZERO
	if gaps > 0:
		dashed = DrawerCanvas.dashes(size, int(RING_GAPS) + 1 - gaps, gaps, share)
	canvas.ring(lamp, size, colour, dashed, DrawerCanvas.RING_POINTS, canvas.floor_row() - 1.0)
	if age < WHITE_FOR:
		_disc(canvas, lamp, roundf(WHITE_OUT * (1.0 - age / WHITE_FOR)), Color.WHITE)


## Lights the floor to both sides of [param lamp] at [param age], but for a shadow behind each of
## those that stand with their feet at [param feet].
func light_floor(
	canvas: DrawerCanvas, tone: DeepglowTone, lamp: Vector2, age: float, feet: PackedFloat32Array
) -> void:
	var open: float = 1.0 - DrawerMath.ease_out((age - FLOOR_WHOLE) / (LASTS - FLOOR_WHOLE))
	var reach: int = roundi(FLOOR * open)
	if reach < 4:
		return
	var row: int = roundi(canvas.floor_row()) - 2
	var ends: Vector2 = _within(lamp.x, reach)
	canvas.line(Vector2(ends.x, row), Vector2(ends.y, row), tone.dim, 3, 2)
	canvas.line(Vector2(ends.x, row + 1), Vector2(ends.y, row + 1), tone.dim)
	ends = _within(lamp.x, reach * FLOOR_LIT)
	canvas.px_rect(Rect2i(int(ends.x), row, int(ends.y - ends.x) + 1, 2), tone.colour)
	ends = _within(lamp.x, reach * FLOOR_HOT)
	var hot: Color = Color.WHITE if age < WHITE_FOR else tone.hot
	canvas.px_rect(Rect2i(int(ends.x), row, int(ends.y - ends.x) + 1, 2), hot)
	ends = _within(lamp.x, reach)
	for stands: float in feet:
		var off: float = stands - lamp.x
		if stands < ends.x or stands > ends.y:
			continue
		var long: int = roundi(clampf(SHADOW.x + absf(off) * SHADOW_FAR, SHADOW.x, SHADOW.y) * open)
		var at: int = roundi(stands) - (long if off < 0.0 else 0)
		canvas.px_rect(Rect2i(at, row, long, 2), canvas.dark)


## The columns [param reach] pixels to either side of [param x], but none past a wall.
func _within(x: float, reach: float) -> Vector2:
	return Vector2(maxf(x - reach, _walls.x), minf(x + reach, _walls.y)).round()


## A thin ray, as far as it is over the floor.
static func _ray(canvas: DrawerCanvas, from: Vector2, to: Vector2, colour: Color) -> void:
	var lowest: float = canvas.floor_row() - 2.0
	if from.y > lowest:
		return
	var end: Vector2 = to
	if end.y > lowest:
		end = from.lerp(to, (lowest - from.y) / (to.y - from.y))
	canvas.line(from, end, colour)


static func _disc(canvas: DrawerCanvas, at: Vector2, radius: float, colour: Color) -> void:
	var middle := Vector2i(at.round())
	for y: int in range(-int(radius), int(radius) + 1):
		var half: int = roundi(sqrt(maxf(radius * radius - y * y, 0.0)))
		canvas.px_rect(Rect2i(middle.x - half, middle.y + y, half * 2 + 1, 1), colour)
