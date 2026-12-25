class_name QueueSlots
extends Control
## A workshop's queue as slots, one for each batch its last level holds: the batch in hand filled
## in the workshop's light, those waiting filled dim with three dots, the empty ones only edged, and
## those a later level brings marked with a lock. Drawn again on a change of count or room.

enum Look { IN_HAND, WAITING, EMPTY, LATER }

const SLOT: Vector2 = Vector2(26, 20)
const LARGE_SLOT: Vector2 = Vector2(26, 26)
const GAP: float = 4.0

## The batches held, those the level now holds and those the last level does.
var held: int = 0
var holds: int = 0
var most: int = 0
var tint: StringName = UiColours.BONE
## How many times it was drawn.
var draws: int = 0
## A box over each slot and the gap after it, which hears the mouse for that slot's tooltip.
var boxes: Array[Control] = []

var _slot: Vector2 = SLOT


func _init() -> void:
	name = "Slots"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_queue(held_now: int, holds_now: int, holds_last: int) -> void:
	if held == held_now and holds == holds_now and most == holds_last:
		return
	held = held_now
	holds = holds_now
	most = holds_last
	_fit()


func fit_height(large: bool) -> void:
	var wanted: Vector2 = LARGE_SLOT if large else SLOT
	if wanted != _slot:
		_slot = wanted
		_fit()


func _fit() -> void:
	if most == 0:
		return
	custom_minimum_size = Vector2(most * (_slot.x + GAP) - GAP, _slot.y)
	while boxes.size() < most:
		var box := Control.new()
		box.name = "Slot%d" % (boxes.size() + 1)
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(box)
		boxes.append(box)
	for i: int in most:
		boxes[i].position = Vector2(i * (_slot.x + GAP), 0.0)
		boxes[i].size = Vector2(_slot.x + (GAP if i < most - 1 else 0.0), _slot.y)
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
		var slot := Rect2(Vector2(i * (_slot.x + GAP), 0.0), _slot)
		var center: Vector2 = slot.get_center()
		var dark: Color = UiColours.colour(UiColours.FILL)
		match look_of(i):
			Look.IN_HAND:
				draw_rect(slot, UiColours.colour(tint))
				for j: int in 4:
					draw_rect(
						Rect2(center + Vector2(2 * j - 3, j - 4), Vector2(2, 8 - 2 * j)), dark
					)
			Look.WAITING:
				draw_rect(slot, UiColours.over(tint, 0.45))
				for x: int in [-6, -1, 4]:
					draw_rect(Rect2(center + Vector2(x, -1), Vector2(2, 2)), dark)
			Look.EMPTY:
				draw_rect(slot, UiColours.colour(UiColours.SOFT))
				draw_rect(slot.grow(-1.0), dark)
			Look.LATER:
				var lock: Color = UiColours.colour(UiColours.FAINT)
				draw_rect(slot, UiColours.colour(UiColours.MID))
				draw_rect(Rect2(center - Vector2(3, 5), Vector2(6, 6)), lock)
				draw_rect(
					Rect2(center - Vector2(1, 3), Vector2(2, 3)), UiColours.colour(UiColours.MID)
				)
				draw_rect(Rect2(center - Vector2(5, 1), Vector2(10, 6)), lock)
