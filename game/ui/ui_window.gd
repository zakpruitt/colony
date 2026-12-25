class_name UiWindow
extends PanelContainer
## A window on the UI layer: a title bar with its name in bold, its key in a key cap
## ([member key_cap]) and a quiet close button, over its [member content]. It is dragged by the
## title bar and kept so the bar never leaves the room;
## [UiWindows] keeps the windows' order (a click anywhere brings one to the front), closes the
## front one on [kbd]Esc[/kbd] and remembers where each was. A window stops every click on it, so
## nothing under it (the world, the frame of the screen, another window) hears one. It never
## pauses the game.

## Emitted when the window opens or closes.
signal open_changed(window: UiWindow)
## Emitted when a drag of the title bar ends.
signal moved(window: UiWindow)

## UI pixels of the title bar that are always kept inside the room, left and right.
const KEEP_SHOWN: float = 48.0
## Seconds a window takes to ease open, and to ease closed.
const OPEN_SECONDS: float = 0.12
const CLOSE_SECONDS: float = 0.08
## UI pixels below its place a window opening starts from, and one closing sinks to.
const RISE: float = 6.0
const SINK: float = 4.0
## UI pixels between the title and its key cap.
const CAP_GAP: float = 6.0

## False to open and close every window in one frame (tests turn it off; the game leaves it on).
static var eases: bool = true

## The window's name in the settings file and to [UiWindows].
var window_id: StringName
## The name in its title bar.
var title: String = "":
	set(value):
		title = value
		if title_label != null:
			title_label.text = value
			_place_cap()
## The one word for the window wherever it is named beside others: on its button on
## the bar, in the help's key list and in tooltips ([code]Camp[/code] for a window titled
## [code]Camp upgrades[/code]). Given where the window is made; "" for a window that has none.
var short_name: String = ""
## What the window shows, under the title bar.
var content: Control
## Where a new game puts the window, its top-left corner in UI pixels.
var default_place: Vector2 = Vector2.ZERO
## True once the player has put the window somewhere (or a saved place was put back): until then
## it follows [member default_place] when the room changes.
var placed: bool = false
## The key that opens and closes it, as the help list names it ([code]"H"[/code]); its code.
var key_hint: String = ""
var keycode: Key
## Its picture on the button bar.
var icon: Texture2D
## A count the button bar shows on the window's button as a gold marker (the shop's upgrades
## the party can pay for, the map's areas opened since it was last open); 0 shows none.
## The window's content tells it ([signal WindowContent.badge_changed]).
var badge: int = 0
## False for a window with no button on the bar (a hero's window opens from its frame).
var on_bar: bool = true

var title_bar: PanelContainer
var title_label: Label
var close_button: UiButton
## The key beside the title, in a key cap; null for a window with no key.
var key_cap: Control
## What the close button's tooltip says: the keys that close the window.
var close_tip: String = ""

var _dragging: bool = false
## Where in the title bar the drag took hold, in its own UI pixels.
var _grab: Vector2 = Vector2.ZERO
## The room the window is kept in.
var _room: Vector2 = Vector2(UiRoot.MIN_ROOM)
## True while a fit to the content's new size waits for the end of the frame.
var _refit_waiting: bool = false
## True from [method open] until [method close]; a window closing still shows until its ease ends.
var _open: bool = false
var _closing: bool = false
## How far below its place the window is drawn now, and the ease running: its seconds so far and
## in all (0: none), and the look it eases from and to (how far below, and how opaque).
var _below: float = 0.0
var _ease_time: float = 0.0
var _ease_seconds: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO


func _init(
	id: StringName, window_title: String, body: Control, key_label: String = "", key: int = 0
) -> void:
	window_id = id
	name = "Window_%s" % id
	theme_type_variation = UiTheme.WINDOW
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	key_hint = key_label
	keycode = key as Key
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	title_bar = PanelContainer.new()
	title_bar.name = "TitleBar"
	title_bar.theme_type_variation = UiTheme.TITLE_BAR
	title_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	title_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	title_bar.gui_input.connect(_on_title_input)
	column.add_child(title_bar)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	title_bar.add_child(row)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.theme_type_variation = UiTheme.TITLE
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title_label)
	if not key_label.is_empty():
		key_cap = KeyCap.new(key_label)
		title_label.add_child(key_cap)
		title_label.resized.connect(_place_cap)
	close_tip = "Close (%s or Esc)" % key_label if not key_label.is_empty() else "Close (Esc)"
	close_button = UiButton.new("x")
	close_button.name = "Close"
	close_button.quiet = true
	close_button.pressed.connect(close)
	row.add_child(close_button)
	var margin := MarginContainer.new()
	margin.name = "Body"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, UiTheme.WINDOW_PAD)
	column.add_child(margin)
	content = body
	var told: WindowContent = body as WindowContent
	if told != null:
		badge = told.badge()
		told.badge_changed.connect(_on_badge_changed.unbind(1))
	margin.add_child(body)
	# A window grows and shrinks with what it shows (the tally's open line).
	body.minimum_size_changed.connect(_refit_later)
	title = window_title


func _on_badge_changed() -> void:
	badge = (content as WindowContent).badge()


func _gui_input(event: InputEvent) -> void:
	# A click on the window's body that nothing in it took still stops here.
	if event is InputEventMouseButton:
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_INTERNAL_PROCESS:
		ease_by(get_process_delta_time())
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		# Shown or hidden by other means than open and close, the window is that at once.
		if not visible:
			_open = false
			_closing = false
			_rest()
		elif not _closing:
			_open = true


## Shows the window where it was last, easing in when it may ([method _eases_now]); from a close
## still easing, it eases back from the look it has.
func open() -> void:
	if _open:
		return
	var from_shown: bool = visible
	_open = true
	_closing = false
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	visible = true
	if not _eases_now():
		_rest()
	elif from_shown:
		_start_ease(Vector2(_below, modulate.a), Vector2(0.0, 1.0), OPEN_SECONDS)
	else:
		_start_ease(Vector2(RISE, 0.0), Vector2(0.0, 1.0), OPEN_SECONDS)
	open_changed.emit(self)


## Closes the window: at once no longer open, front or taking clicks; it eases out and hides
## when it may ([method _eases_now]), else hides now. A drag still held ends first, where it is.
func close() -> void:
	if not _open:
		return
	_end_drag()
	_open = false
	if visible and _eases_now():
		_closing = true
		mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		_start_ease(Vector2(_below, modulate.a), Vector2(SINK, 0.0), CLOSE_SECONDS)
	else:
		visible = false
	open_changed.emit(self)


## True from [method open] until [method close], easing or not.
func is_open() -> bool:
	return _open


## True from a close until the ease ends and the window is hidden.
func is_closing() -> bool:
	return _closing


## How far below its place the window is drawn now (0 at rest), for tests.
func drawn_below() -> float:
	return _below


## Moves the ease running on by [param delta] seconds (none: nothing); at its end the window
## rests, hidden if it was closing. Called every frame while easing; tests call it.
func ease_by(delta: float) -> void:
	if _ease_seconds <= 0.0:
		return
	_ease_time = minf(_ease_time + delta, _ease_seconds)
	var share: float = _ease_time / _ease_seconds
	var eased: float = 1.0 - (1.0 - share) * (1.0 - share)
	var look: Vector2 = _from.lerp(_to, eased)
	_below = look.x
	modulate.a = look.y
	_draw_lowered()
	if _ease_time < _ease_seconds:
		return
	var hiding: bool = _closing
	_rest()
	if hiding:
		visible = false


## Shows the window in front ([param in_front]: the [constant UiTheme.WINDOW] look, a bone title)
## or behind another (the [constant UiTheme.WINDOW_BACK] look, a soft title). [UiWindows] calls it
## as the order changes.
func show_front(in_front: bool) -> void:
	var look: StringName = UiTheme.WINDOW if in_front else UiTheme.WINDOW_BACK
	if theme_type_variation != look:
		theme_type_variation = look
	WindowText.set_colour(title_label, UiColours.BONE if in_front else UiColours.SOFT)


## True when an open or a close now eases: [member eases] is on, and the window is neither one put
## back as play starts nor opened while the world catches up.
func _eases_now() -> bool:
	if not eases or not is_inside_tree():
		return false
	var holder: UiWindows = get_parent() as UiWindows
	if holder == null:
		return true
	if holder.is_opening_waiting():
		return false
	return holder.world == null or not holder.world.catching_up()


## Starts easing from the look [param from] to [param to] (each how far below its place, how
## opaque) over [param seconds], showing the first look now.
func _start_ease(from: Vector2, to: Vector2, seconds: float) -> void:
	_from = from
	_to = to
	_ease_time = 0.0
	_ease_seconds = seconds
	set_process_internal(true)
	ease_by(0.0)


## Ends any ease: the window at its place, opaque, doing no work in a frame.
func _rest() -> void:
	var lowered: bool = _below != 0.0
	_ease_seconds = 0.0
	_ease_time = 0.0
	_below = 0.0
	_closing = false
	modulate.a = 1.0
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	set_process_internal(false)
	if lowered:
		_draw_lowered()


## Draws the window [member _below] pixels under its place, rounded to whole UI pixels so its
## text does not shimmer, its controls' places unmoved (the
## engine puts the transform back whenever the window moves; the ease sets it again each frame).
func _draw_lowered() -> void:
	if is_inside_tree():
		var drawn: Transform2D = get_transform().translated(Vector2(0.0, roundf(_below)))
		RenderingServer.canvas_item_set_transform(get_canvas_item(), drawn)


## Keeps the key cap [constant CAP_GAP] pixels after the title's last letter, level with its line,
## and the title wide enough for both.
func _place_cap() -> void:
	if key_cap == null or title_label == null:
		return
	var ink: float = UiText.width(title, true) - UiText.SPACING
	var wide: float = ink + CAP_GAP + key_cap.size.x
	if title_label.custom_minimum_size.x != wide:
		title_label.custom_minimum_size.x = wide
	var line_top: float = floorf((title_label.size.y - UiText.LINE_HEIGHT) / 2.0)
	key_cap.position = Vector2(ink + CAP_GAP, line_top - 2.0)


## True while its title bar is being dragged.
func is_dragging() -> bool:
	return _dragging


## The window's size as its content asks, in whole UI pixels.
func fit_size() -> void:
	_refit_waiting = false
	reset_size()
	size = get_combined_minimum_size().ceil()


## Fits the window to its content once this frame's changes are made, keeping its top-left
## corner, and keeps its title bar in the room.
func _refit_later() -> void:
	if _refit_waiting:
		return
	_refit_waiting = true
	_refit.call_deferred()


func _refit() -> void:
	if not _refit_waiting:
		return
	fit_size()
	keep_in(_room)


## Moves the window to [param place] (rounded to whole UI pixels), then back inside
## [param room] as [method keep_in] does.
func place_at(place: Vector2, room: Vector2) -> void:
	position = place.round()
	keep_in(room)


## Moves the window wholly inside [param room] (the window was resized), as far as it fits: a
## window wider or taller than the room keeps its top-left corner in it. The title bar is then
## inside too, as [method keep_in] asks.
func fit_in(room: Vector2) -> void:
	_room = room
	position = (
		Vector2(
			clampf(position.x, 0.0, maxf(room.x - size.x, 0.0)),
			clampf(position.y, 0.0, maxf(room.y - size.y, 0.0))
		)
		. round()
	)
	keep_in(room)


## Keeps the title bar inside [param room] while the window is dragged: all of it top to bottom,
## and at least [constant KEEP_SHOWN] pixels of it left to right.
func keep_in(room: Vector2) -> void:
	_room = room
	var column: Control = title_bar.get_parent() as Control
	var bar_bottom: float = column.position.y + title_bar.position.y + title_bar.size.y
	if title_bar.size.y <= 0.0:
		bar_bottom = 24.0
	var shown: float = minf(KEEP_SHOWN, size.x)
	position = (
		Vector2(
			clampf(position.x, shown - size.x, maxf(room.x - shown, shown - size.x)),
			clampf(position.y, 0.0, maxf(room.y - bar_bottom, 0.0))
		)
		. round()
	)


## Ends the drag, if one is held: the window's place is now one the player chose.
func _end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	placed = true
	moved.emit(self)


func _on_title_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_dragging = true
			_grab = button.position
		else:
			_end_drag()
		title_bar.accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		position += motion.position - _grab
		keep_in(_room)
		title_bar.accept_event()


## A key in a cap beside a window's title, painted as a [UiButton]'s ([method UiButton.paint_cap]):
## [code]soft[/code] on [code]fill[/code] in an [code]edge[/code] border, two pixels of it below.
class KeyCap:
	extends Control

	## The key's letter.
	var letter: String
	## What the last draw painted, for tests, as a [UiButton] records its own: the cap's box and
	## its face inside the edge, in the cap's own pixels, and the edge's, face's and letter's colours.
	var cap_drawn: Rect2 = Rect2()
	var cap_face: Rect2 = Rect2()
	var cap_edge: Color
	var cap_fill: Color
	var key_colour: Color

	func _init(key: String) -> void:
		letter = key
		name = "Key"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var wide: float = UiText.width(key) - UiText.SPACING + 2.0 * (UiButton.CAP_PAD + 1)
		size = Vector2(wide, UiText.LINE_HEIGHT + 2.0)

	func _draw() -> void:
		cap_drawn = Rect2(Vector2.ZERO, size)
		cap_edge = UiColours.colour(UiColours.EDGE)
		cap_fill = UiColours.colour(UiColours.FILL)
		key_colour = UiColours.colour(UiColours.SOFT)
		var colours := PackedColorArray([cap_edge, cap_fill, key_colour])
		cap_face = UiButton.paint_cap(self, cap_drawn, UiButton.CAP_PAD, letter, colours)
