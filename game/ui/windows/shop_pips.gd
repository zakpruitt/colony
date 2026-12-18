class_name ShopPips
extends Control
## An upgrade's ranks under its name on its Camp row: one line [constant HEIGHT] pixels tall
## across the row's text column, [code]soft[/code] for the ranks held on [code]mid[/code] for
## the rest, with a three-pixel [code]fill[/code] notch after every fifth rank so the ranks can be
## counted at a glance. A rank bought sends one glint across the ranks held ([method glint]), the
## band a bar's glint is ([constant UiBar.GLINT_WIDE] pixels of [code]white[/code] at
## [constant UiBar.GLINT_SHARE] over the fill, crossing in [constant UiBar.GLINT_SECONDS]).
##
## Its width is what its row gives it. It is drawn again only when its ranks change and while a
## glint crosses it.

## The line's height in UI pixels.
const HEIGHT: int = 4

## What the last draw painted, in order (the track, the ranks held, the glint while one crosses,
## then the notches), and each one's colour. Tests read them.
var drawn_boxes: Array[Rect2] = []
var drawn_colours: PackedColorArray = []
## How many times the line has been drawn. Tests read it.
var draws: int = 0

var _count: int = 0
var _filled: int = 0
## The rank whose glint crosses (0-based), or -1.
var _glinting: int = -1
## Seconds since the glint began; below 0 while none crosses.
var _glint_age: float = -1.0


func _init() -> void:
	name = "Pips"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, HEIGHT)


## Shows [param filled_ranks] of [param count_of] ranks held.
func show_ranks(filled_ranks: int, count_of: int) -> void:
	if filled_ranks == _filled and count_of == _count:
		return
	_filled = filled_ranks
	_count = count_of
	queue_redraw()


## How many ranks there are: the upgrade's top rank.
func count() -> int:
	return _count


## How many ranks are held.
func filled() -> int:
	return _filled


## True when rank [param index] (0-based) is held.
func is_filled(index: int) -> bool:
	return index >= 0 and index < _filled


## True when rank [param index] (0-based) is a fifth rank, with a notch after it.
func is_large(index: int) -> bool:
	return (index + 1) % 5 == 0


## Rank [param index]'s share of the line, in global (canvas) coordinates, as
## [method Control.get_global_rect].
func pip_rect(index: int) -> Rect2:
	var from: float = _edge(index)
	var local := Rect2(from, 0.0, _edge(index + 1) - from, HEIGHT)
	return get_global_transform() * local


## Sends one glint across the ranks held: rank [param index] (0-based) was just bought.
func flash_pip(index: int) -> void:
	_glinting = index
	_glint_age = 0.0
	queue_redraw()


## The rank whose glint crosses now, or -1 when none does.
func flashing() -> int:
	return _glinting if _glint_age >= 0.0 else -1


## Seconds of the glint left; 0 when still.
func flash_left() -> float:
	return 0.0 if _glint_age < 0.0 else maxf(UiBar.GLINT_SECONDS - _glint_age, 0.0)


## Where the glint is along the ranks held, from 0 to 1; below 0 while none crosses.
func glint_place() -> float:
	return -1.0 if _glint_age < 0.0 else minf(_glint_age / UiBar.GLINT_SECONDS, 1.0)


## Stops the glint at once (the world caught up).
func stop_flash() -> void:
	if _glint_age >= 0.0:
		_glint_age = -1.0
		queue_redraw()


## Runs the glint on by [param delta] seconds.
func advance(delta: float) -> void:
	if _glint_age < 0.0:
		return
	_glint_age += delta
	if _glint_age > UiBar.GLINT_SECONDS + 0.0001:
		_glint_age = -1.0
	queue_redraw()


## Where rank [param index] (0-based) starts along the line, in whole pixels: the line's end
## for the rank past the top.
func _edge(index: int) -> float:
	if _count <= 0:
		return 0.0
	return roundf(floorf(size.x) * float(index) / float(_count))


func _draw() -> void:
	draws += 1
	drawn_boxes.clear()
	drawn_colours.clear()
	var wide: float = floorf(size.x)
	_paint(Rect2(0, 0, wide, HEIGHT), UiColours.colour(UiColours.MID))
	var held: float = _edge(_filled)
	var soft: Color = UiColours.colour(UiColours.SOFT)
	if held > 0.0:
		_paint(Rect2(0, 0, held, HEIGHT), soft)
		var place: float = glint_place()
		if place >= 0.0:
			var band: float = minf(UiBar.GLINT_WIDE, held)
			var x: float = roundf(place * (held - band))
			var white: Color = UiColours.colour(UiColours.WHITE)
			_paint(Rect2(x, 0, band, HEIGHT), soft.lerp(white, UiBar.GLINT_SHARE))
	var notch: Color = UiColours.colour(UiColours.FILL)
	for i: int in range(1, _count):
		if i % 5 == 0:
			_paint(Rect2(_edge(i), 0, 3, HEIGHT), notch)
		elif wide >= _count * 6:
			draw_rect(Rect2(_edge(i), 0, 1, HEIGHT), notch)


func _paint(box: Rect2, colour: Color) -> void:
	draw_rect(box, colour)
	drawn_boxes.append(box)
	drawn_colours.append(colour)
