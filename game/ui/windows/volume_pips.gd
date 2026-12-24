class_name VolumePips
extends Control
## A volume in ten pips, each a little taller than the one before, lit up to the step it stands
## at. A press on a pip, or a drag across them, asks for its step ([signal picked]); left of the
## first pip is 0. Under the mouse the pips up to it lift from [code]edge[/code] to
## [code]faint[/code], so a click's step shows before it is made. It shows what it is told
## ([method show_step]) and paints only on a change.

## The player asked for the volume [param step], not the one shown.
signal picked(step: int)

## A pip's width and the gap after it; the room left of the first, which stands for 0; the
## shortest pip and how much taller each is than the one before; a pixel kept free above and below.
const PIP: float = 6.0
const GAP: float = 2.0
const LEFT: float = 6.0
const SHORTEST: float = 5.0
const RISE: float = 1.0
const PAD_Y: float = 1.0

## The step shown, 0 to [constant SoundPlayer.VOLUME_STEPS], and whether the sound is on: off, the
## lit pips are [code]soft[/code].
var step: int = 0
var on: bool = true

## The step under the mouse; -1 while it is elsewhere.
var _pointed: int = -1
var _held: bool = false
## How many pips the last draw lit.
var _lit: int = 0


func _init() -> void:
	name = "Volume"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var count: int = SoundPlayer.VOLUME_STEPS
	var tall: float = SHORTEST + (count - 1) * RISE + 2.0 * PAD_Y
	custom_minimum_size = Vector2(LEFT + count * (PIP + GAP), tall)
	size = custom_minimum_size
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_exited.connect(_point.bind(-1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_held = false
		_pointed = -1


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_held = button.pressed
		if _held:
			_ask(step_at(button.position.x))
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	_point(step_at(motion.position.x))
	if _held:
		_ask(step_at(motion.position.x))


## Shows the volume [param shown], bright with the sound [param sounding] and dimmer without.
func show_step(shown: int, sounding: bool) -> void:
	if shown == step and sounding == on:
		return
	step = shown
	on = sounding
	queue_redraw()


## The step a point [param x] pixels from the left stands for.
static func step_at(x: float) -> int:
	return clampi(floori((x - LEFT) / (PIP + GAP)) + 1, 0, SoundPlayer.VOLUME_STEPS)


## Where pip [param index] (from 0) stands, all on one foot.
func pip_rect(index: int) -> Rect2:
	var tall: float = SHORTEST + index * RISE
	return Rect2(LEFT + index * (PIP + GAP), size.y - PAD_Y - tall, PIP, tall)


## How many pips the last draw painted lit.
func pips_lit() -> int:
	return _lit


func _draw() -> void:
	_lit = 0
	for index: int in SoundPlayer.VOLUME_STEPS:
		var colour: StringName = UiColours.EDGE
		if index < step:
			colour = UiColours.BONE if on else UiColours.SOFT
			_lit += 1
		elif index < _pointed:
			colour = UiColours.FAINT
		draw_rect(pip_rect(index), UiColours.colour(colour))


func _ask(asked: int) -> void:
	if asked != step:
		picked.emit(asked)


func _point(at: int) -> void:
	if at != _pointed:
		_pointed = at
		queue_redraw()
