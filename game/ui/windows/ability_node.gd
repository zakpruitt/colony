class_name AbilityNode
extends Control
## One place on a four-ability hero's Talents tab ([HeroAbilitiesTab]): an ability at the head of
## its column, or one of its augments in a row under it.
##
## A head is the ability's picture at twice its size in a square frame ([constant SLOT]), its
## name in bold beside it and a status line under the name ([method set_status]). A row is a
## small square mark ([constant MARK]) and the augment's name beside it. A name wider than its
## room takes more lines, broken at spaces and inside a word too long for a line
## ([method broken]), never cut.
##
## Four states ([enum State]), told apart by more than colour (docs/style-bible.md, "The UI in
## Deepglow"): taken (a border of the hero's class's colour, a wash of it inside, and a tick),
## open (a gold border that blinks, the name in gold), open with no point to spend (a steady
## bone border) and closed (dark, a panel's border, its picture barely there and a padlock). The
## node is the width it is made with and as tall as its lines; a left click anywhere on it emits
## [signal clicked]. It reads nothing itself: its tab sets its state and runs its blink.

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
## Seconds of one blink of an open node: its whole half, then its dim half.
const PULSE_SECONDS: float = 1.2
## How much of a closed head's picture shows.
const CLOSED_TINT: Color = Color(0.25, 0.25, 0.25)
## How much of the class's colour washes the inside of a taken node, over [code]fill[/code].
const TAKEN_SHARE: float = 0.16
## The border's colour open: whole, and in the dim half of its blink.
const OPEN: StringName = UiColours.GOLD
const OPEN_DIM: StringName = &"gold_dim"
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
## The name's colour in each state; a taken head's is its class's.
const NAME_COLOURS: Dictionary[State, StringName] = {
	State.TAKEN: UiColours.BONE,
	State.OPEN: UiColours.GOLD,
	State.OPEN_NO_POINT: UiColours.BONE,
	State.CLOSED: UiColours.SOFT,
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
## The name of the hero's class's colour: a taken node's border and wash.
var _tint: StringName = UiColours.BONE


## A node for [param id], named [param title], [param width] UI pixels wide: a head when
## [param is_head], taken in the UI colour [param tint], its hero's class's.
func _init(
	id: StringName, title: String, is_head: bool, width: float, tint: StringName = UiColours.BONE
) -> void:
	node_id = id
	head = is_head
	_tint = tint
	name = "Node_%s" % id
	mouse_filter = Control.MOUSE_FILTER_PASS  # the wheel goes on to the window's scroll
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var words_x: float = (SLOT.x + HEAD_GAP) if head else (MARK.x + MARK_GAP)
	name_label = WindowText.label("Name", "", UiColours.BONE, head)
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
		status_label = WindowText.label("Status", "", UiColours.SOFT)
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


## Shows [param text] in the UI colour [param colour] on a head's status line.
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


## The name of the colour of the frame's edge now: the class's taken, gold open (its dim on
## the blink's second half), bone open with no point, a panel's edge closed.
func frame_colour() -> StringName:
	match _state:
		State.TAKEN:
			return _tint
		State.OPEN:
			return OPEN if _time < PULSE_SECONDS / 2.0 else OPEN_DIM
		State.OPEN_NO_POINT:
			return UiColours.BONE
	return UiColours.EDGE


## The slot (a head) or the mark (a row), in the node's own pixels.
func mark_rect() -> Rect2:
	if head:
		return Rect2(Vector2.ZERO, SLOT)
	return Rect2(Vector2(0, floorf((UiText.LINE_HEIGHT - MARK.y) / 2.0)), MARK)


## The name of the colour a taken node is lit in: its hero's class's.
func fill_colour() -> StringName:
	return _tint


## The colour inside the frame now: a wash of the class's colour taken, else a panel's fill.
func inside_colour() -> Color:
	if _state == State.TAKEN:
		return UiColours.over(_tint, TAKEN_SHARE)
	return UiColours.colour(UiColours.FILL)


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
	draw_rect(box, UiColours.colour(frame_colour()))
	draw_rect(box.grow(-1.0), inside_colour())
	if _state != State.TAKEN and _state != State.CLOSED:
		return
	if head:
		# The badge at the slot's corner, on the panel's fill so it reads over the picture.
		var badge := Rect2(box.end - BADGE - Vector2.ONE, BADGE)
		draw_rect(badge, UiColours.colour(UiColours.FILL))
		_draw_sign(badge)
	else:
		_draw_sign(box)


## The tick (taken, in the class's colour) or the padlock (closed) in [param box].
func _draw_sign(box: Rect2) -> void:
	var taken: bool = _state == State.TAKEN
	var cells: Array[String] = TICK if taken else LOCK
	var at: Vector2 = box.position + (box.size - Vector2(cells[0].length(), cells.size())) / 2.0
	at = at.floor()
	for y: int in cells.size():
		for x: int in cells[y].length():
			var symbol: String = cells[y][x]
			if symbol == ".":
				continue
			var colour: StringName = _tint
			if not taken:
				colour = UiColours.FILL if symbol == "k" else UiColours.FAINT
			draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), UiColours.colour(colour))


## Shows the state: the name's colour, a head's picture dimmed when closed, and the frame.
func _apply() -> void:
	var named: StringName = NAME_COLOURS[_state]
	if head and _state == State.TAKEN:
		named = _tint
	WindowText.set_colour(name_label, named)
	if picture != null:
		picture.modulate = CLOSED_TINT if _state == State.CLOSED else Color.WHITE
	queue_redraw()
