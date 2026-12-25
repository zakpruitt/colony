class_name WorkshopPlan
extends RefCounted
## What a [WorkshopPanel] says of a workshop whose area is closed, as lines of its left column: the
## card of what it will do and the area that opens it.

var coming: ComingCard
var state_label: Label

var _def: WorkshopDef
var _state: HBoxContainer


## Adds [param def]'s lines to [param left].
func _init(def: WorkshopDef, left: VBoxContainer) -> void:
	_def = def
	var look: CampWorkshop.Row = CampWorkshop.row_of(def.id)
	var parts: Array[StringName] = [StringName("%s_1" % look.looks)]
	coming = ComingCard.new(
		ComingCard.looks_of(look.sheet, parts), "", WorkshopPanel.does_text(def)
	)
	left.add_child(coming)
	_state = WorkshopPanel.add_line(left, "State")
	# The two lines stand together at the column's top.
	_state.size_flags_vertical = Control.SIZE_FILL
	state_label = WorkshopPanel.add_label(_state, "State", UiColours.SOFT)


## Shows and words its lines while the workshop's area is [param closed]; hides them after.
func show_closed(closed: bool) -> void:
	coming.visible = closed
	_state.visible = closed
	if closed:
		WindowText.set_text(state_label, WorkshopPanel.opens_text(_def))
