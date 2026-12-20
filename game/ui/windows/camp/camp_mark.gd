class_name CampMark
extends Control
## A mark drawn in code at a seat of the camp ([CampScene]), on its grid of
## [constant CampScene.SCALE] UI pixels to a sprite pixel, in [UiColours] names: a pennant (a dark
## pole and a flag in a hero's class colour) where a hero out gathering would stand, or a sack
## (a [code]soft[/code] sack tied in [code]gold[/code]) at the feet of a hero back with a haul.
## It stands with its foot on the ground at its spot ([method stand_at]) and takes no mouse: the
## seat's own box answers it. Painted once, and again only as it is shown or resized.

enum Kind { PENNANT, SACK }

## Its size in sprite pixels.
const PENNANT_SIZE: Vector2 = Vector2(8, 24)
const SACK_SIZE: Vector2 = Vector2(8, 7)

var kind: Kind = Kind.PENNANT
## The flag's colour, a [UiColours] name or a class's.
var tint: StringName = UiColours.BONE
## What the last paint drew, in order: each rect in UI pixels and its colour.
var drawn: Array[Rect2] = []
var drawn_colours: Array[Color] = []


## A pennant whose flag is [param flag_tint].
static func pennant(flag_tint: StringName) -> CampMark:
	var made := CampMark.new()
	made.name = "Pennant"
	made.kind = Kind.PENNANT
	made.tint = flag_tint
	made.size = PENNANT_SIZE * CampScene.SCALE
	return made


static func sack() -> CampMark:
	var made := CampMark.new()
	made.name = "Sack"
	made.kind = Kind.SACK
	made.size = SACK_SIZE * CampScene.SCALE
	return made


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Stands the mark with the middle of its foot at [param feet], in its parent's UI pixels.
func stand_at(feet: Vector2) -> void:
	position = Vector2(feet.x - size.x / 2.0, feet.y - size.y)


func _draw() -> void:
	drawn.clear()
	drawn_colours.clear()
	if kind == Kind.PENNANT:
		var pole: Color = UiColours.colour(UiColours.FILL)
		var flag: Color = UiColours.colour(tint)
		_paint(3, 0, 1, 24, pole)
		_paint(2, 23, 3, 1, pole)
		_paint(4, 1, 4, 4, flag)
		_paint(4, 5, 2, 1, flag)
		return
	var cloth: Color = UiColours.colour(UiColours.SOFT)
	_paint(3, 0, 2, 1, cloth)
	_paint(3, 1, 2, 1, UiColours.colour(UiColours.GOLD))
	_paint(1, 2, 6, 1, cloth)
	_paint(0, 3, 8, 3, cloth)
	_paint(1, 6, 6, 1, cloth)


## Paints a rect given in sprite pixels, and records it.
func _paint(x: float, y: float, wide: float, tall: float, colour: Color) -> void:
	var scale_by: float = CampScene.SCALE
	var rect := Rect2(x * scale_by, y * scale_by, wide * scale_by, tall * scale_by)
	drawn.append(rect)
	drawn_colours.append(colour)
	draw_rect(rect, colour)
