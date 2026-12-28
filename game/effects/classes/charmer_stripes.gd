class_name CharmerStripes
extends RefCounted
## Light on the stripes of the Charmer's scarf, where it lies on the hood and hangs behind: one that
## runs from its head to the end of its tail, or the other way, lights each stripe as it comes by
## ([method lay]), and it stays lit.

## How far behind the light a stripe is white.
const WHITE: float = 5.0

## Its pixels, as [PixelTube] walks a line; how many there are.
var _walked: PackedVector2Array = []
var _count: int = 0


func _init() -> void:
	_walked.resize(CharmerCompanion.NECK_PIXELS + CharmerCompanion.TAIL_PIXELS)


## How far it is along the scarf of [param companion] from its head to the end of its tail.
static func length_of(companion: CharmerCompanion) -> float:
	var line: PackedVector2Array = companion.links()
	var long: float = 0.0
	for i: int in range(1, line.size()):
		long += line[i - 1].distance_to(line[i])
	return long + CharmerCompanion.NECK_PIXELS


## Lights the stripes of [param companion] that a light [param out] pixels from its head has just
## come by, those on the hood in [param over] through [param hood], what takes a pixel of the head
## to the world, and those behind in [param behind], lit in [param worn]'s colours. The light runs
## to the tail for a [param way] of 1, to the head for -1.
func lay(
	companion: CharmerCompanion,
	hood: Transform2D,
	out: float,
	way: float,
	worn: DeepglowTone,
	over: PixelInk,
	behind: PixelInk
) -> void:
	_count = 0
	for point: Vector2 in CharmerCompanion.OVER:
		_walk_to(point)
	_walk_to(companion.at + CharmerCompanion.NAPE)
	_walk_to(companion.at)
	var neck: int = _count
	for i: int in neck:
		if posmod(-i - companion.neck.step, PixelTube.EVERY) < PixelTube.LIT:
			_light(over, (hood * _walked[i]).round(), (out - (neck - 1 - i)) * way, worn)
	_count = 0
	for link: Vector2 in companion.links():
		_walk_to(link)
	for i: int in _count:
		if posmod(i - companion.tail.step, PixelTube.EVERY) < PixelTube.LIT:
			_light(behind, _walked[i], (out - neck - i) * way, worn)


## Walks on in whole pixels to [param point].
func _walk_to(point: Vector2) -> void:
	var to: Vector2 = point.floor()
	if _count == 0:
		_walked[0] = to
		_count = 1
		return
	var from: Vector2 = _walked[_count - 1]
	var way: Vector2 = to - from
	var steps: int = int(maxf(absf(way.x), absf(way.y)))
	for step: int in range(1, steps + 1):
		if _count == _walked.size():
			return
		_walked[_count] = (from + way * (float(step) / steps)).round()
		_count += 1


## The pixel [param at] of a stripe that the light is [param past] pixels past.
func _light(ink: PixelInk, at: Vector2, past: float, worn: DeepglowTone) -> void:
	if past < 0.0:
		return
	var colour: Color = Color.WHITE if past < WHITE else worn.hot
	ink.run(at + Vector2.LEFT, 3, colour)
	ink.put(at + Vector2.UP, colour)
	ink.put(at + Vector2.DOWN, colour)
