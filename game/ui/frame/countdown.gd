class_name Countdown
extends FramePiece
## The road to stable, as the place plate's foot, on the sharp layer: no plate of its own. Its note
## ([code]Stable in 8:29[/code], [code]Further in 0:42[/code], [code]Stable[/code] or
## [code]Holding[/code]) stands at the right of the place plate's second row, [code]soft[/code] with
## the time in [code]bone[/code]; while the note counts, a line along the inside of the plate's
## bottom edge fills toward it in gold. What comes next ([code]then stage 4[/code], [code]staying on
## stage 3[/code]) is the tooltip's second sentence; for a party a guardian keeps where it is, why
## is ([member reason]), alone once it is [code]Holding[/code]. The texts are [PlaceWords]'
## ([method PlaceWords.stable_text]); this only draws them. Hidden while there is nothing to say (on
## the way to another area, or reviving), when the place plate keeps the note's room all the same
## ([method room]), so it does not change width. The line is drawn again only when its filled length
## changes by a whole pixel, or its size or showing changes.

## The line's height, in UI pixels.
const LINE: float = 2.0
## Every note's words; a counting one is followed by a time, [code]m:ss[/code].
const NOTES: Array[String] = ["Stable in ", "Further in ", "Stable", "Holding"]

## The widest note's room, worked out once; below 0 until then.
static var _room: float = -1.0

## The whole note; while it counts, only its words (before the time) are drawn here.
var note_label: Label
## The note's time, in bone; empty while the note does not count.
var time_label: Label
## The line along the plate's foot; shown only while the note counts.
var bar: Control
## What comes next, for the tooltip.
var next_text: String = ""
## Why the road stands as it does: the tooltip's first sentence while the note is
## [code]Holding[/code] or a plain [code]Stable[/code], whose words the note alone does not decide
## ([method HudFrame.road_reason]). The HUD sets it with the note.
var reason: String = ""

var _progress: float = 0.0
## The note and the plate as last shown: the same are not laid out again.
var _note: String = ""
var _plate: Rect2 = Rect2()
var _beside: float = 0.0
## The line's filled pixels as last drawn.
var _filled: int = -1
## The line's size and showing as last drawn: only a change of either draws it whole again.
var _line: Rect2 = Rect2()


func _init() -> void:
	name = "Countdown"
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click here goes no further (to the world)
	note_label = UiText.label("", UiColours.SOFT)
	note_label.name = "Note"
	add_child(note_label)
	time_label = UiText.label("", UiColours.BONE)
	time_label.name = "Time"
	add_child(time_label)
	bar = Control.new()
	bar.name = "Bar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar)
	add_child(bar)


## The room [param note] takes at the right of the place plate's second row, in UI pixels.
static func ink(note: String) -> float:
	return FrameInk.of(note)


## The room the widest note takes, in UI pixels: a counting note with the widest digits in its
## time, up to [code]99:99[/code]. The place plate keeps it whatever the note.
static func room() -> float:
	if _room >= 0.0:
		return _room
	var digit: String = "0"
	for i: int in 10:
		if FrameInk.of(str(i)) > FrameInk.of(digit):
			digit = str(i)
	var time: String = digit + digit + ":" + digit + digit
	for note: String in NOTES:
		var counting: bool = note.ends_with(" ")
		_room = maxf(_room, ink(note + time if counting else note))
	return _room


## Shows [param note] at the right of the second row of [param plate] (the place plate, in the
## frame's pixels), [param beside] UI pixels short of its end (the room the [DraughtMark] takes
## there), its line along the plate's foot [param filled] (0 to 1) filled while it counts, and
## keeps [param next] for the tooltip.
func show_road(
	note: String, next: String, filled: float, plate: Rect2, beside: float = 0.0
) -> void:
	next_text = next
	_progress = filled
	if note == _note and plate == _plate and beside == _beside:
		_fill()
		return
	_note = note
	_plate = plate
	_beside = beside
	var counting: bool = note.contains(" in ")
	var words: String = note
	var time: String = ""
	if counting:
		var cut: int = note.rfind(" ") + 1
		words = note.substr(0, cut)
		time = note.substr(cut)
	WindowText.set_text(note_label, note)
	note_label.visible_characters = words.length() if counting else -1
	WindowText.set_text(time_label, time)
	time_label.visible = counting
	visible = not note.is_empty()
	var width: float = ink(note)
	var right: float = plate.end.x - PlacePanel.PAD - beside
	position = Vector2(right - width, plate.position.y + PlacePanel.LINE_Y)
	size = Vector2(width, UiText.LINE_HEIGHT)
	note_label.position = Vector2.ZERO
	time_label.position = Vector2(FrameInk.of(words) + UiText.SPACING, 0.0)
	bar.visible = counting
	bar.position = Vector2(plate.position.x + 1.0, plate.end.y - 1.0 - LINE) - position
	bar.size = Vector2(maxf(plate.size.x - 2.0, 0.0), LINE)
	var line := Rect2(Vector2.ZERO if bar.visible else -Vector2.ONE, bar.size)
	if line != _line:
		_line = line
		_filled = -1
	_fill()


## The line's fill: gold, the road to something gained.
func bar_colour() -> Color:
	return UiColours.colour(UiColours.GOLD)


## The share of the line filled, as last shown.
func progress() -> float:
	return _progress


## How many whole pixels of the line are filled, as last drawn.
func filled_pixels() -> int:
	return _filled


## The countdown's tooltip says what decides what happens next, then what comes next.
func add_tips(tips: UiTip) -> void:
	tips.attach(self, _tip)


func _tip() -> String:
	if _note == "Holding":
		return reason
	var first: String = reason
	if _note.begins_with("Further in"):
		first = "Time left until Auto takes the party a stage further."
	elif bar.visible:
		first = "Time left until this stage is safe."
	elif next_text.begins_with("staying"):
		first = "Safe, and Auto is off: the party stays until Auto is on or the target is further."
	if next_text.is_empty():
		return first
	if next_text == HudFrame.holding_next():
		return "%s %s" % [first, reason]
	return "%s %s." % [first, UiFormat.capital(next_text)]


## Draws the line again when its filled length is another whole pixel.
func _fill() -> void:
	var filled: int = 0
	if bar.visible:
		filled = int(roundf(bar.size.x * clampf(_progress, 0.0, 1.0)))
		if _progress > 0.0:
			filled = maxi(filled, 1)
	if filled != _filled:
		_filled = filled
		bar.queue_redraw()


func _draw_bar() -> void:
	var fill: Color = bar_colour()
	UiBar.draw_bar(bar, Rect2(Vector2.ZERO, bar.size), _progress, fill, fill, fill)
