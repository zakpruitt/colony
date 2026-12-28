class_name ShellbackShell
extends RefCounted
## The Shellback's shell with nobody in sight, as its looks paint it: a black disc with a dim rim,
## and on it the coil, of which the part that what its hero has kept has lit is hot, from the rim
## inwards. Two eyes may look over the rim ([method paint_eyes]). It turns as it rolls along
## ([method roll_to]). The pixels of its disc and of its coil are worked out ahead for every size
## and turn ([method make_ready]).

## From its middle to its rim, in pixels: on its hero's arm, and with the hero in it.
const ON_ARM: float = 6.5
const WHOLE: float = 11.5
## The coil: the angle its end at the rim is at as the shell lies at rest, the radians from there to
## its middle at most, how far those two are from the rim and from the middle, and the pixels from
## one turn of it to the next at least, which leaves a small shell fewer.
const COIL_END: float = 1.1
const COIL: float = 12.2
const COIL_TO: float = 2.6
const COIL_FROM: float = 0.6
const COIL_APART: float = 2.6
## Into how many turns a whole one is told apart.
const TURNS: int = 48
## The sizes it is painted at, in half pixels: the least and the biggest of any look, and of those a
## look turns, which are the ones a hero is in, those of them that swell past [constant WHOLE] too.
const SIZES := Vector2i(6, 28)
const TURNED := Vector2i(13, 25)
## The pixels at the end of the coil's light that are white.
const FRONT: int = 2
## The pixels of the light that runs along a printed coil.
const GLINT: int = 6
## The rings its coil is in a blur: how much of each is lit and dark by turns, in the points a ring
## is drawn from.
const BLUR_ON: int = 21
const BLUR_OFF: int = 3
## The eyes, each to its side of the middle: where its stalk leaves the shell, under the rim, where
## it ends over it, how much lower the one ahead is and how far both lean the way they look; and the
## points of a stalk.
const ROOT := Vector2(1.5, 2.0)
const END := Vector2(4.5, -7.0)
const LOWER: float = 1.5
const LEANS: float = 1.5
const STALK_POINTS: int = 6
## How far out a stalk is at least for its eye to show.
const EYE_FROM: float = 0.34

## One for each of [constant SIZES].
static var _discs: Array[Disc] = []

## Its middle, and how far that is from the rim.
var middle: Vector2 = Vector2.ZERO
var radius: float = ON_ARM
## How far it has turned, in radians: 0 as it lies on its hero's sheet.
var turn: float = 0.0
## Which way its hero faces: a shell carried to the left is the mirror of one carried to the right.
var facing: float = 1.0
## How much of the coil is lit, from 0 to 1.
var kept: float = 0.0
## True while it turns so fast that its coil is rings.
var blurred: bool = false


## The pixels of a shell of one size, from its middle: the rows of its disc, the runs of its rim,
## and those of its coil from the rim to the middle, for each turn of it or the one of a size that
## isn't turned.
class Disc:
	extends RefCounted
	var rows: Array[Rect2i] = []
	var rim: Array[Rect2i] = []
	var coils: Array[PackedVector2Array] = []


## Works out the pixels of every size and turn, some 13 ms the first time this is asked. To be asked
## before anything here is painted: the drawer does as it is made, so that no fight waits for it.
static func make_ready() -> void:
	for key: int in range(SIZES.x + _discs.size(), SIZES.y + 1):
		_discs.append(_made(key))


## Has it lie on the row over [param floor_row], its middle at [param x], turned as far as it has
## rolled to come there.
func roll_to(x: float, floor_row: float) -> void:
	turn += (x - middle.x) * facing / radius
	lie_at(x, floor_row)


## Has it lie on the row over [param floor_row], its middle at [param x].
func lie_at(x: float, floor_row: float) -> void:
	middle = Vector2(x, floor_row - 1.0 - floorf(radius))


## Paints it on [param canvas] in [param worn]'s colours, its rim in [param rim].
func paint(canvas: DrawerCanvas, worn: DeepglowTone, rim: Color) -> void:
	var disc: Disc = _disc_of(radius)
	var at := Vector2i(middle.round())
	for row: Rect2i in disc.rows:
		canvas.px_rect(Rect2i(at + row.position, row.size), canvas.dark)
	for run: Rect2i in disc.rim:
		canvas.px_rect(Rect2i(at + run.position, run.size), rim)
	if blurred:
		_paint_blur(canvas, worn)
		return
	var coil: PackedVector2Array = _coil_of(disc, turn)
	var lit: int = roundi(clampf(kept, 0.0, 1.0) * coil.size())
	var white: int = lit - FRONT if lit < coil.size() else 0
	for i: int in coil.size():
		var colour: Color = worn.colour
		if i < lit:
			colour = Color.WHITE if i >= white else worn.hot
		canvas.px(Vector2(at) + coil[i] * Vector2(facing, 1.0), colour)


## Paints the coil as rings one inside the other, turned as far as it is, those lit from the rim
## inwards.
func _paint_blur(canvas: DrawerCanvas, worn: DeepglowTone) -> void:
	var out: float = radius - COIL_TO
	var rings: int = floori(out / COIL_APART) + 1
	for i: int in rings:
		var size: Vector2 = Vector2.ONE * (out - i * COIL_APART)
		var lit: bool = i + 0.5 < clampf(kept, 0.0, 1.0) * rings
		var dashed: Vector3 = DrawerCanvas.dashes(size, BLUR_ON, BLUR_OFF, turn * facing)
		canvas.ring(middle.round(), size, worn.hot if lit else worn.colour, dashed)


## Paints the coil alone, printed on something: bright while it is [param fresh], and after that
## dim, a short light running along it from its end at the rim, [param run] of the way there.
func paint_print(canvas: DrawerCanvas, worn: DeepglowTone, fresh: bool, run: float) -> void:
	var coil: PackedVector2Array = _coil_of(_disc_of(radius), turn)
	var light: int = roundi(run * (coil.size() + GLINT))
	for i: int in coil.size():
		var colour: Color = worn.hot if fresh else worn.dim
		if not fresh and i < light and i >= light - GLINT:
			colour = worn.colour
		canvas.px(middle.round() + coil[i] * Vector2(facing, 1.0), colour)


## Paints the coil alone, as light, wound up [param share] of the way from its end at the rim.
func paint_coil(canvas: DrawerCanvas, worn: DeepglowTone, share: float) -> void:
	var coil: PackedVector2Array = _coil_of(_disc_of(radius), turn)
	for i: int in roundi(coil.size() * clampf(share, 0.0, 1.0)):
		var at: Vector2 = middle.round() + coil[i] * Vector2(facing, 1.0)
		canvas.px(at, worn.hot if i < coil.size() / 2 else worn.colour)


## Paints its two eyes, [param out] of the way over its rim (1 all the way), each going its own way
## as [param clock] runs and both looking [param way]: 1 ahead, -1 back, more to lean over further.
## To be painted before the shell.
func paint_eyes(
	canvas: DrawerCanvas, worn: DeepglowTone, out: float, clock: float, way: float
) -> void:
	if out <= 0.0:
		return
	var top: Vector2 = middle.round() - Vector2(0.0, floorf(radius))
	var ahead: bool = facing * way > 0.0
	for side: float in [-1.0, 1.0]:
		var root: Vector2 = top + ROOT * Vector2(side, 1.0)
		var sway := Vector2(sin(2.6 * clock + side) * 1.2, sin(3.1 * clock + 2.0 * side) * 0.6)
		var end: Vector2 = top + END * Vector2(side, 1.0) + sway
		end += Vector2(LEANS * facing * way, LOWER if side == facing else 0.0)
		var bend := Vector2(end.x, root.y - 1.0)
		var tip: Vector2 = root
		for point: int in STALK_POINTS:
			var share: float = out * (point + 1.0) / STALK_POINTS
			var next: Vector2 = root.lerp(bend, share).lerp(bend.lerp(end, share), share).round()
			canvas.line(tip, next, worn.dim)
			tip = next
		if out < EYE_FROM:
			continue
		var corner := Vector2i(tip) - Vector2i(1 if side < 0.0 else 0, 2)
		canvas.px_rect(Rect2i(corner, Vector2i(2, 2)), worn.colour)
		canvas.px(Vector2(corner) + Vector2(1.0 if ahead else 0.0, 1.0), worn.hot)


static func _disc_of(size: float) -> Disc:
	return _discs[clampi(roundi(size * 2.0), SIZES.x, SIZES.y) - SIZES.x]


static func _coil_of(disc: Disc, turned: float) -> PackedVector2Array:
	return disc.coils[posmod(roundi(turned / TAU * TURNS), TURNS) % disc.coils.size()]


## The disc that is [param key] half pixels from its middle to its rim.
static func _made(key: int) -> Disc:
	var disc := Disc.new()
	var size: float = key / 2.0
	for step: int in TURNS if key >= TURNED.x and key <= TURNED.y else 1:
		disc.coils.append(_wound(size, step))
	var tall: int = floori(size)
	for y: int in range(-tall, tall + 1):
		var wide: int = _half_row(size, y)
		var inside: int = _half_row(size - 1.0, y)
		disc.rows.append(Rect2i(-wide, y, wide * 2 + 1, 1))
		if inside < 0:
			disc.rim.append(Rect2i(-wide, y, wide * 2 + 1, 1))
			continue
		var run: int = maxi(wide - inside, 1)
		disc.rim.append(Rect2i(-wide, y, run, 1))
		disc.rim.append(Rect2i(wide - run + 1, y, run, 1))
	return disc


## The pixels each way from the middle in row [param y] of a disc of [param size]; -1 for none.
static func _half_row(size: float, y: int) -> int:
	var left: float = size * size - y * y
	return floori(sqrt(left)) if left >= 0.0 else -1


## How far the coil of a shell of [param size] turns, in radians.
static func coil_turns(size: float) -> float:
	return minf(COIL, TAU * (size - COIL_TO - COIL_FROM) / COIL_APART)


## The pixels of the coil of a shell of [param size] that is [param step] of [constant TURNS]
## turned.
static func _wound(size: float, step: int) -> PackedVector2Array:
	var coil := PackedVector2Array()
	var turns: float = coil_turns(size)
	var count: int = ceili(turns * size)
	for i: int in count + 1:
		var share: float = float(i) / count
		var angle: float = COIL_END + TAU * step / TURNS - share * turns
		var out: float = lerpf(size - COIL_TO, 0.0, share) + COIL_FROM
		var pixel: Vector2 = (Vector2.from_angle(angle) * out).round()
		if not coil.has(pixel):
			coil.append(pixel)
	return coil
