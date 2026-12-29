class_name CharmerBumps
extends RefCounted
## Who of a row of enemies knocks into whom in a dance: each and the next one to it, or, for one
## with nobody in its reach, nobody: it falls over its own feet. Worked out once, before they come
## together ([method come]); at the knock they are thrown apart again ([method recoil]). A guardian
## stays where it is and shudders.

## How far one goes at the most to meet another, in pixels: two with more than twice that between
## them do not.
const GOES: float = 9.0
## How far they lean toward each other, in radians, and away again; how far they are thrown back,
## how high, and in how many seconds they are themselves again.
const LEANS: float = 0.2
const TIPS: float = 0.4
const BACK: float = 6.0
const HOPS: float = 4.0
const RECOILS: float = 0.32
## One alone: in how many seconds it falls on its back, for how many it lies, and in how many it
## gets up; and how far over it goes.
const FALLS: float = 0.14
const LIES: float = 0.36
const RISES: float = 0.14
const OVER: float = 1.45
## Seconds a guardian shudders for, and how far.
const SHUDDERS: float = 0.25
const SHUDDER: float = 1.0
## Seconds the star of a knock is seen for, how long its rays are, how far over their middles it
## is, and where the one is that shows who trips: ahead of its middle and under it.
const STARS: float = 0.2
const RAY: float = 5.0
const KNOCKS_UP: float = 2.0
const TRIPPED := Vector2(5.0, 3.0)

## Who they are; on which side of each the one it meets is, 1 for the right, 0 for one alone; how
## far it goes for it; how far from its middle a knock of its is, on that side, 0 for one that its
## partner has; and where the star of that is, found as long as it stands.
var ids := PackedInt32Array()
var sides := PackedFloat32Array()
var goes := PackedFloat32Array()
var knocks := PackedFloat32Array()
var stars := PackedVector2Array()

var _look: CharmerLook


## Works out who of [param among] meets whom as they stand now.
func _init(look: CharmerLook, among: PackedInt32Array) -> void:
	_look = look
	var row: Array[int] = []
	for id: int in among:
		if look.drawer.standing(id):
			row.append(id)
	row.sort_custom(func(a: int, b: int) -> bool: return _x_of(a) < _x_of(b))
	var is_met: bool = false  # by the one before it
	for i: int in row.size():
		var half: float = _half_of(row[i])
		var before: float = _between(row[i - 1], row[i]) if i > 0 else INF
		var after: float = _between(row[i], row[i + 1]) if i + 1 < row.size() else INF
		if is_met:
			_add(row[i], -1.0, maxf(before / 2.0, 1.0), 0.0)
		elif after <= 2.0 * GOES:
			_add(row[i], 1.0, maxf(after / 2.0, 1.0), half)
		elif i > 0 and before + goes[i - 1] <= 2.0 * GOES:  # that one meets another
			_add(row[i], -1.0, before + goes[i - 1], half)
		else:
			_add(row[i], 0.0, 0.0, 0.0)
		is_met = sides[i] > 0.0


## Seconds after the knock in which the last of them is itself again.
func lasts() -> float:
	return FALLS + LIES + RISES if sides.has(0.0) else RECOILS


## Has them come together, [param share] of the way, from 0 to 1.
func come(share: float) -> void:
	for i: int in ids.size():
		_see(i)
		if sides[i] != 0.0 and _look.drawer.standing(ids[i]) and not _is_heavy(ids[i]):
			var by := Vector2(sides[i] * goes[i] * share, 0.0)
			_move(ids[i], by, sides[i] * LEANS * share)


## Finds where the star of the [param index]th is while that one stands.
func _see(index: int) -> void:
	var id: int = ids[index]
	if not _look.drawer.standing(id):
		return
	var off := Vector2(sides[index] * knocks[index], -KNOCKS_UP)
	if sides[index] == 0.0:
		off = TRIPPED * Vector2(_look.drawer.world().character(id).seat.facing, 1.0)
	stars[index] = _look.seen_middle(id) + off


## They are thrown apart, [param since] seconds after the knock, and whoever is alone falls.
func recoil(since: float) -> void:
	for i: int in ids.size():
		if not _look.drawer.standing(ids[i]):
			continue
		if _is_heavy(ids[i]):
			if since < SHUDDERS:
				var by := Vector2(SHUDDER if int(since * 30.0) % 2 == 0 else -SHUDDER, 0.0)
				_move(ids[i], by, 0.0)
		elif sides[i] == 0.0:
			var over: float = clampf(since / FALLS, 0.0, 1.0)
			over -= clampf((since - FALLS - LIES) / RISES, 0.0, 1.0)
			if over > 0.0:
				var up: float = HOPS * sin(PI * minf(since / FALLS, 1.0))
				var loans: SpriteLoans = _look.drawer.world().character(ids[i]).loans
				loans.move_figure(Vector2(0.0, -up).round(), OVER * over)
		elif since < RECOILS:
			var share: float = since / RECOILS
			var thrown: float = sin(PI * share)
			var off: float = sides[i] * (goes[i] * (1.0 - share) - BACK * thrown)
			_move(ids[i], Vector2(off, -HOPS * thrown), -sides[i] * TIPS * thrown)


## Draws the stars where they knocked, [param since] seconds ago, whether that felled them or not.
func draw_stars(since: float) -> void:
	if since >= STARS:
		return
	for i: int in ids.size():
		_see(i)
		if sides[i] == 0.0 or knocks[i] != 0.0:
			_star(stars[i].round(), since / STARS)


func _star(at: Vector2, share: float) -> void:
	var near: float = roundf(RAY * share)
	var far: float = roundf(RAY * minf(share * 2.0 + 0.4, 1.0))
	var colour: Color = Color.WHITE if share < 0.5 else _look.tone().hot
	for i: int in 8:
		var way := Vector2.from_angle(i * PI / 4.0)
		var long: float = 1.0 if i % 2 == 0 else 0.6
		_look.drawer.line(at + way * near * long, at + way * far * long, colour)


## Draws fighter [param id] [param by] pixels from its place, leaning [param lean] radians to the
## right.
func _move(id: int, by: Vector2, lean: float) -> void:
	var sprite: CharacterSprite = _look.drawer.world().character(id)
	sprite.loans.move_figure(by.round(), -lean * sprite.seat.facing)


func _add(id: int, side: float, far: float, knock: float) -> void:
	ids.append(id)
	sides.append(side)
	goes.append(far)
	knocks.append(knock)
	stars.append(Vector2.ZERO)
	_see(ids.size() - 1)


## How many pixels there are from the body of [param left] to that of [param right].
func _between(left: int, right: int) -> float:
	return maxf(_x_of(right) - _x_of(left) - _half_of(left) - _half_of(right), 0.0)


func _is_heavy(id: int) -> bool:
	return _look.drawer.world().guardians.has(id)


func _x_of(id: int) -> float:
	return _look.drawer.world().character(id).position.x


func _half_of(id: int) -> float:
	return _look.drawer.faces.body_of(id).size.x / 2.0
