class_name DefeatNoteView
extends Panel
## The note after a defeat on the sharp layer, a plain plate: what beat the party and where in
## bold bone, the plainest reason in plain soft, and up to [constant DefeatNote.MOST] ordinary
## [UiButton]s, the first (the one the game suggests) offering; centred across the room just above
## the WIPED banner. [DefeatNote] decides what it says and what each button does; this only draws
## it. It fades in over [constant SHOW_SECONDS] as it shows, by itself; it goes as [DefeatNote]
## steps its text down. On the UI layer it lies over every window, so it is never hidden; it
## stops every click on it.

## Space inside the edge, the gap between the lines and the buttons, and between two buttons.
const PAD: Vector2 = Vector2(10, 6)
const BUTTONS_GAP: float = 6.0
const BUTTON_GAP: float = 6.0
## Seconds the note takes to fade in as it shows.
const SHOW_SECONDS: float = 0.12

## The note's lines, the first and maybe a second.
var labels: Array[Label] = []
## One button per suggestion slot, left to right; a slot with no suggestion is hidden.
var buttons: Array[UiButton] = []
## How many times the note has been laid out: one at rest, or fading, is not.
var laid_out: int = 0

## Seconds since the note showed, up to [constant SHOW_SECONDS].
var _shown_for: float = SHOW_SECONDS
## True while the note itself is shown, whatever its ancestors do: only its own showing fades
## it in.
var _was_shown: bool = false


func _init() -> void:
	name = "DefeatNote"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	for i: int in 2:
		var label: Label = UiText.label("", UiColours.BONE, i == 0)
		label.name = "Line%d" % i
		add_child(label)
		labels.append(label)
	for i: int in DefeatNote.MOST:
		var button := UiButton.new("")
		button.name = "Help%d" % i
		button.visible = false
		add_child(button)
		buttons.append(button)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_follow_shown()


## Starts the fade in when the note itself goes from hidden to shown; an ancestor hidden and
## shown again starts nothing.
func _follow_shown() -> void:
	if visible == _was_shown:
		return
	_was_shown = visible
	if not visible:
		return
	_shown_for = 0.0
	modulate.a = 0.0
	set_process(true)


func _process(delta: float) -> void:
	advance(delta)


## Moves the note's fade in on by [param delta] seconds; it does no work once whole. Called every
## frame while it fades in; tests call it.
func advance(delta: float) -> void:
	_shown_for = minf(_shown_for + delta, SHOW_SECONDS)
	var share: float = _shown_for / SHOW_SECONDS
	modulate.a = 1.0 - (1.0 - share) * (1.0 - share)
	if _shown_for >= SHOW_SECONDS:
		set_process(false)


## How much of the note shows: 0 hidden, 1 whole.
func shown_alpha() -> float:
	return modulate.a if visible else 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		accept_event()  # a click on the note goes no further


## Lays the note out: [param lines] over the buttons [param texts], in [param fade]
## ([method colour_as]), centred across [param room_width] with its bottom at [param bottom]. No
## button is drawn lit: the first offers, the rest are at rest.
func show_note(
	lines: Array[String], texts: Array[String], fade: StringName, room_width: float, bottom: float
) -> void:
	laid_out += 1
	_follow_shown()
	var width: float = 0.0
	var y: float = PAD.y - 1.0
	for i: int in labels.size():
		var label: Label = labels[i]
		label.visible = i < lines.size()
		if not label.visible:
			continue
		if label.text != lines[i]:
			label.text = lines[i]
			label.reset_size()
		width = maxf(width, FrameInk.of(label.text, i == 0))
		label.position.y = y
		y += UiText.LINE_HEIGHT + 2.0
	var row: float = 0.0
	for i: int in buttons.size():
		var button: UiButton = buttons[i]
		button.visible = i < texts.size()
		if not button.visible:
			continue
		if button.text != texts[i]:
			button.text = texts[i]
		button.lit = false
		button.offers = i == 0
		button.reset_size()
		button.size = button.get_combined_minimum_size()
		row += button.size.x + (BUTTON_GAP if row > 0.0 else 0.0)
	width = maxf(width, row)
	var full: float = ceilf(width + PAD.x * 2.0)
	for i: int in labels.size():
		labels[i].position.x = floorf((full - FrameInk.of(labels[i].text, i == 0)) / 2.0)
	var x: float = floorf((full - row) / 2.0)
	if not texts.is_empty():
		y += BUTTONS_GAP
		for i: int in texts.size():
			buttons[i].position = Vector2(x, y)
			x += buttons[i].size.x + BUTTON_GAP
		y += UiTheme.BUTTON_HEIGHT
	size = Vector2(full, ceilf(y + PAD.y))
	position = Vector2(floorf((room_width - full) / 2.0), floorf(bottom - size.y))
	colour_as(fade)


## Gives the note's texts the colour [param fade] while it fades, [code]&""[/code] for their own;
## nothing moves.
func colour_as(fade: StringName) -> void:
	for i: int in labels.size():
		if labels[i].visible:
			WindowText.set_colour(labels[i], _colour_of(i, fade))
	for button: UiButton in buttons:
		if button.visible:
			WindowText.set_colour(button, fade)


## The colour of line [param index] while the note fades to [param fade] ([code]&""[/code] when
## not fading): the headline bone, the reason soft, each no brighter than the fade.
static func _colour_of(index: int, fade: StringName) -> StringName:
	if index == 0:
		return UiColours.BONE if fade == &"" else fade
	return UiColours.SOFT if fade == &"" or fade == UiColours.BONE else fade
