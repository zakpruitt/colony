class_name DruidPlant
extends RefCounted
## A plant of the Druid's Seedling, on the head of whoever it was planted on: a sprout, two leaves,
## then a bud, a step higher with every heal ([method grow]), and creeping up between them. Light
## runs up its stem before each, and the bud swells and shakes before it opens ([method open]) into
## a flower whose petals fly, or a dandelion clock whose seeds are gone by [member bare].
##
## It holds what has become of it, at which age of its act; whoever keeps it says where it is rooted
## ([member root]) and paints it ([method paint]).


## What has flown from it: which leaves, from where, and at what age of its act.
class Flown:
	extends RefCounted
	var leaves: DruidLeaves
	var from: Vector2
	var at: float
	var salt: int


## How high it is as a sprout and full-grown, how far it creeps up between two heals, and the
## seconds a step up takes.
const LOW: float = 4.0
const HIGH: float = 15.0
const CREEPS: float = 0.8
const POPS: float = 0.22
## How often it sways, in radians a second, and how far its top does.
const SWAYS: float = 2.2
const SWAYED: float = 1.6
## Seconds from one heal to the next, those that light runs up the stem for before it, and those
## the stem is bright after it.
const EVERY: float = 1.0
const LIGHT: float = 0.3
const BRIGHT: float = 0.12
## Where its two leaves are, as shares of its height.
const LEAVES: Array[float] = [0.35, 0.62]
## The bud is a big one from this share of its heals on, and swollen and shaking for so many seconds
## before it opens.
const BUDS: float = 0.6
const SWELLS: float = 0.45
## The seconds from its opening at which each frame of the flower begins, those it keeps its petals
## for, those it stands bare, and those it takes to wither. One that withers as it opens is open
## first.
const FRAMES: Array[float] = [0.0, 0.04, 0.09, 0.15, 0.28]
const KEEPS: float = 0.6
const BARE: float = 0.15
const WITHERS: float = 0.4
## How far open the flower is in each of those frames; its petals, how far out their middles are and
## how big they are, and its heart, in pixels.
const OPEN: Array[float] = [0.35, 0.6, 0.85, 1.12, 1.0]
const PETALS: int = 5
const PETAL_FAR: float = 4.2
const PETAL_BIG: float = 2.8
const HEART_BIG: float = 1.5
## The tufts of a dandelion clock and how far out they are, small and full.
const TUFTS: int = 12
const TUFTS_SMALL: float = 4.0
const TUFTS_FAR: float = 6.0

const SPROUT: Array[String] = ["OO.OO", ".oOo."]
const LEAF: Array[String] = [".OO", "oo."]
const LEAF_BIG: Array[String] = ["..OOO", "ooooO", ".mm.."]
const BUD_SMALL: Array[String] = [".O.", "OoO", "mom", ".m."]
const BUD: Array[String] = ["..O..", ".OoO.", "OoWoO", "moOom", ".mom."]
const BUD_FULL: Array[String] = [
	"...O...", ".OOoOO.", ".OoWoO.", "OooWooO", "momOmom", ".mmomm.", "..mmm.."
]
const HEART: Array[String] = [".oo.", "oOOo", "oOOo", ".oo."]

static var _sprout: DruidStamp
static var _leaves: Array[DruidStamp] = []
static var _buds: Array[DruidStamp] = []
static var _flower: Array[DruidStamp] = []
## The clock small, whole, with half its tufts and with none.
static var _clock: Array[DruidStamp] = []
static var _heart: DruidStamp
## What flies as it opens, and its petals.
static var _shed: DruidLeaves
static var _petals: DruidLeaves

## Who has it, where it is rooted, and how far its top trails behind that as it is carried along.
var bearer: int = -1
var root: Vector2 = Vector2.ZERO
var trails: float = 0.0
## The column its bearer stood in when it was last carried along.
var stood: float = 0.0
## The heals it has had, of how many, and when the last was.
var steps: int = 0
var of: int = 1
var stepped: float = 0.0
## When it opened, and once more; when it is to, for its bud to swell.
var due: float = INF
var opened: float = INF
var due_again: float = INF
var reopened: float = INF
## Whether it opens as a dandelion clock, and when the last of its seeds is gone.
var is_clock: bool = false
var bare: float = INF
## When it withers.
var withers: float = INF
var salt: int = 0

## Whether it still has the petals it opened with, and whether it keeps them to its end.
var _petalled: bool = false
var _keeps_petals: bool = false
var _flown: Array[Flown] = []


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _sprout != null:
		return
	_sprout = DruidStamp.new(PackedStringArray(SPROUT), Vector2i(2, 1))
	_leaves = [
		DruidStamp.new(PackedStringArray(LEAF), Vector2i(0, 1)),
		DruidStamp.new(PackedStringArray(LEAF_BIG), Vector2i(0, 1)),
	]
	_buds = [
		DruidStamp.new(PackedStringArray(BUD_SMALL), Vector2i(1, 3)),
		DruidStamp.new(PackedStringArray(BUD), Vector2i(2, 4)),
		DruidStamp.new(PackedStringArray(BUD_FULL), Vector2i(3, 6)),
	]
	for share: float in OPEN:
		_flower.append(_flower_at(share))
	_clock = [
		_clock_of(TUFTS_SMALL, 1),
		_clock_of(TUFTS_FAR, 1),
		_clock_of(TUFTS_FAR, 2),
		_clock_of(0.0, 1)
	]
	_heart = DruidStamp.new(PackedStringArray(HEART), Vector2i(2, 2))
	_shed = DruidLeaves.new(DruidLeaves.LEAF, 7, 16.0, 13.0, 0.8)
	_petals = DruidLeaves.new(DruidLeaves.PETAL, 6, 22.0, 14.0, 1.0, 20.0)


# --- What becomes of it ---------------------------------------------------------


## A heal of it has come, at [param age]: it is a step higher.
func grow(age: float) -> void:
	steps = mini(steps + 1, of)
	stepped = age


## It opens at [param age], for the second time if it has already.
func open(age: float) -> void:
	if opened < INF:
		reopened = age
	else:
		steps = of
		stepped = age
		opened = age
	_petalled = reopened < INF or not is_clock
	if _petalled:
		_let_fly(_shed, age)
	if reopened < INF or due_again == INF:
		withers = age + KEEPS + BARE


## It goes, from [param age] on or once it is open, if it is not on its way already.
func wither(age: float) -> void:
	var opens: float = reopened if reopened < INF else opened
	withers = minf(withers, maxf(age, opens + FRAMES[-1]) if opens < INF else age)


## Nothing more comes of it from [param age] on: it goes as it is, its petals with it.
func end(age: float) -> void:
	wither(age)
	_keeps_petals = true


## Lets its petals fly once it has kept them long enough, or as it withers.
func shed(age: float) -> void:
	if not _petalled or _keeps_petals:
		return
	if age >= minf((reopened if reopened < INF else opened) + KEEPS, withers):
		_petalled = false
		_let_fly(_petals, age)


func _let_fly(leaves: DruidLeaves, age: float) -> void:
	var flown := Flown.new()
	flown.leaves = leaves
	flown.from = top(age) - Vector2(0.0, 3.0)
	flown.at = age
	flown.salt = salt + _flown.size()
	_flown.append(flown)


## [param pixels] to the side it is carried in [param delta] seconds: its top lags behind.
func carry(pixels: float, delta: float) -> void:
	var lags: float = clampf(-0.06 * pixels / maxf(delta, 0.001), -4.0, 4.0)
	trails = lerpf(trails, lags, 1.0 - exp(-9.0 * delta))


# --- How it looks -----------------------------------------------------------------


## How high it is at [param age], in pixels.
func height(age: float) -> float:
	var from: float = lerpf(LOW, HIGH, (steps - 1.0) / of) if steps > 0 else 0.0
	var to: float = lerpf(LOW, HIGH, float(steps) / of)
	var high: float = lerpf(from, to, DruidLook.back_out((age - stepped) / POPS))
	if opened == INF:
		high += CREEPS * clampf((age - stepped) / EVERY, 0.0, 1.0)
	return high * _there(age)


## The place its bud or flower sits at, at [param age].
func top(age: float) -> Vector2:
	return _on_stem(roundi(height(age)), age, 1.0)


## Paints it for [param look] at [param age], turned to the left with [param left]; without its bud
## when that is elsewhere ([param headless]).
func paint(look: DruidLook, age: float, left: bool, headless: bool = false) -> void:
	var there: float = _there(age)
	if there > 0.0:
		var high: int = roundi(height(age))
		_paint_stem(look, high, age)
		if steps > 0 or opened < INF:
			_paint_leaves(look, high, age, there)
		if not headless or opened < INF:
			_paint_head(look, _on_stem(high, age, 1.0), age, left, there)
	for flown: Flown in _flown:
		flown.leaves.paint(look.drawer, look.inks, flown.from, age - flown.at, flown.salt)


## How much of it is left at [param age], from 1 down to 0.
func _there(age: float) -> float:
	return 1.0 - clampf((age - withers) / WITHERS, 0.0, 1.0)


## Its stem's pixel [param up] over its root, [param share] of the way to its top.
func _on_stem(up: int, age: float, share: float) -> Vector2:
	var sways: float = sin(age * SWAYS + share * 1.7) * SWAYED * share + trails * share * share
	return root + Vector2(roundf(sways), 1 - up)


func _paint_stem(look: DruidLook, high: int, age: float) -> void:
	var lit: float = (age - stepped - EVERY + LIGHT) / LIGHT if opened == INF else -1.0
	var bright: bool = age - stepped < BRIGHT and steps > 0
	for up: int in range(1, high + 1):
		var share: float = float(up) / high
		var ink: int = 3 if bright else 2
		if lit >= 0.0 and absf(share - lit) < 0.16:
			ink = 4
		look.drawer.px(_on_stem(up, age, share), look.inks[ink])


## One to each side, the second as it has had half its heals.
func _paint_leaves(look: DruidLook, high: int, age: float, there: float) -> void:
	var big: int = 1 if 2 * steps > of else 0
	for i: int in LEAVES.size():
		var share: float = LEAVES[i]
		var at: Vector2 = _on_stem(maxi(roundi(high * share), 1), age, share)
		var side: int = -1 if i == 0 else 1
		_leaves[big].paint(look.drawer, look.inks, at + Vector2(side, 0), side < 0, there)


func _paint_head(look: DruidLook, at: Vector2, age: float, left: bool, there: float) -> void:
	if reopened < INF:
		_paint_flower(look, at, age - reopened, there)
	elif opened < INF and is_clock:
		if age < bare or due_again == INF:
			_paint_clock(look, at, age, there)
		else:
			_paint_bud(look, at, (age - bare) / (due_again - bare), due_again - age, left)
	elif opened < INF:
		_paint_flower(look, at, age - opened, there)
	elif steps == 0:
		_sprout.paint(look.drawer, look.inks, at, left, there)
	else:
		_paint_bud(look, at, float(steps) / of, due - age, left)


## A bud [param grown] of the way (0 to 1), which opens in [param opens] seconds.
func _paint_bud(look: DruidLook, at: Vector2, grown: float, opens: float, left: bool) -> void:
	var full: bool = opens < SWELLS and grown >= BUDS
	var shakes: float = signf(sin(opens * 44.0)) if full else 0.0
	var size: int = 2 if full else 1 if grown >= BUDS else 0
	_buds[size].paint(look.drawer, look.inks, at + Vector2(shakes, 0.0), left)


## A flower that opened [param since] seconds ago; its heart alone once its petals are gone.
func _paint_flower(look: DruidLook, at: Vector2, since: float, there: float) -> void:
	var middle: Vector2 = at - Vector2(0.0, 3.0)
	if not _petalled:
		_heart.paint(look.drawer, look.inks, middle, false, there)
		return
	var frame: int = 0
	while frame < FRAMES.size() - 1 and since >= FRAMES[frame + 1]:
		frame += 1
	_flower[frame].paint(look.drawer, look.inks, middle, false, there)


## A clock that has all of its seeds at first, and none from [member bare] on.
func _paint_clock(look: DruidLook, at: Vector2, age: float, there: float) -> void:
	var since: float = age - opened
	var left: float = (bare - age) / maxf(bare - opened, 0.001)
	var which: int = 0 if since < FRAMES[2] else 1 if left > 0.6 else 2 if left > 0.0 else 3
	_clock[which].paint(look.drawer, look.inks, at - Vector2(0.0, 3.0), false, there)


# --- Its pictures -----------------------------------------------------------------


## A flower [param share] of the way open: round petals with bright rims, black round its heart.
static func _flower_at(share: float) -> DruidStamp:
	var far: float = PETAL_FAR * share
	var big: float = PETAL_BIG * (0.45 + 0.55 * share)
	var heart: float = HEART_BIG * minf(0.6 + 0.4 * share, 1.0)
	var reach: int = ceili(far + big) + 1
	var rows := PackedStringArray()
	for y: int in range(-reach, reach + 1):
		var row: String = ""
		for x: int in range(-reach, reach + 1):
			var at := Vector2(x, y)
			var nearest: float = INF
			var next: float = INF
			for i: int in PETALS:
				var petal: Vector2 = Vector2.from_angle(TAU * i / PETALS - PI / 2.0) * far
				var off: float = at.distance_to(petal)
				next = minf(maxf(nearest, off), next)
				nearest = minf(nearest, off)
			row += _in_flower(at.length(), nearest, next - nearest, Vector3(far, big, heart), share)
		rows.append(row)
	return DruidStamp.new(rows, Vector2i(reach, reach))


## The letter of a flower's pixel [param out] of its middle, [param off] the middle of the nearest
## petal and [param seam] nearer to that than to the next. [param sizes] are how far out the petals
## are, how big, and how big the heart is.
static func _in_flower(out: float, off: float, seam: float, sizes: Vector3, share: float) -> String:
	if out <= sizes.z:
		return "W" if out <= sizes.z * 0.75 else "O"
	if out <= sizes.z + 0.9 and share > 0.7:
		return "#"
	if off > sizes.y:
		return "m" if out <= sizes.x else "."
	if seam < 0.75:
		return "m"
	return "O" if off > sizes.y - 0.95 and out > sizes.x * 0.9 else "o"


## A dandelion clock whose tufts are [param far] out (0 for none), every [param nth] of them.
static func _clock_of(far: float, nth: int) -> DruidStamp:
	var reach: int = ceili(TUFTS_FAR)
	var inks: Dictionary[Vector2i, String] = {}
	for i: int in range(0, TUFTS, nth):
		var way: Vector2 = Vector2.from_angle(TAU * i / TUFTS - PI / 2.0)
		if far > 0.0:
			inks[Vector2i((way * far * 0.5).round())] = "m"
			inks[Vector2i((way * far * 0.78).round())] = "O"
			inks[Vector2i((way * far).round())] = "W"
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			inks[Vector2i(x, y)] = "O" if x == 0 and y == 0 else "o" if x * y == 0 else "m"
	var rows := PackedStringArray()
	for y: int in range(-reach, reach + 1):
		var row: String = ""
		for x: int in range(-reach, reach + 1):
			row += inks[Vector2i(x, y)] if inks.has(Vector2i(x, y)) else "."
		rows.append(row)
	return DruidStamp.new(rows, Vector2i(reach, reach))
