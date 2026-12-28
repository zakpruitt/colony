class_name DruidDeer
extends RefCounted
## The deer of light that the Druid's Great Stag calls: the stag at a gallop with its head up or
## lowered to charge, the stag as it rears, and a hind of half its size. Every frame is worked out
## once from a skeleton that looks right ([class Sketch]): its body and near legs dark with lit
## edges, its far legs dim behind them, its antlers in single lines.

## The frames in one round of the gallop, the pixels the stag covers in it, and how high it springs
## off the floor in each.
const FRAMES: int = 6
const STRIDE: float = 48.0
const SPRINGS: Array[int] = [0, 1, 3, 2, 0, 2]
## How large a hind is beside the stag.
const HIND: float = 0.56
## From the stag's middle: how far its nose is ahead and its tail behind, how far ahead its lowered
## antlers are at their middle, how high its raised ones reach, and how high as it rears.
const NOSE: float = 24.0
const TAIL: float = 18.0
const HORNS: float = 29.0
const TALL: float = 56.0
const REARS_TALL: float = 62.0

## Its bones, each a chain of joints (x and y, up from the floor) and how thick it is there.
const TORSO: Array[Vector3] = [
	Vector3(-10.2, 20.6, 4.9), Vector3(-2.5, 21.0, 3.7), Vector3(7.0, 20.2, 5.5)
]
const SCUT: Array[Vector3] = [Vector3(-14.6, 23.4, 1.5), Vector3(-17.4, 26.6, 0.6)]
const RAISED: Array[Array] = [
	[Vector3(7.5, 21.6, 5.0), Vector3(12.6, 27.0, 3.5), Vector3(15.8, 32.6, 2.5)],
	[Vector3(16.0, 33.0, 2.7), Vector3(23.0, 30.2, 1.2)],
	[Vector3(14.4, 34.6, 0.9), Vector3(10.0, 35.4, 0.5)],
	[Vector3(14.4, 25.4, 2.0), Vector3(14.6, 21.6, 0.6)],
]
const LOWERED: Array[Array] = [
	[Vector3(7.5, 21.6, 4.9), Vector3(14.2, 23.4, 3.3), Vector3(19.0, 22.2, 2.4)],
	[Vector3(19.6, 22.0, 2.6), Vector3(23.6, 15.6, 1.2)],
	[Vector3(17.6, 24.4, 0.9), Vector3(13.8, 27.4, 0.5)],
	[Vector3(12.0, 19.4, 2.2), Vector3(14.5, 16.6, 0.6)],
]
## Its antlers, the near one and the far one, each a beam and its tines; its eyes; and the strokes
## of its haunch and its shoulder.
const RAISED_NEAR: Array[Array] = [
	[
		Vector2(16.0, 35.0),
		Vector2(13.5, 38.0),
		Vector2(11.5, 42.0),
		Vector2(12.0, 46.0),
		Vector2(14.0, 50.0)
	],
	[Vector2(12.6, 39.6), Vector2(8.6, 42.0), Vector2(7.5, 45.0)],
	[Vector2(11.6, 43.6), Vector2(8.6, 47.0), Vector2(8.6, 49.0)],
	[Vector2(14.6, 36.6), Vector2(19.0, 38.6), Vector2(20.0, 41.0)],
]
const RAISED_FAR: Array[Array] = [
	[
		Vector2(18.0, 35.5),
		Vector2(21.0, 38.4),
		Vector2(25.0, 41.0),
		Vector2(26.6, 45.0),
		Vector2(25.6, 49.0)
	],
	[Vector2(22.4, 39.4), Vector2(22.0, 43.6), Vector2(20.0, 46.6)],
	[Vector2(26.0, 43.0), Vector2(30.0, 45.6), Vector2(30.6, 48.0)],
	[Vector2(19.4, 36.6), Vector2(24.6, 36.6), Vector2(27.0, 38.4)],
]
const LOWERED_NEAR: Array[Array] = [
	[
		Vector2(20.6, 24.0),
		Vector2(24.6, 26.6),
		Vector2(29.6, 27.4),
		Vector2(33.6, 30.0),
		Vector2(36.0, 34.0)
	],
	[Vector2(25.6, 26.8), Vector2(27.6, 31.0), Vector2(27.0, 34.0)],
	[Vector2(30.4, 27.8), Vector2(33.0, 26.6), Vector2(37.6, 28.4)],
	[Vector2(22.0, 24.6), Vector2(26.0, 23.0), Vector2(28.6, 24.0)],
]
const LOWERED_FAR: Array[Array] = [
	[
		Vector2(21.6, 22.0),
		Vector2(27.0, 20.6),
		Vector2(32.6, 21.6),
		Vector2(37.0, 20.6),
		Vector2(40.0, 23.0)
	],
	[Vector2(28.6, 21.0), Vector2(31.6, 17.6), Vector2(34.6, 17.6)],
	[Vector2(33.6, 21.6), Vector2(37.0, 24.6), Vector2(38.0, 27.0)],
]
const RAISED_EYE := Vector2(17.6, 33.0)
const LOWERED_EYE := Vector2(20.8, 20.6)
const STROKES: Array[Array] = [
	[Vector2(4.6, 24.0), Vector2(4.0, 20.5), Vector2(6.4, 16.8)],
	[Vector2(-6.0, 23.5), Vector2(-5.0, 19.5), Vector2(-8.0, 15.6)],
]
## Where its legs hang from it, the lengths and thickness of their two bones, how far ahead of that
## a foot comes down and how far behind it leaves the floor, how high it is lifted between, and the
## share of a round it is down for. The far leg of a pair is so much of a round before the near one.
const SHOULDER := Vector2(8.0, 17.0)
const HIP := Vector2(-10.0, 18.5)
const FORELEG := Vector2(8.4, 8.8)
const HIND_LEG := Vector2(9.2, 9.6)
const FORE_THICK := Vector3(2.7, 1.05, 0.6)
const HIND_THICK := Vector3(3.3, 1.2, 0.6)
const FORE_STEP := Vector3(13.0, 8.5, 9.0)
const HIND_STEP := Vector3(12.0, 11.5, 7.0)
const IS_DOWN: float = 0.3
const PAIR: float = 0.1
## Its body rocks so far over a round, in radians, and rears so far about its hips.
const ROCKS: float = 0.14
const REARS: float = 0.42

static var _raised: Array[DruidStamp] = []
static var _lowered: Array[DruidStamp] = []
static var _hinds: Array[DruidStamp] = []
static var _rearing: DruidStamp


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _rearing != null:
		return
	for i: int in FRAMES:
		var into: float = float(i) / FRAMES
		_raised.append(_galloping(into, false, 1.0))
		_lowered.append(_galloping(into, true, 1.0))
		_hinds.append(_galloping(into, false, HIND))
	_rearing = _rears()


## The stag's frame, or with [param low] the one with its antlers lowered, [param gone] pixels into
## its run.
static func stag(gone: float, low: bool) -> DruidStamp:
	return (_lowered if low else _raised)[_frame(gone, 1.0)]


static func hind(gone: float) -> DruidStamp:
	return _hinds[_frame(gone, HIND)]


static func rearing() -> DruidStamp:
	return _rearing


## How far the stag, or one [param size] times it, is off the floor so far into its run.
static func springs(gone: float, size: float = 1.0) -> float:
	return roundf(SPRINGS[_frame(gone, size)] * size)


static func _frame(gone: float, size: float) -> int:
	return posmod(floori(gone / (STRIDE * size) * FRAMES), FRAMES)


# --- The skeleton -------------------------------------------------------------


## A deer as it is worked out: whole pixels, x ahead of its middle and y up from the floor.
class Sketch:
	extends RefCounted
	const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	## No bone is drawn thinner than this each way.
	const THINNEST: float = 0.55
	## How large it is, and what its body is turned by about which point.
	var size: float = 1.0
	var turned: float = 0.0
	var about: Vector2 = Vector2.ZERO
	## Its body and near legs, its far legs, and the lines over them with the ink of each.
	var near: Dictionary[Vector2i, bool] = {}
	var far: Dictionary[Vector2i, bool] = {}
	var lines: Dictionary[Vector2i, String] = {}

	## Where [param place] of its body is, turned as that is.
	func at(place: Vector2) -> Vector2:
		return about + (place - about).rotated(turned)

	## One bone from [param from] to [param to], as thick at each end as [param thick] says.
	func bone(from: Vector2, to: Vector2, thick: Vector2, into: Dictionary[Vector2i, bool]) -> void:
		var a: Vector2 = from * size
		var along: Vector2 = to * size - a
		var wide: Vector2 = (thick * size).max(Vector2(THINNEST, THINNEST))
		var box: Rect2 = Rect2(a, Vector2.ZERO).expand(a + along).grow(maxf(wide.x, wide.y))
		var long: float = maxf(along.length_squared(), 0.001)
		for y: int in range(floori(box.position.y), ceili(box.end.y) + 1):
			for x: int in range(floori(box.position.x), ceili(box.end.x) + 1):
				var off: Vector2 = Vector2(x, y + 0.5) - a
				var share: float = clampf(off.dot(along) / long, 0.0, 1.0)
				if off.distance_to(along * share) <= lerpf(wide.x, wide.y, share):
					into[Vector2i(x, y)] = true

	## A chain of bones of its body.
	func chain(joints: Array) -> void:
		for i: int in joints.size() - 1:
			var a: Vector3 = joints[i]
			var b: Vector3 = joints[i + 1]
			bone(at(Vector2(a.x, a.y)), at(Vector2(b.x, b.y)), Vector2(a.z, b.z), near)

	## A leg from [param top] whose foot is at [param foot], its joint bent forward with
	## [param bend] 1 and back with -1.
	func leg(
		top: Vector2,
		foot: Vector2,
		bones: Vector2,
		thick: Vector3,
		bend: float,
		into: Dictionary[Vector2i, bool]
	) -> void:
		var way: Vector2 = foot - top
		var long: float = minf(way.length(), bones.x + bones.y - 0.05)
		var bent: float = bones.x * bones.x + long * long - bones.y * bones.y
		var angle: float = acos(clampf(bent / (2.0 * bones.x * long), -1.0, 1.0))
		var joint: Vector2 = top + way.normalized().rotated(bend * angle) * bones.x
		bone(top, joint, Vector2(thick.x, thick.y), into)
		bone(joint, top + way.normalized() * long, Vector2(thick.y * 0.9, thick.z), into)

	## A line one pixel wide through [param places] of its body in [param ink], its last pixel in
	## [param tip].
	func stroke(places: Array, ink: String, tip: String) -> void:
		var last := Vector2i.ZERO
		for i: int in places.size() - 1:
			var from: Vector2 = places[i]
			var to: Vector2 = places[i + 1]
			var a: Vector2 = at(from) * size
			var b: Vector2 = at(to) * size
			var steps: int = maxi(ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))), 1)
			for step: int in steps + 1:
				last = Vector2i(a.lerp(b, float(step) / steps).round())
				lines[last] = ink
		lines[last] = tip

	## Its picture, black round it, held by the pixel of the floor under its middle.
	func picture() -> DruidStamp:
		var inked: Dictionary[Vector2i, String] = {}
		for place: Vector2i in far:
			inked[place] = "m"
		for place: Vector2i in near:
			inked[place] = _of_body(place)
		for place: Vector2i in lines:
			if lines[place] != "m" or near.has(place):
				inked[place] = lines[place]
		var box := Rect2i(Vector2i.ZERO, Vector2i.ONE)
		for place: Vector2i in inked.keys():
			for side: Vector2i in SIDES:
				if not inked.has(place + side):
					inked[place + side] = "#"
			box = box.merge(Rect2i(place - Vector2i.ONE, Vector2i(3, 3)))
		var rows := PackedStringArray()
		for y: int in range(box.end.y - 1, -1, -1):
			var row: String = ""
			for x: int in range(box.position.x, box.end.x):
				row += inked.get(Vector2i(x, y), ".")
			rows.append(row)
		return DruidStamp.new(rows, Vector2i(-box.position.x, rows.size() - 1))

	## The ink of a pixel of its body: its edges are lit, and it is dark inside.
	func _of_body(place: Vector2i) -> String:
		for side: Vector2i in SIDES:
			if not near.has(place + side):
				return "o"
		return "#"


## One frame of a gallop, [param when] (0 to 1) of a round into it.
static func _galloping(when: float, low: bool, size: float) -> DruidStamp:
	var drawn := Sketch.new()
	drawn.size = size
	drawn.about = Vector2(0.0, 20.0)
	drawn.turned = ROCKS * sin(TAU * (when + 0.02))
	for far: bool in [true, false]:
		var before: float = PAIR if far else 0.0
		var into: Dictionary[Vector2i, bool] = drawn.far if far else drawn.near
		var top: Vector2 = drawn.at(SHOULDER)
		var foot: Vector2 = _foot(when + 0.5 + before, FORE_STEP)
		drawn.leg(top, foot + Vector2(top.x, 0.7), FORELEG, FORE_THICK, 1.0, into)
		top = drawn.at(HIP)
		foot = _foot(when + before, HIND_STEP)
		drawn.leg(top, foot + Vector2(top.x, 0.7), HIND_LEG, HIND_THICK, -1.0, into)
	_add_body(drawn, low, size >= 1.0)
	return drawn.picture()


## Where a foot is, [param when] of a round into its step, from the floor under where its leg hangs.
static func _foot(when: float, step: Vector3) -> Vector2:
	var share: float = fposmod(when, 1.0)
	if share < IS_DOWN:
		return Vector2(lerpf(step.x, -step.y, share / IS_DOWN), 0.0)
	share = (share - IS_DOWN) / (1.0 - IS_DOWN)
	var ahead: float = lerpf(-step.y, step.x, 0.5 - 0.5 * cos(PI * share))
	return Vector2(ahead, pow(sin(PI * share), 0.8) * step.z)


## The stag on its hind legs.
static func _rears() -> DruidStamp:
	var drawn := Sketch.new()
	drawn.about = Vector2(HIP.x, HIP.y - 1.5)
	drawn.turned = REARS
	for far: bool in [true, false]:
		var back: float = 1.0 if far else 0.0
		var into: Dictionary[Vector2i, bool] = drawn.far if far else drawn.near
		var top: Vector2 = drawn.at(SHOULDER)
		var foot: Vector2 = top + Vector2(6.0 - 5.0 * back, -8.0 - 3.0 * back)
		drawn.leg(top, foot, FORELEG, FORE_THICK, 1.0, into)
		top = drawn.at(HIP)
		foot = Vector2(top.x + 3.0 - 6.0 * back, 0.7)
		drawn.leg(top, foot, HIND_LEG, HIND_THICK, -1.0, into)
	_add_body(drawn, false, true)
	return drawn.picture()


static func _add_body(drawn: Sketch, low: bool, antlers: bool) -> void:
	drawn.chain(TORSO)
	drawn.chain(SCUT)
	for joints: Array in LOWERED if low else RAISED:
		drawn.chain(joints)
	if antlers:
		for tine: Array in LOWERED_FAR if low else RAISED_FAR:
			drawn.stroke(tine, "o", "o")
		for tine: Array in LOWERED_NEAR if low else RAISED_NEAR:
			drawn.stroke(tine, "O", "W")
	for stroke: Array in STROKES:
		drawn.stroke(stroke, "m", "m")
	var eye: Vector2 = LOWERED_EYE if low else RAISED_EYE
	drawn.stroke([eye, eye], "W", "W")
