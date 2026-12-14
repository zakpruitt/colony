class_name AbilityNode
extends Control
## One place on a four-ability hero's Talents tab ([HeroAbilitiesTab]): an ability at the head of
## its column, or one of its augments in a row under it.
##
## A head is the ability's picture at its own size in a 28x28 box ([constant SLOT]) as on the
## hero's frame, its name in bold in the class's colour beside it and a status line under the
## name in [code]soft[/code] ([method set_status]). A row is [constant ROW_HEIGHT] tall: a small
## square mark ([constant MARK]) and the augment's name beside it. A name wider than its room
## takes more lines, broken at spaces and inside a word too long for a line ([method broken]),
## never cut.
##
## Four states ([enum State]), told apart by more than colour (docs/style-bible.md, "The UI in
## Deepglow"): taken (the name [code]bone[/code], the mark's border and a tick in the class's
## colour), open (the hero can buy it now: the name and the mark's border [code]gold[/code], a
## [code]>[/code] after the name that blinks), open with no point to spend (a steady
## [code]bone[/code] border) and closed (the name [code]faint[/code], a panel's border, a
## padlock; a head's picture barely there). A node bought flashes its row from
## [code]gold_hot[/code] to its resting colour over [constant BOUGHT_SECONDS] ([method bought]).
## The node is the width it is made with and as tall as its lines; a left click anywhere on it
## emits [signal clicked]. It reads nothing itself: its tab sets its state and runs its blink.

## A left click on the node.
signal clicked(node_id: StringName)

## How a node stands for the hero.
enum State { TAKEN, OPEN, OPEN_NO_POINT, CLOSED }

## A head's box: a 16x16 picture at its own size in its middle.
const SLOT: Vector2 = Vector2(28, 28)
const PICTURE: Vector2 = Vector2(16, 16)
## A row's height for a name on one line, and the pixels above and below its line.
const ROW_HEIGHT: float = UiTheme.BUTTON_HEIGHT - 2.0
const ROW_PAD: float = floorf((ROW_HEIGHT - UiText.LINE_HEIGHT) / 2.0)
## A row's mark, and the gap between it (or a head's box) and the name.
const MARK: Vector2 = Vector2(9, 9)
const MARK_GAP: float = 4.0
const HEAD_GAP: float = 6.0
## The blinking mark after a name the hero can buy now, the gap before it and the room kept for
## both when a name is broken into lines.
const CARET: String = ">"
const CARET_GAP: float = 3.0
const CARET_ROOM: float = 10.0
## A head's badge, at its box's bottom right: the tick or the padlock.
const BADGE: Vector2 = Vector2(9, 9)
## Seconds a node bought flashes its row, from [code]gold_hot[/code] to its resting colour.
const BOUGHT_SECONDS: float = 0.4
## How much of [code]gold_hot[/code] washes the row at the start of the flash, over
## [code]fill[/code].
const BOUGHT_WASH: float = 0.25
## How much of a closed head's picture shows.
const CLOSED_TINT: Color = Color(0.25, 0.25, 0.25)
## How much of the class's colour washes the inside of a taken mark, over [code]fill[/code], and
## of the class's colour a known head's border is, over [code]edge[/code].
const TAKEN_SHARE: float = 0.16
const HEAD_EDGE_SHARE: float = 0.45
## The border's colour open.
const OPEN: StringName = UiColours.GOLD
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
## A row's name's colour in each state; a head's name is its class's.
const NAME_COLOURS: Dictionary[State, StringName] = {
	State.TAKEN: UiColours.BONE,
	State.OPEN: UiColours.GOLD,
	State.OPEN_NO_POINT: UiColours.BONE,
	State.CLOSED: UiColours.FAINT,
}

## The node's id: the ability's for a head, [code]<ability id>.<augment id>[/code] for a row.
var node_id: StringName
## True for an ability's head, false for an augment's row.
var head: bool = false
## The name, and under a head's name its status ([code]Known[/code], [code]Learn: 1 point[/code]).
var name_label: Label
var status_label: Label
## The [constant CARET] after a row's name, shown in the whole half of an open row's blink.
var caret_label: Label
## A head's picture, in its box (null for a row).
var picture: TextureRect

## The share of [code]gold_hot[/code] the row was last drawn washed in: 0 with no flash.
var wash_painted: float = 0.0
var _state: State = State.CLOSED
## The name of the hero's class's colour: a taken node's border, tick and wash, and a head's name.
var _tint: StringName = UiColours.BONE
## Seconds left of the flash of a node just bought.
var _bought: float = 0.0


## A node for [param id], named [param title], [param width] UI pixels wide: a head when
## [param is_head], in the UI colour [param tint], its hero's class's.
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
	var room: float = width - words_x - (0.0 if head else CARET_ROOM)
	name_label = WindowText.label("Name", "", UiColours.BONE, head)
	var lines: Array[String] = broken(title, room, head)
	WindowText.set_text(name_label, "\n".join(PackedStringArray(lines)))
	name_label.position = Vector2(words_x, 0.0 if head else ROW_PAD)
	add_child(name_label)
	var tall: float = name_label.size.y + 2.0 * ROW_PAD
	if head:
		picture = TextureRect.new()
		picture.name = "Picture"
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = ((SLOT - PICTURE) / 2.0).floor()
		picture.size = PICTURE
		picture.texture = UiIcon.picture(id)
		add_child(picture)
		status_label = WindowText.label("Status", "", UiColours.SOFT)
		status_label.position = Vector2(words_x, name_label.size.y)
		add_child(status_label)
		tall = maxf(SLOT.y, name_label.size.y + UiText.LINE_HEIGHT)
	else:
		caret_label = WindowText.label("Caret", CARET, OPEN)
		var last: String = lines[lines.size() - 1] if not lines.is_empty() else ""
		caret_label.position = Vector2(
			words_x + UiText.width(last) - UiText.SPACING + CARET_GAP,
			name_label.position.y + name_label.size.y - UiText.LINE_HEIGHT
		)
		caret_label.visible = false
		add_child(caret_label)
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
	_apply()


## How the node stands now.
func state() -> State:
	return _state


## True while the node calls for a click: it is open and the hero has a point to spend.
func is_pulsing() -> bool:
	return _state == State.OPEN


## Shows [param text] in the UI colour [param colour] on a head's status line.
func set_status(text: String, colour: StringName) -> void:
	if status_label == null:
		return
	WindowText.set_text(status_label, text)
	WindowText.set_colour(status_label, colour)


## The node was just bought: its row flashes from [code]gold_hot[/code] to its resting colour
## over [constant BOUGHT_SECONDS].
func bought() -> void:
	_bought = BOUGHT_SECONDS
	_apply()


## Ends a flash at once: the row at its resting colour, as when the tab hides mid-flash.
func settle() -> void:
	if _bought > 0.0:
		_bought = 0.0
		_apply()


## Runs the flash of a node bought on by [param delta] seconds, and blinks an open row's
## [constant CARET] on the frame's clock ([method FramePiece.blink_dim]), with everything else
## on screen that blinks.
func advance(delta: float) -> void:
	if _bought > 0.0:
		_bought -= delta
		if _bought <= 0.0001:
			_bought = 0.0
		_apply()
	if caret_label != null:
		var showing: bool = _state == State.OPEN and not FramePiece.blink_dim()
		if caret_label.visible != showing:
			caret_label.visible = showing


## The name of the colour of the mark's or box's edge now: the class's taken, gold open, bone
## open with no point, a panel's edge closed.
func frame_colour() -> StringName:
	match _state:
		State.TAKEN:
			return _tint
		State.OPEN:
			return OPEN
		State.OPEN_NO_POINT:
			return UiColours.BONE
	return UiColours.EDGE


## The slot (a head) or the mark (a row), in the node's own pixels.
func mark_rect() -> Rect2:
	if head:
		return Rect2(Vector2.ZERO, SLOT)
	var line_top: float = ROW_PAD + floorf((UiText.LINE_HEIGHT - MARK.y) / 2.0)
	return Rect2(Vector2(0, line_top), MARK)


## The name of the colour a taken node is lit in: its hero's class's.
func fill_colour() -> StringName:
	return _tint


## The colour inside the mark or box now: a wash of the class's colour taken, a head's
## [code]mid[/code], else a panel's fill.
func inside_colour() -> Color:
	if _state == State.TAKEN and not head:
		return UiColours.over(_tint, TAKEN_SHARE)
	return UiColours.colour(UiColours.MID if head else UiColours.FILL)


## True when the node shows a tick (it is taken).
func has_tick() -> bool:
	return _state == State.TAKEN


## True when the node shows a padlock (it is closed).
func has_lock() -> bool:
	return _state == State.CLOSED


## True when a row carries the blinking [constant CARET]: the hero can buy it now.
func has_caret() -> bool:
	return caret_label != null and _state == State.OPEN


## True while the [constant CARET] shows (the whole half of its blink).
func caret_shown() -> bool:
	return caret_label != null and caret_label.visible


## The colour of the tick.
func tick_colour() -> Color:
	return UiColours.colour(_tint)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		clicked.emit(node_id)


func _draw() -> void:
	wash_painted = BOUGHT_WASH * _bought / BOUGHT_SECONDS
	if wash_painted > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), UiColours.over(&"gold_hot", wash_painted))
	var box: Rect2 = mark_rect()
	var edge: Color = UiColours.colour(frame_colour())
	if head and _state == State.TAKEN:
		edge = UiColours.over(_tint, HEAD_EDGE_SHARE, UiColours.EDGE)
	draw_rect(box, edge)
	draw_rect(box.grow(-1.0), inside_colour())
	if _state != State.TAKEN and _state != State.CLOSED:
		return
	if head:
		if _state == State.TAKEN:
			return  # a known ability's box is enough
		# The padlock at the box's corner, on the panel's fill so it reads over the picture.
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


## The name of the name's colour at rest: a head's class's, a row's by its state.
func _name_colour() -> StringName:
	return _tint if head else NAME_COLOURS[_state]


## Shows the state: the name's colour (passing from [code]gold_hot[/code] to its resting colour
## over a flash: the text is [code]white[/code] and tinted the mix while it flashes), a head's
## picture dimmed when closed, the caret, and the marks.
func _apply() -> void:
	var rest: StringName = _name_colour()
	if _bought > 0.0:
		WindowText.set_colour(name_label, UiColours.WHITE)
		var hot: Color = UiColours.colour(&"gold_hot")
		name_label.self_modulate = UiColours.colour(rest).lerp(hot, _bought / BOUGHT_SECONDS)
	else:
		WindowText.set_colour(name_label, rest)
		if name_label.self_modulate != Color.WHITE:
			name_label.self_modulate = Color.WHITE
	if picture != null:
		picture.modulate = CLOSED_TINT if _state == State.CLOSED else Color.WHITE
	if caret_label != null and _state != State.OPEN and caret_label.visible:
		caret_label.visible = false
	queue_redraw()
