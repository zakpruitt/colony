class_name DraughtMark
extends FramePiece
## The draught running ([Draughts]), on the place plate, on the sharp layer: no plate of its own.
## At the right end of the plate's second row, right of the [Countdown]'s note, the small mark
## ([method DraughtWords.mark]) in the draught's colour, then its real time left
## ([code]1 h 12 min[/code], in its last minute [code]1 min[/code]) in [code]bone[/code]; in its
## last [constant WARN_SECONDS] the time is [code]gold[/code] and blinks with the frame's other
## warnings. Its tooltip names the draught and what it gives. Hidden while none runs, when it
## asks the plate for no room ([method room]). It words only when the draught, its whole minutes
## left or its blink change, so a still frame words and draws nothing.

## UI pixels between the countdown's note and the mark, and between the mark and the time.
const GAP: float = PlacePanel.GAP
const MARK_GAP: float = 3.0
## The mark's size, in UI pixels.
const MARK_SIZE: Vector2 = Vector2(8, 8)
## Real seconds left from which the time warns.
const WARN_SECONDS: float = 600.0
## The colour of the time in the dim half of its blink.
const WARN_DIM: StringName = &"gold_dim"

## The widest time's room, worked out once; below 0 until then.
static var _time_room: float = -1.0

## The mark, in the draught's colour, and the time left.
var mark_rect: TextureRect
var time_label: Label

var _simulation: Simulation
var _running: StringName = &""
var _shown: ShownValues = ShownValues.new()
## The place plate as last placed on.
var _plate: Rect2 = Rect2()


func _init() -> void:
	name = "DraughtMark"
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click here goes no further (to the world)
	mark_rect = TextureRect.new()
	mark_rect.name = "Mark"
	mark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark_rect.stretch_mode = TextureRect.STRETCH_KEEP
	mark_rect.texture = DraughtWords.mark()
	mark_rect.size = MARK_SIZE
	mark_rect.position = Vector2(0.0, floorf((UiText.LINE_HEIGHT - MARK_SIZE.y) / 2.0))
	add_child(mark_rect)
	time_label = UiText.label("", UiColours.BONE)
	time_label.name = "Time"
	time_label.position = Vector2(MARK_SIZE.x + MARK_GAP, 0.0)
	add_child(time_label)
	visible = false
	size = Vector2(width(), UiText.LINE_HEIGHT)


## Call once: the mark shows [param simulation]'s draught.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	advance(0.0)


## The mark and the widest time any draught can show, across, in UI pixels: the same whichever
## runs and however long is left, so the plate's width moves only as one begins or ends.
static func width() -> float:
	if _time_room < 0.0:
		var longest: int = 0
		for id: StringName in Content.draught_ids():
			longest = maxi(longest, DraughtWords.minutes_left(Content.draught(id).ticks()))
		# The last hour's 59th minute has every part a time can have; its digits, the widest one.
		if longest >= 60:
			longest = longest / 60 * 60 + 59
		var widest: String = "0"
		for i: int in 10:
			if FrameInk.of(str(i)) > FrameInk.of(widest):
				widest = str(i)
		var words: String = UiFormat.duration(longest * 60.0, true)
		for i: int in 10:
			words = words.replace(str(i), widest)
		_time_room = FrameInk.of(words)
	return MARK_SIZE.x + MARK_GAP + _time_room


## The room the mark asks of the plate's second row, at the right of the countdown's note, in UI
## pixels: none while no draught runs.
func room() -> float:
	return GAP + width() if visible else 0.0


## Words the mark again when the draught running, its whole minutes left or its blink changed.
func advance(_delta: float) -> void:
	if _simulation == null:
		return
	var draughts: Draughts = _simulation.draughts
	var running: StringName = draughts.running()
	var ticks: int = draughts.ticks_left()
	var on: bool = running != &""
	var warn: bool = on and GamePace.real_of_ticks(ticks) <= WARN_SECONDS
	_shown.begin()
	_shown.see(running)
	_shown.see(DraughtWords.minutes_left(ticks) if on else -1)
	_shown.see(warn)
	_shown.see(warn and FramePiece.blink_dim())
	if not _shown.changed():
		return
	_running = running
	if visible != on:
		visible = on
	if not on:
		return
	mark_rect.modulate = UiColours.colour(DraughtWords.colour_of(running))
	WindowText.set_text(time_label, DraughtWords.left(ticks))
	var colour: StringName = UiColours.BONE
	if warn:
		colour = WARN_DIM if FramePiece.blink_dim() else UiColours.GOLD
	WindowText.set_colour(time_label, colour)


## Stands at the right end of the second row of [param plate] (the place plate, in the frame's
## pixels).
func place(plate: Rect2) -> void:
	if plate == _plate:
		return
	_plate = plate
	position = Vector2(plate.end.x - PlacePanel.PAD - width(), plate.position.y + PlacePanel.LINE_Y)


## The tooltip: the draught running and what it gives.
func add_tips(tips: UiTip) -> void:
	tips.attach(self, tip_text)


## The tooltip's words: [code]Keen draught: damage and healing +10% for the whole party, until it
## runs out.[/code]; "" while none runs.
func tip_text() -> String:
	var def: DraughtDef = Content.draught(_running)
	if def == null:
		return ""
	return (
		"%s: %s for the whole party, until it runs out."
		% [def.display_name, UiFormat.lower_first(DraughtWords.gives(def))]
	)
