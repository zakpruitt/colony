class_name HeroSkillRow
extends Control
## The five skills side by side at the top of a hero's Skills section ([HeroSkillsTab]), in
## [method Content.microskill_ids]' order: each its picture in a slot of [constant SLOT]. The one
## held is owned, framed in the class's colour; the others are [constant UiIcon.State.CHOICE],
## and a click on one asks for it ([signal picked]) and makes it pop. A small diamond in the
## class's colour stands under the class's natural skill, held or not.

## A click on the slot of [param skill], which is not the one held.
signal picked(skill: StringName)

const SLOT: Vector2 = Vector2(28, 28)
## UI pixels between two slots, and between a slot and the mark under it.
const GAP: float = 10.0
const MARK_GAP: float = 2.0
## The diamond's rows, each as wide as it says, a pixel tall.
const MARK: Array[int] = [1, 3, 5, 3, 1]
const HEIGHT: float = 28.0 + MARK_GAP + 5.0
## How big a slot swells as it answers a click, and the seconds it takes to settle.
const POP: float = 1.15
const POP_SECONDS: float = 0.15

## The slots, one a skill.
var slots: Array[UiIcon] = []
## What the last draw painted, each stroke as [code][rect, colour][/code]. Tests read it.
var painted: Array[Array] = []

var _ids: Array[StringName] = Content.microskill_ids()
var _tint: StringName
var _natural: int = -1
var _held: StringName = &""
## The slot popping, and the seconds its pop has left.
var _popping: UiIcon
var _pop_left: float = 0.0


## The row of a hero whose colour is [param tint] and whose natural skill is [param natural].
func _init(tint: StringName, natural: StringName) -> void:
	name = "Row"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint = tint
	_natural = _ids.find(natural)
	for i: int in _ids.size():
		var slot := UiIcon.new(_ids[i], false)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.tint = tint
		slot.size = SLOT
		slot.custom_minimum_size = SLOT
		slot.pivot_offset = SLOT / 2.0
		slot.picture_rect.position = ((SLOT - UiIcon.PICTURE_SIZE) / 2.0).floor()
		slot.position = Vector2(i * (SLOT.x + GAP), 0)
		slot.show_state(UiIcon.State.CHOICE)
		slot.clicked.connect(_on_clicked.bind(i))
		add_child(slot)
		slots.append(slot)
	size = Vector2(_ids.size() * (SLOT.x + GAP) - GAP, HEIGHT)


## Shows [param skill] as the one held.
func show_held(skill: StringName) -> void:
	if skill == _held:
		return
	_held = skill
	for i: int in slots.size():
		var held: bool = _ids[i] == skill
		slots[i].show_state(UiIcon.State.OWNED if held else UiIcon.State.CHOICE)
		slots[i].mouse_default_cursor_shape = (
			Control.CURSOR_ARROW if held else Control.CURSOR_POINTING_HAND
		)


## Runs a slot's pop on by [param delta] seconds.
func advance(delta: float) -> void:
	if _popping == null:
		return
	_pop_left -= delta
	if _pop_left <= 0.0:
		_settle()
		return
	_popping.scale = Vector2.ONE * lerpf(1.0, POP, _pop_left / POP_SECONDS)


func _on_clicked(i: int) -> void:
	if _ids[i] == _held:
		return
	_settle()
	_popping = slots[i]
	_pop_left = POP_SECONDS
	_popping.scale = Vector2.ONE * POP
	picked.emit(_ids[i])


func _settle() -> void:
	if _popping != null:
		_popping.scale = Vector2.ONE
	_popping = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_settle()


func _draw() -> void:
	painted.clear()
	if _natural < 0:
		return
	var colour: Color = UiColours.colour(_tint)
	var middle: float = slots[_natural].position.x + SLOT.x / 2.0
	for y: int in MARK.size():
		var wide: int = MARK[y]
		var line := Rect2(middle - (wide + 1) / 2.0, SLOT.y + MARK_GAP + y, wide, 1)
		draw_rect(line, colour)
		painted.append([line, colour])
