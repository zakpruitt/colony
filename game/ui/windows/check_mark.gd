class_name CheckMark
extends Control
## A small tick in one UI colour, [constant SIZE] UI pixels, that says "this is done" or "this is
## in hand": a mastered upgrade, a part of a recruit's price the party holds. It draws once, and
## again only when its colour changes.

## The tick's box, in UI pixels.
const SIZE: Vector2 = Vector2(11, 8)

## The UI colour's name the tick is drawn in.
var colour: StringName = UiColours.SOFT:
	set(value):
		if colour != value:
			colour = value
			queue_redraw()


func _init(ink: StringName = UiColours.SOFT) -> void:
	name = "Check"
	colour = ink
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Paints the tick on [param on] with its box's top left at [param at], in [param ink].
static func paint(on: CanvasItem, at: Vector2, ink: Color) -> void:
	for j: int in 4:
		on.draw_rect(Rect2(at.x + j, at.y + 3 + j, 2, 2), ink)
	for j: int in 7:
		on.draw_rect(Rect2(at.x + 3 + j, at.y + 6 - j, 2, 2), ink)


func _draw() -> void:
	paint(self, Vector2.ZERO, UiColours.colour(colour))
