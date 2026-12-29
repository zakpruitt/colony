class_name CharmerMaw
extends RefCounted
## The Charmer's snake grown big where it lies on the hood: its neck arches from there to a head as
## big as a barrel, wherever that is, and whatever it has swallowed lies in it as a lump. Its tail
## hangs where it hung.
##
## Whoever shows it says how far it has grown, where its head is and which way that looks, has its
## body follow the figure ([method follow]) and lays it ([method lay], [method lay_head]).

## The bends of its neck between its head and the hood, how far its neck goes back and up from its
## head before it turns, and ahead and up from the hood, and how much more of it for each pixel
## between the two.
const BENDS: int = 12
const FROM_HEAD := Vector2(6, 6)
const FROM_HOOD := Vector2(4, 7)
const FOR_EACH := Vector2(0.18, 0.3)
## How thick it is each way at its head, as it lies on the hood and grown, and at the end of its
## tail.
const THICK := Vector2(1.0, 3.1)
const THIN: float = 0.6
## How far it has grown when its head is the middle one, and the big one.
const MIDDLE: float = 0.3
const BIG: float = 0.65

## How far it has grown, from 0 to 1.
var grown: float = 0.0
## Where its nape is and which way it looks, 1 to the right.
var head: Vector2 = Vector2.ZERO
var way: float = 1.0
## How long its body is, and how far from its head the hood ends and its tail hangs free.
var long: float = 0.0
var hangs: float = 0.0

## Its neck, from its head to where the tail hangs from, and its tail; how far from its head each
## point of the two is; and how thick it is there each way.
var _neck: PackedVector2Array = []
var _tail: PackedVector2Array = []
var _neck_gone: PackedFloat32Array = []
var _tail_gone: PackedFloat32Array = []
var _neck_thick: PackedFloat32Array = []
var _tail_thick: PackedFloat32Array = []


func _init() -> void:
	var points: int = BENDS + CharmerCompanion.OVER.size()
	_neck.resize(points)
	_neck_gone.resize(points)
	_neck_thick.resize(points)


## Has its body run from [member head] over the hood, where [param hood] takes a pixel of the
## figure's head, and on down from there as [param links], the tail's, hang.
func follow(hood: Transform2D, links: PackedVector2Array) -> void:
	var over: Array[Vector2] = CharmerCompanion.OVER
	var top: Vector2 = hood * over[-1]
	var far: float = head.distance_to(top)
	var back: Vector2 = Vector2(-way, 1.0) * (FROM_HEAD + Vector2(FOR_EACH.x * far, 0.0))
	var ahead: Vector2 = Vector2(way, 1.0) * (FROM_HOOD + Vector2(FOR_EACH.y * far, 0.0))
	for i: int in BENDS:
		_neck[i] = head.bezier_interpolate(
			head + back * Vector2(1.0, -1.0),
			top + ahead * Vector2(1.0, -1.0),
			top,
			float(i) / BENDS
		)
	for i: int in over.size():
		_neck[BENDS + i] = hood * over[over.size() - 1 - i]
	if _tail.size() != links.size():
		_tail.resize(links.size())
		_tail_gone.resize(links.size())
		_tail_thick.resize(links.size())
	for i: int in links.size():
		_tail[i] = _neck[_neck.size() - 1] + links[i] - links[0]
	hangs = _measure(_neck, _neck_gone, 0.0)
	long = _measure(_tail, _tail_gone, hangs)
	_thicken(_neck_gone, _neck_thick)
	_thicken(_tail_gone, _tail_thick)


## The place of its body [param along] pixels from its head.
func at(along: float) -> Vector2:
	if along <= hangs or _tail.is_empty():
		return _on(_neck, _neck_gone, along)
	return _on(_tail, _tail_gone, along)


## Which way its body goes there, away from its head.
func toward(along: float) -> Vector2:
	return (at(along + 3.0) - at(along - 3.0)).normalized()


## Lays its body in [param snake], its bands counted on from [param gone] pixels.
func lay(snake: CharmerSnake, gone: float = 0.0) -> void:
	gone = snake.lay_part(_neck, _neck_thick, _neck.size(), gone, snake.over)
	snake.lay_part(_tail, _tail_thick, _tail.size(), gone, snake.behind)


## Lays its head in [param ink] as [param snake] has it, [param open] of the way open.
func lay_head(snake: CharmerSnake, ink: CharmerInk, open: float) -> void:
	if grown < MIDDLE:
		snake.lay_head(ink, head, way, open > 0.5)
	elif grown < BIG:
		snake.lay_middle_head(ink, head, way, open)
	else:
		snake.lay_big_head(ink, head, way, open)


## Works out how far from its head each point of [param line] is, the first of them
## [param from] pixels; how far the last is.
static func _measure(line: PackedVector2Array, gone: PackedFloat32Array, from: float) -> float:
	for i: int in line.size():
		from += line[i - 1].distance_to(line[i]) if i > 0 else 0.0
		gone[i] = from
	return from


func _thicken(gone: PackedFloat32Array, radii: PackedFloat32Array) -> void:
	var most: float = lerpf(THICK.x, THICK.y, grown)
	for i: int in gone.size():
		radii[i] = lerpf(most, THIN, gone[i] / maxf(long, 1.0))


static func _on(line: PackedVector2Array, gone: PackedFloat32Array, along: float) -> Vector2:
	for i: int in range(1, line.size()):
		if along <= gone[i]:
			var stretch: float = maxf(gone[i] - gone[i - 1], 0.001)
			return line[i - 1].lerp(line[i], clampf((along - gone[i - 1]) / stretch, 0.0, 1.0))
	return line[line.size() - 1]
