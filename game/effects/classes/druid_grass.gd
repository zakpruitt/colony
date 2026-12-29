class_name DruidGrass
extends RefCounted
## The grass that comes up where the Druid's Great Stag has run: tufts along the floor, behind the
## figures, each up as soon as the stag has gone over it, or once whoever lies on it is up. They
## sway together, a light runs through them each time they mend, and at the end they sink back,
## those that came first the first.

## How far apart the tufts stand and how far one is off that at most, how high the tallest is, and
## how far each side of its middle a tuft reaches.
const APART: float = 8.0
## How far to each side one who lies on it keeps it down.
const UNDER_ONE: float = 16.0
const ASTRAY: float = 2.0
const TALL: int = 7
const HALF: int = 5
## How many kinds of tuft there are, and the blades of one.
const KINDS: int = 3
const BLADES: int = 5
## Seconds in which a tuft comes up and sinks back, and those from the first's sinking to the
## last's.
const GROWS: float = 0.2
const SINKS: float = 0.18
const GOES: float = 0.4
## The wind: how fast it sways them, in radians a second, and how much of that a pixel is.
const WIND: float = 3.4
const WAVES: float = 0.05
## The light that runs through them: pixels a second, and how much of the grass it is on.
const LIGHT_RUNS: float = 420.0
const LIGHT_WIDE: float = 14.0

## Each kind of tuft bent to the left, upright and bent to the right.
static var _tufts: Array[DruidStamp] = []

## Where each tuft stands, when the stag has been there (INF until it has), and from when on nobody
## lies on it.
var _at := PackedFloat32Array()
var _since := PackedFloat32Array()
var _free := PackedFloat32Array()


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if not _tufts.is_empty():
		return
	for kind: int in KINDS:
		for bent: int in [-1, 0, 1]:
			_tufts.append(_tuft(kind, bent))


## Grass from [param from] to [param to], none of it up yet, where the floor is earth.
func _init(look: DruidLook, from: float, to: float, salt: int) -> void:
	var count: int = floori(absf(to - from) / APART)
	for i: int in count:
		var x: float = lerpf(from, to, (i + 0.5) / count)
		_add(look, x + (DruidLook.chance(salt, i) - 0.5) * 2.0 * ASTRAY, INF)


func _add(look: DruidLook, x: float, since: float) -> void:
	if look.ground.has_earth(Vector2(x, look.drawer.floor_row() - 1.0)):
		_at.append(roundf(x))
		_since.append(since)
		_free.append(0.0)


## The stag has come as far as [param x], going [param way], at [param age].
func come_up_to(x: float, way: float, age: float) -> void:
	for i: int in _at.size():
		if _since[i] == INF and (x - _at[i]) * way >= 0.0:
			_since[i] = age


## There is a tuft up at [param x] by [param age], one of its own if none stands there.
func come_up_at(look: DruidLook, x: float, age: float) -> void:
	for i: int in _at.size():
		if absf(_at[i] - x) <= APART:
			_since[i] = minf(_since[i], age)
			return
	_add(look, x, age)


## One who lies at [param x] keeps it down there until [param until].
func keep_down(x: float, until: float) -> void:
	for i: int in _at.size():
		if absf(_at[i] - x) <= UNDER_ONE:
			_free[i] = until


## Paints it on [param canvas] at [param age], a light running through it since [param lit], and
## going from [param goes] on.
func paint(look: DruidLook, canvas: DrawerCanvas, age: float, lit: float, goes: float) -> void:
	var first: float = _at[0] if not _at.is_empty() else 0.0
	var front: float = (age - lit) * LIGHT_RUNS
	for i: int in _at.size():
		var since: float = maxf(_since[i], _free[i])
		if age < since:
			continue
		var up: float = DrawerMath.ease_out((age - since) / GROWS)
		var sinks: float = age - goes - GOES * i / _at.size()
		up *= 1.0 - clampf(sinks / SINKS, 0.0, 1.0)
		if up <= 0.05:
			continue
		var bent: int = 1 + roundi(sin(age * WIND - _at[i] * WAVES) * 1.2)
		var tuft: DruidStamp = _tufts[i % KINDS * 3 + clampi(bent, 0, 2)]
		var light: bool = absf(absf(_at[i] - first) - front) < LIGHT_WIDE
		var place := Vector2(_at[i], look.drawer.floor_row() - 1.0 + roundf((1.0 - up) * TALL))
		tuft.paint(canvas, look.bright if light else look.inks, place)


## The seconds after it begins to go until none is left.
static func lasts() -> float:
	return GOES + SINKS


## A tuft of [param kind] with its tips bent to the side [param bent], held by the middle of its
## foot: dark at the foot and bright at the tips, black round it.
static func _tuft(kind: int, bent: int) -> DruidStamp:
	var inked: Dictionary[Vector2i, String] = {}
	for blade: int in BLADES:
		var foot: float = (float(blade) / (BLADES - 1) - 0.5) * (HALF * 2 - 4)
		var tall: int = roundi(lerpf(TALL * 0.45, TALL, DruidLook.chance(kind + 40, blade)))
		var leans: float = foot * 0.35 + bent * tall * 0.22
		for y: int in tall:
			var share: float = float(y) / tall
			var x: int = roundi(foot + leans * share * share)
			inked[Vector2i(x, -y)] = "O" if y == tall - 1 else "o" if share > 0.5 else "m"
	var rows := PackedStringArray()
	for y: int in range(-TALL, 1):
		var row: String = ""
		for x: int in range(-HALF - 2, HALF + 3):
			var place := Vector2i(x, y)
			var beside: bool = inked.has(place + Vector2i.LEFT) or inked.has(place + Vector2i.RIGHT)
			row += inked.get(place, "#" if beside else ".")
		rows.append(row)
	return DruidStamp.new(rows, Vector2i(HALF + 2, TALL))
