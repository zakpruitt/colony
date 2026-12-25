class_name HeroSkillRow
extends Control
## The five skills side by side at the top of a hero's Skills section ([HeroSkillsTab]), in
## [method Content.microskill_ids]' order: each its picture in a slot of [constant SLOT]. The one
## held is owned, framed in the class's colour; the others are [constant UiIcon.State.CHOICE],
## and a click on one asks for it ([signal picked]) and makes it pop. A small diamond in the
## class's colour stands under the class's natural skill, held or not, and beside it or alone every
## slot has five pips, gold for each rank the party has reached in its skill ([SkillRanks]) and
## [code]faint[/code] for the rest.

## A click on the slot of [param skill], which is not the one held.
signal picked(skill: StringName)

const SLOT: Vector2 = Vector2(28, 28)
## UI pixels between two slots, and between a slot and the mark under it.
const GAP: float = 10.0
const MARK_GAP: float = 2.0
## The diamond's rows, each as wide as it says, a pixel tall.
const MARK: Array[int] = [1, 3, 5, 3, 1]
## A rank's pip, the pixels between two, and between the diamond and the first.
const PIP: Vector2 = Vector2(3, 3)
const PIP_GAP: float = 1.0
const MARK_ROOM: float = 4.0
const HEIGHT: float = 28.0 + MARK_GAP + 5.0
## How big a slot swells as it answers a click, and the seconds it takes to settle.
const POP: float = 1.15
const POP_SECONDS: float = 0.15

## The slots, one a skill.
var slots: Array[UiIcon] = []
## What the last draw painted, each stroke as [code][rect, colour][/code]. Tests read it.
var painted: Array[Array] = []
## The ranks' pips the last draw painted, slot by slot, five a slot. Tests read it.
var pips: Array[Array] = []

var _ids: Array[StringName] = Content.microskill_ids()
var _tint: StringName
var _natural: int = -1
var _held: StringName = &""
## Each slot's skill's rank, as last shown.
var _ranks: Array[int] = []
## The slot popping, and the seconds its pop has left.
var _popping: UiIcon
var _pop_left: float = 0.0


## The row of a hero whose colour is [param tint] and whose natural skill is [param natural].
func _init(tint: StringName, natural: StringName) -> void:
	name = "Row"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint = tint
	_natural = _ids.find(natural)
	_ranks.resize(_ids.size())
	_ranks.fill(1)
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


## Shows each skill's rank in [param skills].
func show_ranks(skills: SkillRanks) -> void:
	for i: int in _ids.size():
		var rank: int = skills.rank(_ids[i])
		if rank != _ranks[i]:
			_ranks[i] = rank
			queue_redraw()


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
	pips.clear()
	var wide_pips: float = SkillRanks.TOP * (PIP.x + PIP_GAP) - PIP_GAP
	var wide_mark: float = MARK[MARK.size() / 2]
	for i: int in slots.size():
		var wide: float = wide_pips
		if i == _natural:
			wide += wide_mark + MARK_ROOM
		var left: float = slots[i].position.x + floorf((SLOT.x - wide) / 2.0)
		if i == _natural:
			_paint_mark(left + (wide_mark + 1) / 2.0)
			left += wide_mark + MARK_ROOM
		_paint_pips(left, _ranks[i])


## The five pips from [param left], the first [param rank] of them gold.
func _paint_pips(left: float, rank: int) -> void:
	var top: float = SLOT.y + MARK_GAP + (MARK.size() - PIP.y) / 2.0
	for i: int in SkillRanks.TOP:
		var colour: Color = UiColours.colour(UiColours.GOLD if i < rank else UiColours.FAINT)
		var pip := Rect2(Vector2(left + i * (PIP.x + PIP_GAP), top), PIP)
		draw_rect(pip, colour)
		pips.append([pip, colour])


## The natural skill's diamond, its middle column just left of [param middle].
func _paint_mark(middle: float) -> void:
	var colour: Color = UiColours.colour(_tint)
	for y: int in MARK.size():
		var wide: int = MARK[y]
		var line := Rect2(middle - (wide + 1) / 2.0, SLOT.y + MARK_GAP + y, wide, 1)
		draw_rect(line, colour)
		painted.append([line, colour])
