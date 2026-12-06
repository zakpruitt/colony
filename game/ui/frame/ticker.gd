class_name Ticker
extends FramePiece
## The journal's newest line on the sharp layer: a one-line panel just
## above the hero frames, centred, in the UI font, while [method Journal.ticker_text] has a line;
## its text steps down through the journal's fade colours at the end. The first hero class the
## line names is drawn in that class's colour ([member name_label], over the same letters)
## until the line fades. A left click on it emits [signal clicked] (the HUD opens the Journal
## window); it stops every click on it.

## A left click on the ticker.
signal clicked

## Space inside the panel's edge around the text, in UI pixels.
const PAD: Vector2 = Vector2(6, 3)
## The panel's height: a line of text and the padding.
const HEIGHT: float = UiText.LINE_HEIGHT + PAD.y * 2.0
## UI pixels between the ticker and the top of the hero frames.
const GAP: float = 4.0

## Each hero class's name and the colour it is drawn in.
static var _classes: Dictionary[String, StringName] = {}

var label: Label
## The hero's name in the line, in its class's colour, drawn over [member label]'s own letters;
## hidden for a line that names no class and while the line fades.
var name_label: Label


func _init() -> void:
	name = "Ticker"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	visible = false
	label = UiText.label("", UiColours.BONE)
	label.name = "Text"
	label.position = PAD
	add_child(label)
	name_label = UiText.label("", UiColours.BONE)
	name_label.name = "HeroName"
	name_label.visible = false
	add_child(name_label)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null:
		return
	accept_event()
	if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()


## Shows [param text] in [param colour] (none for ""), centred across [param room_width] UI pixels
## with its bottom [constant GAP] above [param frames_top], but moved left as far as needed to end
## [constant GAP] before [param right_limit] (the button bar beside it).
func show_line(
	text: String, colour: StringName, room_width: float, frames_top: float, right_limit: float
) -> void:
	visible = not text.is_empty()
	if not visible:
		return
	if label.text != text:
		label.text = text
		label.reset_size()
		_pick_out_name(text)
	# A fresh line is bone, as all text is; the fade's colours are the journal's.
	var shown: Color = UiColours.colour(colour)
	var fresh: bool = shown == UiColours.colour(UiColours.WHITE)
	fresh = fresh or shown == UiColours.colour(UiColours.BONE)
	WindowText.set_colour(label, UiColours.BONE if fresh else colour)
	name_label.visible = fresh and not name_label.text.is_empty()
	var width: float = maxf(UiText.width(text) - UiText.SPACING, 0.0) + PAD.x * 2.0 + 1.0
	size = Vector2(width, HEIGHT)
	var x: float = minf(floorf((room_width - width) / 2.0), right_limit - GAP - width)
	position = Vector2(maxf(x, GAP), frames_top - GAP - HEIGHT)


## Finds the first hero class [param text] names as a whole word and puts [member name_label]
## over it in the class's colour; no name, an empty label.
func _pick_out_name(text: String) -> void:
	if _classes.is_empty():
		for id: StringName in Content.hero_class_ids():
			var def: HeroClassDef = Content.hero_class(id)
			_classes[def.display_name] = def.look()
	var first: int = -1
	var found: String = ""
	for named: String in _classes:
		var at: int = text.find(named)
		if at < 0 or (first >= 0 and at >= first):
			continue
		var before: String = text.substr(at - 1, 1) if at > 0 else " "
		var after: String = text.substr(at + named.length(), 1)
		if _is_letter(before) or _is_letter(after):
			continue
		first = at
		found = named
	WindowText.set_text(name_label, found)
	if found.is_empty():
		return
	WindowText.set_colour(name_label, _classes[found])
	name_label.position = PAD + Vector2(UiText.width(text.left(first)), 0.0)


static func _is_letter(character: String) -> bool:
	return not character.is_empty() and character.to_lower() != character.to_upper()
