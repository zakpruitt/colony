class_name ShellbackLight
extends RefCounted
## What becomes of the light that the Shellback gives back, but for its spirals ([ShellbackSpiral]):
## a thread to an ally, drops that fall on one and close round it, the arm that whips out at the
## strongest enemy, and the spots before the eyes of one it blinded. Each is painted from how far it
## is through its time, from 0 to 1. Static functions only; places are pixels.

## How high a thread is bowed in its middle, whatever its length and for each pixel of that; how far
## apart the lights are that run along it, how long they are, and how bright its end is.
const BOW: float = 10.0
const BOWS: float = 0.12
const LIGHTS: int = 11
const LIGHT: int = 3
const TIP: int = 3
## Drops: where each is beside the middle, how much later than the first it falls, how far.
const DROPS: Array[int] = [0, -6, 6]
const LATER: float = 0.18
const FALLS: float = 24.0
## The band of light that closes round one: how long its bright ends are, in degrees.
const FRONT: float = 24.0
## The arm: how high it is bowed, as [constant BOW] and [constant BOWS]; how far it swings from
## side to side on its way, and how often; and from which share of its length on it is thinner.
const LASH: float = 14.0
const LASHES: float = 0.16
const SWINGS: float = 6.0
const SWINGS_ROUND: float = 9.0
const THINS: float = 0.55


## The point [param share] of the way from [param from] to [param to], on a bow that is
## [param high] pixels high in its middle.
static func bowed(from: Vector2, to: Vector2, high: float, share: float) -> Vector2:
	return from.lerp(to, share) - Vector2(0.0, 4.0 * high * share * (1.0 - share))


## A thread from [param from] to [param to], there from [param tail] to [param head] of its length,
## its lights [param runs] pixels along.
static func thread(
	canvas: DrawerCanvas, worn: DeepglowTone, from: Vector2, to: Vector2, ends: Vector2, runs: int
) -> void:
	var far: float = from.distance_to(to)
	var count: int = ceili(far * 1.4)
	var last: int = floori(ends.y * count)
	for i: int in range(ceili(ends.x * count), last + 1):
		var at: Vector2 = bowed(from, to, BOW + BOWS * far, float(i) / count)
		var colour: Color = worn.hot if posmod(i - runs, LIGHTS) < LIGHT else worn.colour
		canvas.px(at, Color.WHITE if last - i < TIP and ends.y < 1.0 else colour)


## Drops falling on one whose head is at [param head], [param share] of the way.
static func drops(canvas: DrawerCanvas, worn: DeepglowTone, head: Vector2, share: float) -> void:
	for i: int in DROPS.size():
		var fallen: float = (share - LATER * i) / (1.0 - LATER * (DROPS.size() - 1))
		if fallen < 0.0 or fallen > 1.0:
			continue
		var at := Vector2i((head + Vector2(DROPS[i], FALLS * (fallen * fallen - 1.0))).round())
		canvas.px_rect(Rect2i(at - Vector2i(0, 5), Vector2i(1, 3)), worn.colour)
		canvas.px_rect(Rect2i(at - Vector2i(1, 2), Vector2i(3, 2)), worn.hot)
		canvas.px_rect(Rect2i(at, Vector2i.ONE), Color.WHITE)


## Light running down both sides of one about [param middle], [param half] pixels wide and high
## each way, until it has closed round it at [param share] 1.
static func close_round(
	canvas: DrawerCanvas, worn: DeepglowTone, middle: Vector2, half: Vector2, share: float
) -> void:
	var under: float = canvas.floor_row()
	var down: int = roundi(180.0 * minf(share, 1.0))
	var last := Vector2.INF
	for angle: int in range(0, down + 1, 3):
		var out: Vector2 = Vector2.from_angle(deg_to_rad(angle - 90.0)) * half
		if out.round() == last:
			continue
		last = out.round()
		var colour: Color = worn.hot if down - angle < FRONT else worn.colour
		if roundf(middle.y) + last.y < under:
			canvas.px(middle.round() + last, colour)
			canvas.px(middle.round() + last * Vector2(-1.0, 1.0), colour)


## The arm from [param from] to [param to], [param out] of the way: it swings as it goes, and hangs
## still once it is there. Its tip is a round of light.
static func arm(
	canvas: DrawerCanvas, worn: DeepglowTone, from: Vector2, to: Vector2, out: float
) -> void:
	var count: int = maxi(ceili(from.distance_to(to) * 1.2), 1)
	var last: int = roundi(count * out)
	for i: int in last + 1:
		var at := Vector2i(_on_arm(from, to, float(i) / count, out).round())
		var thick: int = 3 if i < count * THINS else 2
		canvas.px_rect(Rect2i(at - Vector2i.ONE, Vector2i(thick, thick)), worn.colour)
	for i: int in last + 1:
		canvas.px(_on_arm(from, to, float(i) / count, out), worn.hot)
	round_spot(canvas, _on_arm(from, to, float(last) / count, out), 2, Color.WHITE)


## The point [param share] of the way along the arm from [param from] to [param to] as that is
## [param out] of the way.
static func _on_arm(from: Vector2, to: Vector2, share: float, out: float) -> Vector2:
	var swung: float = SWINGS * (1.0 - out) * sin(SWINGS_ROUND * (share - out)) * share
	return bowed(from, to, LASH + LASHES * from.distance_to(to), share) + Vector2(0.0, swung)


## A round spot about [param at], [param radius] pixels each way.
static func round_spot(canvas: DrawerCanvas, at: Vector2, radius: int, colour: Color) -> void:
	var middle := Vector2i(at.round())
	for row: int in range(-radius, radius + 1):
		var half: int = radius if absi(row) < radius else radius - 1
		canvas.px_rect(Rect2i(middle + Vector2i(-half, row), Vector2i(half * 2 + 1, 1)), colour)
