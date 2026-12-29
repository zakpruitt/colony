class_name DruidWindfall
extends RefCounted
## What falls from the crown of the Druid's Old Oak onto the head of each ally, there on its beat: a
## big leaf that sways down and lies there for a moment, or an acorn that has ripened in the crown,
## drops and bounces off.

## How far over the floor it falls from.
const FROM: float = 44.0
## The leaf: seconds it sinks for and lies there, how far it sways to each side, and how often.
const SINKS: float = 0.85
const LIES: float = 0.7
const SWAYS: float = 7.0
const SWINGS: float = 1.5
## The acorn: seconds it hangs there for, those of them it is small, and those it drops for.
const RIPENS: float = 1.3
const SMALL_FOR: float = 0.4
const DROPS: float = 0.26
## Its bounce off the head: its seconds, how far aside and up it goes, and how long it lies there.
const BOUNCES: float = 0.45
const BOUNCES_FAR: float = 13.0
const BOUNCES_UP: float = 9.0
const STAYS: float = 0.5
## The ring as it lands: its seconds, and its size at first and at most.
const RINGS: float = 0.3
const RINGS_WIDE := Vector2(2.0, 9.0)
## The seconds in which the leaf goes, and those in which one goes with the oak that has not come
## down yet.
const GOES: float = 0.2
const LEFT_OUT: float = 0.3

## The leaf as it lies flat and as it tilts, and the acorn when it is small and ripe.
const FLAT: Array[String] = [
	"...##..##....",
	"..#OO##OO##..",
	".#ooOOooOOo#.",
	"OOWOWOOWOOWO#",
	".#ooOOooOOo#.",
	"..#oo##oo##..",
	"...##..##....",
]
const TILTED: Array[String] = [
	"........##.",
	"......##OO#",
	"....##oOWO#",
	"..##OooWo#.",
	".#OOoWWoo#.",
	".#ooWooo#..",
	"#oOWo###...",
	"#OO##......",
	"OO.........",
]
const GREEN: Array[String] = [".#.", "#o#", "#O#", ".#."]
const ACORN: Array[String] = [
	"...#...",
	"..#o#..",
	".#mmm#.",
	"#mmmmm#",
	"#######",
	"#OOWOO#",
	"#OOWOO#",
	".#OOO#.",
	"..#O#..",
	"...#...",
]

static var _flat: DruidStamp
static var _tilted: DruidStamp
static var _green: DruidStamp
static var _acorn: DruidStamp

## What brings it, whether that is an acorn, and when it lands.
var effect: AbilityEffect
var is_acorn: bool = false
var lands: float = 0.0
## Whom it is for, and whether that is known.
var to := PackedInt32Array()
var is_sure: bool = false


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _flat != null:
		return
	_flat = DruidStamp.new(PackedStringArray(FLAT), Vector2i(6, 6))
	_tilted = DruidStamp.new(PackedStringArray(TILTED), Vector2i(4, 7))
	_green = DruidStamp.new(PackedStringArray(GREEN), Vector2i(1, 3))
	_acorn = DruidStamp.new(PackedStringArray(ACORN), Vector2i(3, 9))


func _init(by: AbilityEffect, acorn: bool) -> void:
	effect = by
	is_acorn = acorn
	lands = by.delay


## The seconds before it lands from which something of it shows.
func ahead() -> float:
	return DROPS + RIPENS if is_acorn else SINKS


## It has landed on [param ids] at [param age].
func land(ids: PackedInt32Array, age: float) -> void:
	to = ids
	lands = age
	is_sure = true


## How long after its landing nothing of it is left.
func lasts() -> float:
	return BOUNCES + STAYS if is_acorn else LIES


## Paints those of [param look]'s oak, whose foot is at [param foot], at [param age], [param gone]
## after that began to go: one that has landed by then stays as long as any.
func paint(look: DruidLook, foot: Vector2, age: float, salt: int, gone: float) -> void:
	var since: float = age - lands
	if since < -ahead() or (since > DruidLook.SLACK and not is_sure):
		return
	var there: float = 1.0 if is_sure else 1.0 - clampf(gone / LEFT_OUT, 0.0, 1.0)
	if there <= 0.0:
		return
	for i: int in to.size():
		if not look.drawer.standing(to[i]):
			continue
		var head: Vector2 = look.crown_of(to[i])
		var from := Vector2(head.x, minf(foot.y - FROM, head.y - 6.0))
		if is_acorn:
			_paint_acorn(look, from, head, since, there, 1 if (i + salt) % 2 == 0 else -1)
		else:
			_paint_leaf(look, from, head, since, there, DruidLook.chance(salt, i) * TAU)
		look.paint_ring(head, since / RINGS, RINGS_WIDE)


func _paint_leaf(
	look: DruidLook, from: Vector2, head: Vector2, since: float, there: float, turn: float
) -> void:
	if since >= LIES:
		return
	there = minf(there, (LIES - since) / GOES)
	var share: float = clampf(1.0 + since / SINKS, 0.0, 1.0)
	var swing: float = turn + share * SWINGS * TAU
	var at: Vector2 = from.lerp(head, share)
	at.x += sin(swing) * SWAYS * (1.0 - share * share)
	var goes: float = cos(swing) * (1.0 - share)
	var stamp: DruidStamp = _flat if absf(goes) < 0.25 else _tilted
	stamp.paint(look.drawer, look.inks, at, goes < 0.0, there)


func _paint_acorn(
	look: DruidLook, from: Vector2, head: Vector2, since: float, there: float, side: int
) -> void:
	if since < -DROPS:
		var hangs: DruidStamp = _green if since + DROPS + RIPENS < SMALL_FOR else _acorn
		hangs.paint(look.drawer, look.inks, from, false, there)
	elif since < 0.0:
		var share: float = 1.0 + since / DROPS
		_acorn.paint(look.drawer, look.inks, from.lerp(head, share * share), false, there)
	elif since < BOUNCES + STAYS:
		var share: float = minf(since / BOUNCES, 1.0)
		var on_floor := Vector2(head.x + side * BOUNCES_FAR, look.drawer.floor_row() - 1.0)
		var at: Vector2 = DruidLook.over(head, on_floor, share, 0.0)
		at.y = lerpf(head.y, on_floor.y, share * share) - sin(share * PI) * BOUNCES_UP
		if since < BOUNCES + STAYS - 0.2 or not DrawerMath.blinked(since):
			_acorn.paint(look.drawer, look.inks, at)
