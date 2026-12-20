class_name ButtonRoom
extends RefCounted
## The room round a button's words, made lower than the theme's for a button that stands in a line
## of words rather than under it: the Camp's swap buttons and its Auto-buy switch.


## Gives [param button] [param pad_y] UI pixels above and below its words, the theme's room at
## its sides, and a height to match.
static func tighten(button: Button, pad_y: int) -> void:
	var room := StyleBoxEmpty.new()
	room.content_margin_left = UiTheme.BUTTON_PAD_X
	room.content_margin_right = UiTheme.BUTTON_PAD_X
	room.content_margin_top = pad_y
	room.content_margin_bottom = pad_y
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		button.add_theme_stylebox_override(state, room)
	button.custom_minimum_size.y = UiText.LINE_HEIGHT + 2 * pad_y
