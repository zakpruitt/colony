class_name DruidJaws
extends RefCounted
## The jaws that a Seedling's bud has with Snapdragon. They sit on the plant and yawn, and for each
## bite they dart out on their stalk at the nearest enemy, wide open, snap shut on it as it lands
## ([method snap]) and are drawn back. After the last they wither.

## Seconds they take to get there, stay shut and need to come back.
const DARTS: float = 0.3
const HOLDS: float = 0.12
const BACK: float = 0.3
## How high the stalk is bowed, and how much more for each pixel it is long.
const BOW: float = 8.0
const BOWS: float = 0.14
## A thorn sits on every so manieth pixel of the stalk.
const THORNS: int = 7
## They are there from this age of the plant on, big from the next, and yawn once in so many
## seconds for a part of that.
const GROWN: float = 0.2
const BIG: float = 0.55
const YAWNS: float = 0.8
const YAWN: float = 0.25
## The lines that fly off as they snap: their seconds and how far they go.
const SNAPS: float = 0.18
const SNAP_FAR: float = 6.0

const SMALL: Array[String] = ["..ooo..", ".ommmo.", "mmOW#W#", "mmO#W#W", ".ommmo.", "..ooo.."]
const SHUT: Array[String] = [
	"...oooo...",
	".ooOoommo.",
	".oOommmmmo",
	"mommOW#W#W",
	"mommO#W#W#",
	".oommmmmmo",
	".oooommmo.",
	"...oooo...",
]
const HALF: Array[String] = [
	"...ooooo..",
	".ooOoommo.",
	".oOommmmOO",
	"mommOW#W#W",
	"mmmO######",
	"mommOW#W#W",
	".oommmmmOO",
	".ooooommo.",
	"...ooooo..",
]
const WIDE: Array[String] = [
	"....oooo...",
	"..ooOoomO..",
	".ooOommOW#.",
	".oommOW##..",
	"mommO####..",
	"mmmmO###...",
	"mommO####..",
	".oommOW##..",
	".ooommmOW#.",
	"..ooooomO..",
	"....oooo...",
]

static var _small: DruidStamp
static var _shut: DruidStamp
static var _half: DruidStamp
static var _wide: DruidStamp

## The ages of its act at which they bite, and where each did: it missed where that is INF.
var bites := PackedFloat32Array()
var bitten := PackedVector2Array()
## Where they are aimed.
var aimed: Vector2 = Vector2.INF

## When they are back from their last bite and gone; never, once they were stopped, and when that
## was.
var _until: float = INF
var _stopped: float = INF


## Works out their pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _small == null:
		_small = DruidStamp.new(PackedStringArray(SMALL), Vector2i(3, 3))
		_shut = DruidStamp.new(PackedStringArray(SHUT), Vector2i(4, 4))
		_half = DruidStamp.new(PackedStringArray(HALF), Vector2i(4, 4))
		_wide = DruidStamp.new(PackedStringArray(WIDE), Vector2i(4, 5))


## Jaws for an [param effect] that comes later, and again.
func _init(effect: AbilityEffect) -> void:
	for i: int in maxi(effect.repeats, 1):
		bites.append(effect.delay + i * effect.every)
		bitten.append(Vector2.INF)
	_until = bites[-1] + HOLDS + BACK


## The bite due at [param age] has landed on somebody at [param at].
func snap(age: float, at: Vector2) -> void:
	bitten[_nearest_bite(age)] = at


## No bite comes after [param age]: they are drawn back from wherever they are, and go with their
## plant.
func stop(age: float) -> void:
	_stopped = age
	_until = INF


## True while they still aim, for the bite they are out for at [param age].
func still_aim(age: float) -> bool:
	return age < bites[_nearest_bite(age)]


## Paints them for [param look] at [param age]: at home on their plant, whose top is at
## [param home], or on their way.
func paint(look: DruidLook, home: Vector2, age: float, left: bool) -> void:
	if age < GROWN or age >= _until:
		return
	var which: int = _nearest_bite(minf(age, _stopped))
	var out: float = _how_far(which, age)
	if out <= 0.0:
		var yawns: bool = fmod(age, YAWNS) < YAWN and age > BIG
		var at_home: DruidStamp = _small if age < BIG else _half if yawns else _shut
		at_home.paint(look.drawer, look.inks, home - Vector2(0.0, 3.0), left)
		return
	var since: float = age - bites[which]
	var to: Vector2 = _goes_to(which)
	var tip: Vector2 = _paint_stalk(look, home, to, out)
	var there: DruidStamp = _shut
	if since < 0.0:
		there = _half if out < 0.3 else _wide
	there.paint(look.drawer, look.inks, tip, to.x < home.x)
	if since >= 0.0 and bitten[which] != Vector2.INF:
		_paint_snap(look, to, since)


## How far off their plant they are at [param age] for bite [param which], from 0 to 1 where they
## bite: they dart out, hold on, and are drawn back.
func _how_far(which: int, age: float) -> float:
	if _goes_to(which) == Vector2.INF:
		return 0.0
	var turns: float = bites[which] + HOLDS
	if bitten[which] == Vector2.INF:
		turns = minf(turns, _stopped)
	var darts: float = clampf(1.0 + (minf(age, turns) - bites[which]) / DARTS, 0.0, 1.0)
	return pow(darts, 1.6) * (1.0 - DrawerMath.ease_out((age - turns) / BACK))


## The stalk from [param home], [param out] of the way to [param to]; where it ends.
func _paint_stalk(look: DruidLook, home: Vector2, to: Vector2, out: float) -> Vector2:
	var far: float = home.distance_to(to)
	var high: float = (BOW + BOWS * far) * out
	var count: int = maxi(ceili(far * out * 1.2), 1)
	var tip: Vector2 = home
	for i: int in count + 1:
		var share: float = out * i / count
		tip = DruidLook.over(home, to, share, high)
		look.drawer.px(tip, look.inks[2])
		if i % THORNS == THORNS - 1:
			look.drawer.px(
				tip + Vector2(0.0, 1.0 if i % (2 * THORNS) < THORNS else -1.0), look.inks[3]
			)
	return tip


## Short lines that fly off all round as they snap shut.
func _paint_snap(look: DruidLook, at: Vector2, since: float) -> void:
	if since >= SNAPS:
		return
	var far: float = 6.0 + SNAP_FAR * DrawerMath.ease_out(since / SNAPS)
	for i: int in 6:
		var way: Vector2 = Vector2.from_angle(TAU * (i + 0.5) / 6.0)
		look.drawer.line(
			at + way * far, at + way * (far + 2.0), look.inks[4 if since < 0.06 else 3]
		)


## The bite nearest in time to [param age], one that is under way before one to come.
func _nearest_bite(age: float) -> int:
	var found: int = 0
	for i: int in bites.size():
		if age >= bites[i] - DARTS:
			found = i
	return found


## Where bite [param which] goes to: where it landed, or where they are aimed until then.
func _goes_to(which: int) -> Vector2:
	return bitten[which] if bitten[which] != Vector2.INF else aimed
