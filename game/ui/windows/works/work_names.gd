class_name WorkNames
extends HBoxContainer
## The names in the heading of a work's panel, in place of its one name, where the Camp's strip
## has no tile for each ([method WorksTab.named_with]): a quiet button a work, the one showing
## underlined, one that cannot be used yet [code]faint[/code], and on each other that waits the
## gold tag a tab's button carries, with 1.

## The button of [param work_id] was pressed.
signal picked(work_id: StringName)

const GAP: int = 12
## UI pixels a tag stands in from its button's right. It stands level with the button's top: what
## the tab scrolls in cuts off anything higher.
const PIN_IN: float = 6.0

## Each work's button and its tag.
var buttons: Dictionary[StringName, UiButton] = {}
var tags: Dictionary[StringName, UiBadge] = {}

## The heading this stands in for.
var _heading: Label


## Stands beside [param heading] in its line, for the works called [param called] by id.
func _init(heading: Label, called: Dictionary[StringName, String]) -> void:
	name = "Names"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override(&"separation", GAP)
	visible = false
	_heading = heading
	for id: StringName in called:
		var button := UiButton.new(called[id])
		button.quiet = true
		button.name = "%sName" % String(id).to_pascal_case()
		button.pressed.connect(picked.emit.bind(id))
		add_child(button)
		buttons[id] = button
		var tag := UiBadge.new()
		tag.name = "Tag"
		tag.count = 1
		tag.visible = false
		button.add_child(tag)
		tags[id] = tag


## Shows the works in [param named], [param chosen] underlined, those in [param shut] faint and
## those in [param waiting] tagged; with fewer than two named, the plain heading instead.
func word(
	named: Array[StringName],
	chosen: StringName,
	shut: Array[StringName],
	waiting: Array[StringName]
) -> void:
	visible = named.size() > 1
	_heading.visible = not visible
	for id: StringName in buttons:
		buttons[id].visible = named.has(id)
		buttons[id].lit = id == chosen
		WindowText.set_colour(buttons[id], UiColours.FAINT if shut.has(id) else &"")
		tags[id].visible = id != chosen and waiting.has(id)


## Runs the tags' pulses on by [param delta] seconds.
func advance(delta: float) -> void:
	for id: StringName in tags:
		var tag: UiBadge = tags[id]
		if not tag.is_visible_in_tree():
			continue
		var at := Vector2(buttons[id].size.x - PIN_IN, 0.0)
		if tag.position != at:
			tag.position = at
		tag.advance(delta)
