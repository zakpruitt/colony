class_name AbilityNode
extends Control
## One place on a four-ability hero's Talents tab ([HeroAbilitiesTab]): an ability at the head of
## its column, or one of its augments in a row under it.
##
## A head is the ability's picture at twice its size in a square frame ([constant SLOT]; with no
## picture, the frame is filled with the class's colour), its name in bold beside it and a status
## line under the name ([method set_status]). A row is a small square mark ([constant MARK]) and
## the augment's name beside it. A name wider than its room takes more lines, broken at spaces
## and inside a word too long for a line ([method broken]), never cut.
##
## Four states ([enum State]), told apart by more than colour: taken (a lit fill and a tick),
## open (a yellow frame pulsing to white and back), open with no point to spend (a steady yellow
## frame) and closed (a dim frame and a padlock). The node is the width it is made with and as tall
## as its lines; a left click anywhere on it emits [signal clicked]. It reads nothing itself: its
## tab sets its state and runs its pulse.

## A left click on the node.
signal clicked(node_id: StringName)

## How a node stands for the hero.
enum State { TAKEN, OPEN, OPEN_NO_POINT, CLOSED }

## A head's slot: a 16x16 picture at twice its size in a frame two pixels wide.
const SLOT: Vector2 = Vector2(36, 36)
## A row's mark, and the gap between it (or a head's slot) and the name.
const MARK: Vector2 = Vector2(9, 9)
const MARK_GAP: float = 4.0
const HEAD_GAP: float = 6.0
## A head's badge, at its slot's bottom right: the tick or the padlock.
const BADGE: Vector2 = Vector2(9, 9)
## Seconds of one pulse of an open node: its yellow half, then its white half.
const PULSE_SECONDS: float = 1.2
## How much of a closed head's picture shows.
const CLOSED_TINT: Color = Color(0.4, 0.4, 0.42)
## The tick, one pixel a cell, drawn in a 7x7 box: [code]#[/code] inked.
const TICK: Array[String] = [
	"......#",
	".....##",
	"#...##.",
	"##.##..",
	".###...",
	"..#....",
	".......",
]
## The padlock, one pixel a cell: [code]#[/code] its body and shackle, [code]k[/code] its keyhole.
const LOCK: Array[String] = [".###.", "#...#", "#####", "##k##", "#####"]
## The name's colour in each state.
const NAME_COLOURS: Dictionary[State, StringName] = {
	State.TAKEN: &"white",
	State.OPEN: &"yellow",
	State.OPEN_NO_POINT: &"silver",
	State.CLOSED: &"steel",
}

## The node's id: the ability's for a head, [code]<ability id>.<augment id>[/code] for a row.
var node_id: StringName
## True for an ability's head, false for an augment's row.
var head: bool = false
## The name, and under a head's name its status ([code]Known[/code], [code]Learn: 1 point[/code]).
var name_label: Label
var status_label: Label
## A head's picture, in its slot (null for a row).
var picture: TextureRect

var _state: State = State.CLOSED
var _time: float = 0.0
## The palette colour that fills a head's slot when it has no picture.
var _fill: StringName = &"night"


## A node for [param id], named [param title], [param width] UI pixels wide: a head when
## [param is_head], filled with the palette colour [param fill] when it has no picture.
func _init(
	id: StringName, title: String, is_head: bool, width: float, fill: StringName = &"night"
) -> void:
	node_id = id
	head = is_head
	_fill = fill
	name = "Node_%s" % id
	mouse_filter = Control.MOUSE_FILTER_PASS  # the wheel goes on to the window's scroll
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var words_x: float = (SLOT.x + HEAD_GAP) if head else (MARK.x + MARK_GAP)
	name_label = WindowText.label("Name", "", &"silver", head)
	var lines: Array[String] = broken(title, width - words_x, head)
	WindowText.set_text(name_label, "\n".join(PackedStringArray(lines)))
	name_label.position = Vector2(words_x, 0)
	add_child(name_label)
	var tall: float = name_label.size.y
	if head:
		picture = TextureRect.new()
		picture.name = "Picture"
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = Vector2(2, 2)
		picture.size = SLOT - Vector2(4, 4)
		picture.texture = UiIcon.picture(id)
		add_child(picture)
		status_label = WindowText.label("Status", "", &"steel")
		status_label.position = Vector2(words_x, tall)
		add_child(status_label)
		tall = maxf(SLOT.y, tall + UiText.LINE_HEIGHT)
	size = Vector2(width, tall)
	custom_minimum_size = size
	_apply()


## [param text] in lines no wider than [param width] UI pixels: wrapped at spaces, and a word too
## wide for a line of its own broken across lines, so a name is never cut.
static func broken(text: String, width: float, bold: bool) -> Array[String]:
	var lines: Array[String] = []
	for line: String in WindowText.wrap(text, width, bold):
		var rest: String = line
		while UiText.width(rest, bold) - UiText.SPACING > width and rest.length() > 1:
			var fits: int = rest.length() - 1
			while fits > 1 and UiText.width(rest.left(fits), bold) - UiText.SPACING > width:
				fits -= 1
			lines.append(rest.left(fits))
			rest = rest.substr(fits)
		lines.append(rest)
	return lines


## Shows the node in [param shown] state.
func show_state(shown: State) -> void:
	if shown == _state:
		return
	_state = shown
	_time = 0.0
	_apply()


## How the node stands now.
func state() -> State:
	return _state


## True while the node pulses: it is open and the hero has a point to spend.
func is_pulsing() -> bool:
	return _state == State.OPEN


## Shows [param text] in the palette colour [param colour] on a head's status line.
func set_status(text: String, colour: StringName) -> void:
	if status_label == null:
		return
	WindowText.set_text(status_label, text)
	WindowText.set_colour(status_label, colour)


## Runs an open node's pulse on by [param delta] seconds.
func advance(delta: float) -> void:
	if _state != State.OPEN:
		return
	var was: StringName = frame_colour()
	_time = fmod(_time + delta, PULSE_SECONDS)
	if was != frame_colour():
		queue_redraw()


## The palette colour of the frame's edge now: amber taken, yellow open (white on the pulse's
## second half), yellow open with no point, dusk closed.
func frame_colour() -> StringName:
	match _state:
		State.TAKEN:
			return &"amber"
		State.OPEN:
			return &"yellow" if _time < PULSE_SECONDS / 2.0 else &"white"
		State.OPEN_NO_POINT:
			return &"yellow"
	return &"dusk"


## The slot (a head) or the mark (a row), in the node's own pixels.
func mark_rect() -> Rect2:
	if head:
		return Rect2(Vector2.ZERO, SLOT)
	return Rect2(Vector2(0, floorf((UiText.LINE_HEIGHT - MARK.y) / 2.0)), MARK)


## The palette colour inside a head's frame when it has no picture: its class's.
func fill_colour() -> StringName:
	return _fill


## True when the node shows a tick (it is taken).
func has_tick() -> bool:
	return _state == State.TAKEN


## True when the node shows a padlock (it is closed).
func has_lock() -> bool:
	return _state == State.CLOSED


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		clicked.emit(node_id)


func _draw() -> void:
	var box: Rect2 = mark_rect()
	draw_rect(box, Palette.color(frame_colour()))
	var inner: Rect2 = box.grow(-1.0)
	if head:
		draw_rect(inner, Palette.color(&"ink"))
		inner = inner.grow(-1.0)
		var plain: StringName = _fill if picture.texture == null else &"night"
		draw_rect(inner, Palette.color(&"night" if _state == State.CLOSED else plain))
		if _state == State.TAKEN or _state == State.CLOSED:
			var badge := Rect2(box.end - BADGE, BADGE)
			_draw_sign(badge)
		return
	var fill: StringName = &"night"
	match _state:
		State.TAKEN:
			fill = &"amber"
		State.CLOSED:
			fill = &"ink"
	draw_rect(inner, Palette.color(fill))
	if _state == State.TAKEN or _state == State.CLOSED:
		_draw_sign(box)


## The tick (taken) or the padlock (closed) in [param box], on a fill of its own.
func _draw_sign(box: Rect2) -> void:
	var taken: bool = _state == State.TAKEN
	draw_rect(box, Palette.color(&"amber" if taken else &"ink"))
	var cells: Array[String] = TICK if taken else LOCK
	var at: Vector2 = box.position + (box.size - Vector2(cells[0].length(), cells.size())) / 2.0
	at = at.floor()
	for y: int in cells.size():
		for x: int in cells[y].length():
			var symbol: String = cells[y][x]
			if symbol == ".":
				continue
			var colour: StringName = &"ink"
			if not taken:
				colour = &"ink" if symbol == "k" else &"steel"
			draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Palette.color(colour))


## Shows the state: the name's colour, a head's picture dimmed when closed, and the frame.
func _apply() -> void:
	WindowText.set_colour(name_label, NAME_COLOURS[_state])
	if picture != null:
		picture.modulate = CLOSED_TINT if _state == State.CLOSED else Color.WHITE
	queue_redraw()
