class_name ClockmakerWorks
extends RefCounted
## The small works of a clock, painted on a canvas in whole pixels: a key, a cog wheel, a cuckoo
## with its doors, springs and drops of oil. Each is painted where and how it is told; when, and
## where it goes, its look says. What is worn on a fighter's back has black round its lines, so that
## it stands off whatever is drawn there too.

## A key: how long its shaft is, how far past it the middle of its bow is, how wide each of the two
## rings of the bow is, how tall, and how far each stands from the middle; and the same of a small
## one.
const SHAFT: int = 5
const BOW: float = 7.0
const RING: Vector2 = Vector2(2.6, 3.4)
const APART: float = 4.2
const SMALL_SHAFT: int = 3
const SMALL_BOW: float = 4.0
const SMALL_RING: Vector2 = Vector2(1.6, 2.0)
const SMALL_APART: float = 2.5
## The rows of a cog wheel in its two stands, as the first pixel from its middle and the length of
## each run: eight teeth, and a hole.
const WHEEL: Array[Vector3i] = [
	Vector3i(0, -4, 1),
	Vector3i(-3, -3, 1),
	Vector3i(-1, -3, 3),
	Vector3i(3, -3, 1),
	Vector3i(-2, -2, 5),
	Vector3i(-3, -1, 2),
	Vector3i(2, -1, 2),
	Vector3i(-4, 0, 3),
	Vector3i(2, 0, 3),
	Vector3i(-3, 1, 2),
	Vector3i(2, 1, 2),
	Vector3i(-2, 2, 5),
	Vector3i(-3, 3, 1),
	Vector3i(-1, 3, 3),
	Vector3i(3, 3, 1),
	Vector3i(0, 4, 1),
]
const WHEEL_ASLANT: Array[Vector3i] = [
	Vector3i(-1, -4, 1),
	Vector3i(1, -4, 1),
	Vector3i(-1, -3, 3),
	Vector3i(-2, -2, 5),
	Vector3i(-4, -1, 3),
	Vector3i(2, -1, 3),
	Vector3i(-3, 0, 2),
	Vector3i(2, 0, 2),
	Vector3i(-4, 1, 3),
	Vector3i(2, 1, 3),
	Vector3i(-2, 2, 5),
	Vector3i(-1, 3, 3),
	Vector3i(-1, 4, 1),
	Vector3i(1, 4, 1),
]
## The rows of a bird that looks right, as [constant WHEEL] has them.
const BIRD: Array[Vector3i] = [
	Vector3i(-1, -2, 3),
	Vector3i(-2, -1, 5),
	Vector3i(-3, 0, 5),
	Vector3i(-2, 1, 3),
]
## The box of the cuckoo's doorway, from its middle, and how wide each of its doors is.
const DOORWAY: Rect2i = Rect2i(-3, -4, 7, 8)
const DOOR_WIDE: float = 4.0
## Half as wide as a brush is, and how far its handle goes to the side and up.
const BRUSH: int = 3
const HANDLE: Vector2 = Vector2(5, 6)
## How long the two hands of a small clock are that somebody drags.
const LONG_HAND: float = 9.0
const SHORT_HAND: float = 6.0
## Half the length of each row of the watch.
const WATCH_ROWS: Array[int] = [1, 2, 3, 3, 3, 2, 1]
## Where an alarm clock's bells and feet are on its rim, either side of the top, as shares of the
## round.
const BELL_AT: float = 0.1
const FOOT_AT: float = 0.41
## How far each pixel of a spring is to the side, over and over.
const COILS: Array[float] = [0.0, 1.0, 0.0, -1.0]


## A key whose shaft leaves [param at] the way [param way] (1 right, -1 left), turned
## [param phase] radians about it.
static func key(
	on: DrawerCanvas, at: Vector2, way: float, phase: float, worn: DeepglowTone, small: bool = false
) -> void:
	var from := Vector2i(at.round())
	var long: int = SMALL_SHAFT if small else SHAFT
	var left: int = from.x if way > 0.0 else from.x - long + 1
	var turned: float = cos(phase)
	var bow := Vector2(from.x + way * (SMALL_BOW if small else BOW), from.y)
	var ring: Vector2 = SMALL_RING if small else RING
	var apart: float = (SMALL_APART if small else APART) * turned
	on.px_rect(Rect2i(left, from.y - 1, long, 3), on.dark)
	var behind := Vector2(ring.x, ring.y * absf(turned) + absf(apart))
	for grown: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, 1.0)]:
		var half := Vector2i((behind + grown).round())
		on.px_rect(Rect2i(Vector2i(bow.round()) - half, half * 2 + Vector2i.ONE), on.dark)
	on.px_rect(Rect2i(left, from.y, long, 1), worn.hot)
	on.px_rect(Rect2i(left, from.y + 1, long, 1), worn.dim)
	for side: float in [-1.0, 1.0]:
		var near: bool = side * turned > 0.0
		on.ring(
			bow + Vector2(0.0, side * apart),
			Vector2(ring.x, maxf(ring.y * absf(turned), 0.6)),
			worn.colour if near else Color.WHITE
		)
	on.px(bow, Color.WHITE)


## A key lying on row [param at].y of the floor, its shaft's end at [param at], pointing
## [param way].
static func fallen_key(
	on: DrawerCanvas, at: Vector2, way: float, worn: DeepglowTone, small: bool = false
) -> void:
	var from := Vector2i(at.round())
	var long: int = SMALL_SHAFT if small else SHAFT
	var ring: Vector2 = SMALL_RING if small else RING
	var left: int = from.x if way > 0.0 else from.x - long + 1
	on.px_rect(Rect2i(left, from.y, long, 1), worn.hot)
	var bow := Vector2(from.x + way * (long + ring.x), from.y - 1.0)
	on.ring(bow, Vector2(ring.x, 1.0), worn.colour)
	on.ring(bow + Vector2(way * (ring.x * 2.0 + 1.0), 0.0), Vector2(ring.x, 1.0), Color.WHITE)


## A cog wheel about [param at], turned [param turn] radians: a tooth and a half come by in each of
## its stands.
static func cog(on: DrawerCanvas, at: Vector2, turn: float, worn: DeepglowTone) -> void:
	var middle := Vector2i(at.round())
	var aslant: bool = fposmod(turn, PI / 4.0) >= PI / 8.0
	for run: Vector3i in WHEEL_ASLANT if aslant else WHEEL:
		on.px_rect(Rect2i(middle.x + run.x, middle.y + run.y, run.z, 1), worn.colour)
	on.px(middle + Vector2i(-1, -2), Color.WHITE)
	on.px(middle + Vector2i(1, 2), worn.hot)


## A small bird about [param at] that looks [param way].
static func bird(on: DrawerCanvas, at: Vector2, way: float, worn: DeepglowTone) -> void:
	var middle := Vector2i(at.round())
	for run: Vector3i in BIRD:
		var left: int = run.x if way > 0.0 else -run.x - run.z + 1
		on.px_rect(Rect2i(middle.x + left, middle.y + run.y, run.z, 1), worn.hot)
	on.px(middle + Vector2i(0, -3), worn.colour)
	on.px(middle + Vector2i(int(way), -1), worn.dim)
	on.px_rect(Rect2i(middle.x + (3 if way > 0.0 else -4), middle.y - 1, 2, 1), Color.WHITE)
	on.px(middle + Vector2i(3 if way > 0.0 else -3, 0), worn.colour)


## The cuckoo's doorway about [param at], its doors [param open] of the way (0 to 1): two panels
## that swing out from its sides, and the dark behind them.
static func doors(on: DrawerCanvas, at: Vector2, open: float, worn: DeepglowTone) -> void:
	var middle := Vector2i(at.round())
	var frame := Rect2i(DOORWAY.position + middle, DOORWAY.size)
	on.px_rect(frame, on.dark)
	on.px_rect(Rect2i(frame.position.x, frame.position.y - 1, frame.size.x, 1), worn.colour)
	on.px_rect(Rect2i(frame.position.x, frame.end.y, frame.size.x, 1), worn.colour)
	on.px(Vector2i(middle.x, frame.position.y - 2), worn.hot)
	var swung: int = roundi(DOOR_WIDE * (2.0 * open - 1.0))
	for side: int in [-1, 1]:
		var hinge: int = frame.position.x - 1 if side < 0 else frame.end.x
		on.px_rect(Rect2i(hinge, frame.position.y, 1, frame.size.y), worn.colour)
		if swung == 0:
			continue
		var edge: int = hinge + side * swung
		on.px_rect(Rect2i(edge, frame.position.y, 1, frame.size.y), worn.hot)
		for row: int in [frame.position.y, frame.end.y - 1]:
			on.px_rect(Rect2i(mini(hinge, edge), row, absi(swung) + 1, 1), worn.colour)


## A spring from [param from] to [param to]: a line that goes from side to side of the way, a turn
## every four pixels.
static func spring(on: DrawerCanvas, from: Vector2, to: Vector2, colour: Color) -> void:
	var way: Vector2 = to - from
	var long: int = roundi(way.length())
	if long < 1:
		return
	var along: Vector2 = way / long
	var across: Vector2 = along.orthogonal()
	for i: int in range(0, long + 1, 2):
		var backed := Vector2i((from + along * i).round())
		on.px_rect(Rect2i(backed - Vector2i.ONE, Vector2i(3, 3)), on.dark)
	for i: int in long + 1:
		on.px(from + along * i + across * COILS[i % COILS.size()], colour)


## A brush whose bristles are at [param at], its handle leaning up to the side it comes from as it
## goes the way [param way] (1 right, -1 left).
static func brush(on: DrawerCanvas, at: Vector2, way: float, worn: DeepglowTone) -> void:
	var tip := Vector2i(at.round())
	on.px_rect(Rect2i(tip.x - BRUSH, tip.y - 1, BRUSH * 2 + 1, 1), worn.hot)
	for x: int in range(-BRUSH, BRUSH + 1, 2):
		on.px_rect(Rect2i(tip.x + x - roundi(way), tip.y, 1, 2), worn.colour)
	var top := Vector2(tip.x, tip.y - 2)
	on.px_line(top, top + Vector2(-way * HANDLE.x, -HANDLE.y), worn.colour)


## The two hands of a small clock that lie behind whoever drags them, from their pin at
## [param pin] the way [param way] (1 right, -1 left); [param lifted] of a turn over the floor.
static func dragged_hands(
	on: DrawerCanvas, pin: Vector2, way: float, lifted: float, worn: DeepglowTone
) -> void:
	var long: Vector2 = Vector2(way, 0.0).rotated(-way * lifted * TAU)
	var short: Vector2 = Vector2(way, 0.0).rotated(-way * (lifted + 0.13) * TAU)
	on.px_line(pin, pin + long * LONG_HAND, worn.colour)
	on.px_line(pin, pin + short * SHORT_HAND, worn.hot)
	on.px_rect(Rect2i(Vector2i(pin.round()) - Vector2i.ONE, Vector2i(2, 2)), Color.WHITE)


## The watch about [param at], out on its chain from [param hand].
static func watch(on: DrawerCanvas, hand: Vector2, at: Vector2, worn: DeepglowTone) -> void:
	on.line(hand, at, worn.dim)
	on.line(hand, at, worn.hot, 1, 1)
	var middle := Vector2i(at.round())
	for row: int in WATCH_ROWS.size():
		var half: int = WATCH_ROWS[row]
		on.px_rect(Rect2i(middle.x - half, middle.y + row - 3, half * 2 + 1, 1), worn.hot)
		if half > 1:
			on.px_rect(Rect2i(middle.x - half + 1, middle.y + row - 3, half * 2 - 1, 1), on.dark)
	on.px_rect(Rect2i(middle.x, middle.y - 1, 1, 2), Color.WHITE)
	on.px(middle + Vector2i(1, 0), Color.WHITE)


## The two bells and the feet of an alarm clock, on a clock face of [param size] about [param at];
## its hammer strikes one and the other as [param rings] goes on.
static func bells(
	on: DrawerCanvas, at: Vector2, size: int, rings: float, worn: DeepglowTone
) -> void:
	var left: bool = fposmod(rings, 1.0) < 0.5
	for side: float in [-1.0, 1.0]:
		var struck: bool = (side < 0.0) == left
		var out: Vector2 = ClockmakerDial.way(BELL_AT * side)
		var bell: Vector2 = at + out * (size + (4.0 if struck else 3.0))
		on.ring(bell, Vector2(4, 3), worn.hot if struck else worn.colour)
		var foot: Vector2 = ClockmakerDial.way(FOOT_AT * side)
		on.px_line(at + foot * (size + 1), at + foot * (size + 5), worn.colour)
	var hammer: Vector2 = at - Vector2(0.0, size + 5.0)
	on.px_line(at - Vector2(0.0, size), hammer, worn.colour)
	on.px_rect(
		Rect2i(Vector2i(hammer.round()) + Vector2i(-2 if left else 0, -1), Vector2i(3, 2)), worn.hot
	)


## A drop of oil on its way down, its end at [param at].
static func drop(on: DrawerCanvas, at: Vector2, worn: DeepglowTone) -> void:
	var end := Vector2i(at.round())
	on.px_rect(Rect2i(end.x - 1, end.y - 4, 3, 5), on.dark)
	on.px_rect(Rect2i(end.x, end.y - 4, 1, 2), worn.colour)
	on.px_rect(Rect2i(end.x - 1, end.y - 2, 3, 2), worn.hot)


## A drop of oil that has fallen on row [param at].y of the floor: a black pool [param wide] pixels
## long, lit along its top, with a glint.
static func oil(on: DrawerCanvas, at: Vector2, wide: int, worn: DeepglowTone) -> void:
	var middle := Vector2i(at.round())
	on.px_rect(Rect2i(middle.x - wide / 2, middle.y, wide, 1), on.dark)
	on.px_rect(Rect2i(middle.x - wide / 2 + 1, middle.y - 1, wide - 2, 1), worn.colour)
	on.px_rect(Rect2i(middle.x - 1, middle.y - 1, 2, 1), Color.WHITE)
