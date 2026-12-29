class_name DruidBark
extends RefCounted
## A coat of bark that the Druid's Barkskin has grown on somebody: plates that close round it from
## the feet up ([constant CLOSES]), open at its back, or one alone in front of it. A plate is
## several layers thick. Each blow knocks a chip off the one it strikes ([method strike]), and once
## the shield is used up the last layer is left ([method wear_thin]). In the end the plates fly
## apart ([method burst]) or fall to pieces ([method crumble]).
##
## It holds what has become of it, by the age of its act; whoever keeps it says where its bearer's
## middle is ([member at]) and paints it ([method paint]).

## The plates: the degrees at which the first of them and each next one stands, clockwise from
## straight ahead, half of what each covers, and how far the hollow in them reaches.
const PLATES: int = 6
const FIRST: float = -125.0
const NEXT: float = 50.0
const COVERS: float = 21.5
const HOLLOW := Vector2(8.0, 12.0)
## How many layers a thick plate has, a thin one, and the last that is left of either.
const THICK: int = 5
const THIN: int = 3
const LAST: int = 1
## The plate that is alone where there is one, and those that a blow from ahead and one from behind
## strikes, in turn.
const ALONE: int = 2
const AHEAD: Array[int] = [2, 3, 1]
const BEHIND: Array[int] = [0, 5]
## The seconds a plate takes to come, over how many pixels, those between one closing and the next,
## and for how long each is white as it does, and all of them are once the last has.
const COMES: float = 0.26
const FROM: float = 20.0
const CLOSES: float = 0.07
const SNAPS: float = 0.07
## How long a plate that was struck is white, and the coat a pixel off its place.
const STRUCK: float = 0.09
## The seconds in which it flies apart and falls to pieces, and how far it flies.
const BURSTS: float = 0.4
const CRUMBLES: float = 0.35
const BURSTS_FAR: float = 20.0
## A twig that shoots from the wood, and the leaf that sits on a thin plate: which plates have one
## of a thick coat, and how long after it has closed they come.
const TWIG: Array[String] = ["..OO", ".oO.", "mo..", "m..."]
const LEAF: Array[String] = [".OO", "OoO", "mo."]
const SHOOTS: Array[int] = [1, 3, 5]
const SHOOTS_AFTER: float = 0.2

## Each plate with one layer, two and so on.
static var _plates: Array[Array] = []
## Which way each lies from the middle, and how many close before it.
static var _ways := PackedVector2Array()
static var _turns := PackedInt32Array()
static var _twig: DruidStamp
static var _leaf: DruidStamp
static var _chips: DruidLeaves

## Who wears it, where its middle is, and the act's age at which its first plate closes.
var bearer: int = -1
var at: Vector2 = Vector2.ZERO
var closes: float = 0.0
## Whether it is one plate, and whether its plates are thin and have leaves on them.
var is_one: bool = false
var is_thin: bool = false
var salt: int = 0
## When it flies apart, and when it falls to pieces.
var bursts: float = INF
var crumbles: float = INF

## The layers left on each plate; the plate struck last, when, and from which side.
var _layers := PackedInt32Array()
var _struck: int = -1
var _struck_at: float = -INF
var _struck_from: int = 1
var _blows: int = 0
## What has been knocked off it: from where, when and to which side.
var _off := PackedVector3Array()
var _off_to := PackedInt32Array()


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if not _plates.is_empty():
		return
	var by_height: Array[int] = []
	for i: int in PLATES:
		_ways.append(Vector2.from_angle(deg_to_rad(FIRST + NEXT * i)))
		_plates.append(_plates_at(FIRST + NEXT * i))
		by_height.append(i)
	by_height.sort_custom(func(a: int, b: int) -> bool: return _ways[a].y > _ways[b].y)
	_turns.resize(PLATES)
	for turn: int in PLATES:
		_turns[by_height[turn]] = turn
	_twig = DruidStamp.new(PackedStringArray(TWIG), Vector2i(0, 3))
	_leaf = DruidStamp.new(PackedStringArray(LEAF), Vector2i(0, 2))
	_chips = DruidLeaves.new(DruidLeaves.CHIP, 2, 19.0, 13.0, 1.0, 36.0)


## A coat for fighter [param on], thin with [param thin], or [param one] plate alone, whose first
## plate closes at [param age].
func _init(on: int, age: float, thin: bool = false, one: bool = false) -> void:
	bearer = on
	closes = age
	is_thin = thin
	is_one = one
	for i: int in PLATES:
		_layers.append(THIN if thin or one else THICK)


# --- What becomes of it ---------------------------------------------------------


## A blow from its bearer's [param ahead] side (else from behind it) lands on it at [param age]: the
## plate there loses a layer, as a chip.
func strike(age: float, ahead: bool) -> void:
	var side: Array[int] = AHEAD if ahead and not is_one else BEHIND
	var plate: int = ALONE if is_one else side[_blows % side.size()]
	_blows += 1
	_struck = plate
	_struck_at = age
	_struck_from = 1 if ahead else -1
	_layers[plate] = maxi(_layers[plate] - 1, LAST + 1)
	_knock_off(plate, age)


## Its shield is used up at [param age]: all but the last layer comes off.
func wear_thin(age: float) -> void:
	for i: int in PLATES:
		if _layers[i] > LAST and has_plate(i):
			_layers[i] = LAST
			if i % 2 == ALONE % 2:
				_knock_off(i, age)


## True once its shield is used up.
func is_worn() -> bool:
	return _layers[ALONE] == LAST


## It flies apart at [param age], if it has not already.
func burst(age: float) -> void:
	if bursts < INF or crumbles < INF:
		return
	bursts = age
	for i: int in PLATES:
		_knock_off(i, age)


## It falls to pieces at [param age], if it has not flown apart.
func crumble(age: float) -> void:
	if bursts == INF:
		crumbles = minf(crumbles, age)


func has_plate(i: int) -> bool:
	return not is_one or i == ALONE


## True once nothing of it is left at [param age].
func is_gone(age: float) -> bool:
	return age >= bursts + BURSTS or age >= crumbles + CRUMBLES


func _knock_off(plate: int, age: float) -> void:
	_off.append(Vector3(_ways[plate].x, _ways[plate].y, age))
	_off_to.append(1 if _ways[plate].x > 0.0 else -1)


# --- How it looks -----------------------------------------------------------------


## Paints it for [param look] at [param age], its open side to the right with [param left].
func paint(look: DruidLook, age: float, left: bool) -> void:
	var side: int = -1 if left else 1
	for i: int in _off.size():
		var off: Vector3 = _off[i]
		var from: Vector2 = at + Vector2(off.x * side, off.y) * (HOLLOW + Vector2(3.0, 3.0))
		_chips.paint(look.drawer, look.inks, from, age - off.z, salt + i, _off_to[i] * side)
	if is_gone(age):
		return
	var jolt := Vector2.ZERO
	if age - _struck_at < STRUCK:
		jolt.x = -side * _struck_from
	for i: int in PLATES:
		if has_plate(i):
			_paint_plate(look, i, age, left, jolt)


func _paint_plate(look: DruidLook, i: int, age: float, left: bool, jolt: Vector2) -> void:
	var turn: int = 0 if is_one else _turns[i]
	var since: float = age - closes - turn * CLOSES
	if since < -COMES:
		return
	var out: float = 0.0
	var there: float = 1.0
	var fell: float = 0.0
	if since < 0.0:
		out = FROM * pow(-since / COMES, 1.5)
		there = 1.0 + since / COMES * 0.7
	if age >= bursts:
		out = BURSTS_FAR * DrawerMath.ease_out((age - bursts) / BURSTS)
		there = 1.0 - (age - bursts) / BURSTS
	elif age >= crumbles:
		var share: float = (age - crumbles) / CRUMBLES
		there = 1.0 - share
		fell = 14.0 * share * share
	var locked: float = age - closes - (PLATES - 1 if not is_one else 0) * CLOSES - SNAPS
	var white: bool = (since >= 0.0 and since < SNAPS) or (locked >= 0.0 and locked < SNAPS)
	white = white or (i == _struck and age - _struck_at < STRUCK)
	white = white or (age >= bursts and age - bursts < SNAPS)
	var way := Vector2(-_ways[i].x if left else _ways[i].x, _ways[i].y)
	var place: Vector2 = at + way * out + Vector2(0.0, fell) + jolt
	var inks: PackedColorArray = look.lit if white else look.inks
	(_plates[i][_layers[i] - 1] as DruidStamp).paint(look.drawer, inks, place, left, there)
	if _layers[i] > LAST and since >= SHOOTS_AFTER and there > 0.5 and (is_thin or i in SHOOTS):
		var tip: Vector2 = place + way * (HOLLOW + Vector2.ONE * (_layers[i] - 0.5))
		(_leaf if is_thin else _twig).paint(look.drawer, look.inks, tip, way.x < 0.0)


# --- Its pictures -----------------------------------------------------------------


## The plate whose middle stands at [param degrees] about the coat's middle, with one layer, two and
## so on: a dark slab with a bright edge outside and a grain that runs along it. Its outer layers
## are shorter.
static func _plates_at(degrees: float) -> Array[DruidStamp]:
	var inked: Array[Dictionary] = []
	for layers: int in THICK:
		inked.append({} as Dictionary[Vector2i, String])
	var reach := Vector2i(HOLLOW) + Vector2i.ONE * THICK
	for y: int in range(-reach.y, reach.y + 1):
		for x: int in range(-reach.x, reach.x + 1):
			var turned: Vector2 = Vector2(x, y) / HOLLOW
			var off: float = wrapf(rad_to_deg(turned.angle()) - degrees, -180.0, 180.0)
			if absf(off) > COVERS or turned.length_squared() < 1.0:
				continue
			var rim: float = (turned.normalized() * HOLLOW).length()
			var depth: float = (turned.length() - 1.0) * rim
			if absf(off) > COVERS - 2.0 * maxf(depth - 2.0, 0.0):
				continue
			for layers: int in range(floori(depth) + 1, THICK + 1):
				inked[layers - 1][Vector2i(x, y)] = _bark_at(off, depth, layers)
	var stamps: Array[DruidStamp] = []
	for each: Dictionary[Vector2i, String] in inked:
		stamps.append(DruidStamp.of(each))
	return stamps


## The ink of a plate [param layers] thick, [param off] degrees from its middle and
## [param depth] pixels from its hollow.
static func _bark_at(off: float, depth: float, layers: int) -> String:
	if depth >= layers - 1.0:
		return "O" if absf(off - 6.0) < 5.0 and layers > LAST else "o"
	var grain: int = layers - 1 - int(depth)
	return "m" if grain % 2 == 0 and depth >= 1.0 and absf(off + 9.0 * (grain - 3)) > 3.0 else "#"
