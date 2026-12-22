class_name QueueSlots
extends Control
## A workshop's queue as slots, one for each batch its last level holds: the batch in hand filled
## in the workshop's light, those waiting filled dim, the empty ones only edged, and those a later
## level brings a dot. Drawn again only when a count changes.

enum Look { IN_HAND, WAITING, EMPTY, LATER }

const SLOT: Vector2 = Vector2(18, 10)
const GAP: float = 3.0
const DOT: float = 2.0

## The batches held, those the level now holds and those the last level does.
var held: int = 0
var holds: int = 0
var most: int = 0
var tint: StringName = UiColours.BONE
## How many times it was drawn.
var draws: int = 0


func _init() -> void:
	name = "Slots"
	mouse_filter = Control.MOUSE_FILTER_PASS


func show_queue(held_now: int, holds_now: int, holds_last: int) -> void:
	if held == held_now and holds == holds_now and most == holds_last:
		return
	held = held_now
	holds = holds_now
	most = holds_last
	custom_minimum_size = Vector2(most * (SLOT.x + GAP) - GAP, SLOT.y)
	queue_redraw()


## The look of slot [param index], from 0.
func look_of(index: int) -> Look:
	if index >= holds:
		return Look.LATER
	if index >= held:
		return Look.EMPTY
	return Look.IN_HAND if index == 0 else Look.WAITING


func _draw() -> void:
	draws += 1
	for i: int in most:
		var slot := Rect2(Vector2(i * (SLOT.x + GAP), 0.0), SLOT)
		match look_of(i):
			Look.IN_HAND:
				draw_rect(slot, UiColours.colour(tint))
			Look.WAITING:
				draw_rect(slot, UiColours.over(tint, 0.45))
			Look.EMPTY:
				draw_rect(slot, UiColours.colour(UiColours.EDGE))
				draw_rect(slot.grow(-1.0), UiColours.colour(UiColours.FILL))
			Look.LATER:
				var middle: Vector2 = slot.get_center().floor()
				draw_rect(Rect2(middle, Vector2(DOT, DOT)), UiColours.colour(UiColours.EDGE))
