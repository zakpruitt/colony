class_name DruidSquirrel
extends RefCounted
## The squirrel in the Druid's Old Oak. It sits on a bough on the enemies' side, at the edge of the
## crown, winds up before each of its nuts and throws it: that is at the enemy on its beat, and
## drops off it. As the crown goes it ducks back down behind its bough, and that goes in.

## Seconds after the crown sprouts at which its bough comes out of the leaves and those that takes;
## then it comes up itself.
const LEAVES: float = 0.3
const COMES: float = 0.14
const UP: float = 0.12
## Seconds a nut is on its way, those the squirrel winds up for before it and has its arm out for
## after, how high the way is bowed, and those in which the nut drops off the enemy.
const FLIES: float = 0.24
const WINDS: float = 0.2
const THROWS: float = 0.14
const BOWED: float = 8.0
const FALLS: float = 0.3
## How far past the crown's end it sits, how high over the floor, and where its hand is from there
## as it throws.
const OUT: float = 11.0
const HIGH: float = 37.0
const HAND := Vector2(7.0, -6.0)
## The bough it sits on: how far that begins inside the crown and ends past the squirrel, and its
## three rows from the back to the front: black round one of colour.
const BOUGH_IN: float = 26.0
const BOUGH_OUT: float = 8.0
const BOUGH_ROWS: Array[int] = [2, 0, 1]

const SITS: Array[String] = [
	"..ooo...........",
	".o###o....o.o...",
	"o#####o..o#o#o..",
	"o##oo##o.o####o.",
	"o##o.o#o.o##W#o.",
	"o##o.o#oo####oo.",
	".o#o..o######o..",
	".o##o.o#####oO..",
	"..o##oo####oOWO.",
	"...o########oO..",
	"....o######o....",
	"....o#####o.....",
	"...oo##oo##o....",
	"...ooooooooo....",
]
const WOUND_UP: Array[String] = [
	"..ooo..OWO......",
	".o###o..Oo......",
	"o#####o.o#o.o.o.",
	"o##oo##o.o#o#o#o",
	"o##o.o#o..o####o",
	"o##o.o#oo###W##o",
	".o#o..o#######o.",
	".o##o.o######o..",
	"..o##oo#####o...",
	"...o#######o....",
	"....o######o....",
	"....o#####o.....",
	"...oo##oo##o....",
	"...ooooooooo....",
]
const LETS_FLY: Array[String] = [
	"..ooo...........",
	".o###o.....o.o..",
	"o#####o...o#o#o.",
	"o##oo##o..o####o",
	"o##o.o#o.o##W##o",
	"o##o.o#oo#####o.",
	".o#o..o######ooo",
	".o##o.o########O",
	"..o##oo####ooooo",
	"...o#######o....",
	"....o######o....",
	"....o#####o.....",
	"...oo##oo##o....",
	"...ooooooooo....",
]
const NUT: Array[String] = [".oo.", "oWOo", "oOOo", ".oo."]

static var _poses: Array[DruidStamp] = []
static var _nut: DruidStamp

## What it throws, when each nut is at the enemy, whom the one on its way is for, and the place it
## is bound for: it turns in the air when another enemy comes nearer.
var effect: AbilityEffect
var throws := PackedFloat32Array()
var aim: int = -1
var bound: Vector2 = Vector2.ZERO
## Where the last nut struck, and when.
var struck: Vector2 = Vector2.ZERO
var struck_at: float = -INF
## Where it sits, and which way it throws.
var at: Vector2 = Vector2.ZERO
var way: float = 1.0


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _nut != null:
		return
	for pose: Array[String] in [SITS, WOUND_UP, LETS_FLY]:
		_poses.append(DruidStamp.new(PackedStringArray(pose), Vector2i(7, pose.size() - 1)))
	_nut = DruidStamp.new(PackedStringArray(NUT), Vector2i(1, 2))


## One that throws what [param by] does, on the side [param toward] of the oak whose foot is at
## [param foot] and whose crown reaches [param half] each way.
func _init(by: AbilityEffect, foot: Vector2, half: float, toward: float) -> void:
	effect = by
	way = toward
	at = foot + Vector2(way * (half + OUT), -HIGH)
	for i: int in maxi(by.repeats, 1):
		throws.append(by.delay + i * by.every)


## The nut on its way, in this frame of [param delta] seconds of [param act], is for the one that
## [param look] finds now.
func aim_at(look: DruidLook, act: ClassDrawer.Act, delta: float) -> void:
	var left: float = _until_next(act.age)
	var is_new: bool = aim < 0
	aim = look.one_found(act, effect) if left <= FLIES else -1
	if aim >= 0:
		var body: Vector2 = look.body_of(aim)
		bound = body if is_new else DruidLook.turn_to(bound, body, left, delta)


## Its nut has struck at [param place], [param age] into its act.
func strike(place: Vector2, age: float) -> void:
	struck = place
	struck_at = age
	aim = -1


## It throws no more, and no nut is on its way.
func stop() -> void:
	throws.clear()
	aim = -1


## Seconds from [param age] to the next nut's landing, a little below 0 while one just due is not
## told of; INF for none.
func _until_next(age: float) -> float:
	for lands: float in throws:
		if lands > maxf(age, struck_at) - DruidLook.SLACK and not _is_told(lands):
			return lands - age
	return INF


## Whether the nut due at [param lands] is the last that struck.
func _is_told(lands: float) -> bool:
	return lands <= struck_at + DruidLook.SLACK


## Paints it and its bough on [param canvas], behind the figures, at [param age], [param sprouted]
## seconds after the crown sprouted and [param gone] after that began to go.
func paint(look: DruidLook, canvas: DrawerCanvas, age: float, sprouted: float, gone: float) -> void:
	var since: float = sprouted - LEAVES
	if gone > 0.0:
		since = minf(since, COMES + UP) - gone
	if since < 0.0:
		return
	var out: float = DrawerMath.ease_out(since / COMES)
	var from := Vector2(at.x - way * BOUGH_IN, at.y + 3.0)
	var tip := Vector2(at.x + way * BOUGH_OUT, at.y + 1.0)
	for row: int in BOUGH_ROWS:
		var ink: Color = look.inks[0 if row != 1 else 2]
		canvas.line(from + Vector2(0, row), from.lerp(tip, out) + Vector2(0, row), ink)
	if since < COMES:
		return
	var next: float = _until_next(age)
	var pose: int = 0
	if next > FLIES and next <= FLIES + WINDS:
		pose = 1
	elif next <= FLIES and next > FLIES - THROWS:
		pose = 2
	var under: float = roundf(6.0 * maxf(1.0 - (since - COMES) / UP, 0.0))
	_poses[pose].paint(canvas, look.inks, at + Vector2(0, under), way < 0.0)


## Paints the nut on its way and the one that drops off the enemy, over the figures.
func paint_nut(look: DruidLook, age: float) -> void:
	var next: float = _until_next(age)
	if next <= FLIES and aim >= 0:
		var hand: Vector2 = at + Vector2(HAND.x * way, HAND.y)
		var share: float = minf(1.0 - next / FLIES, 1.0)
		for i: int in 3:
			var trail: float = share - 0.09 * (i + 1)
			if trail > 0.0:
				var place: Vector2 = DruidLook.over(hand, bound, trail, BOWED)
				look.drawer.px(place, look.inks[2 if i == 0 else 1])
		_nut.paint(look.drawer, look.inks, DruidLook.over(hand, bound, share, BOWED))
	var since: float = age - struck_at
	if since >= 0.0 and since < FALLS:
		var share: float = since / FALLS
		var down := Vector2(struck.x - way * 9.0, look.drawer.floor_row() - 1.0)
		var place: Vector2 = Vector2(lerpf(struck.x, down.x, share), 0.0)
		place.y = lerpf(struck.y, down.y, share * share) - sin(share * PI) * 5.0
		_nut.paint(look.drawer, look.inks, place)
