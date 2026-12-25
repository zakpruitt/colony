class_name UiWindows
extends Control
## The windows on the UI layer: any number open at once, overlapping, in an
## order. A press anywhere on a window (never a turn of the wheel) brings it to the front before
## what was pressed acts;
## [kbd]Esc[/kbd] closes the front window only; each window's key opens and closes it. When the
## room changes, a window the player never moved takes its default place for the new room, and one
## they did is moved wholly back in if it fits.
##
## Whether each window is open, and where it is if the player moved it, are kept in the settings
## file, beside the sound setting (the [SoundSettings] file, under [constant SETTINGS_KEY]), never
## in the save, and put back when the windows are next made; those that were open open once the
## away report has gone ([method open_waiting]). [method reset_places] puts every window back where
## a new game has it.
##
## The open window in front wears the front look and every other the look behind
## ([method UiWindow.show_front]), set again whenever a window opens, closes or is raised.

## Emitted when a window opens, closes or is moved, after it is saved.
signal changed

## The key the windows' places live under in the settings file.
const SETTINGS_KEY: String = "windows"
## The key, in a window's own entry, of which one it showed ([member showing]).
const SHOWING_KEY: String = "showing"
## What a turn of the wheel arrives as: a press of one of these, which raises no window.
const WHEEL: Array[MouseButton] = [
	MOUSE_BUTTON_WHEEL_UP,
	MOUSE_BUTTON_WHEEL_DOWN,
	MOUSE_BUTTON_WHEEL_LEFT,
	MOUSE_BUTTON_WHEEL_RIGHT,
]

## The world whose catching up opens and closes windows at once, with no ease; null for none.
var world: World
## What is drawn over every window and keeps its own clicks (the note after a defeat): a press on it
## raises nothing under it. Null for none.
var over: Control
## For a window that shows one of many (the bench's hero window), by its id: a call that answers
## which one, a whole number kept with its place, and one that is handed the number kept and brings
## that one back in it, answering false when it cannot. Such a window opens again only on a true.
var showing: Dictionary[StringName, Callable] = {}
var bring_back: Dictionary[StringName, Callable] = {}

var _ui: UiRoot
var _settings: SoundSettings
## The windows by id, and the ids in the order they were registered (the button bar's order).
var _windows: Dictionary[StringName, UiWindow] = {}
var _ids: Array[StringName] = []
var _room: Vector2 = Vector2(UiRoot.MIN_ROOM)
## True while saved places are being put back, so they are not saved again on the way.
var _restoring: bool = false
## Windows that were open last session, waiting to open until the game has started.
var _waiting: Array[StringName] = []
## True while [method open_waiting] opens them.
var _opening_waiting: bool = false
## The bar's windows opened since the room or the places last changed: one never moved opens
## again where it was.
var _opened: Dictionary[StringName, bool] = {}


func _init() -> void:
	name = "Windows"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	child_entered_tree.connect(_on_child_entered)


func _input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		var under: UiWindow = window_at(button.position)
		if under != null and not WHEEL.has(button.button_index) and not _is_over(button.position):
			raise(under)
		return
	if KeyBook.pressed(event, KEY_ESCAPE):
		var top: UiWindow = front()
		if top != null:
			top.close()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = KeyBook.fresh_key(event)
	if key == null:
		return
	for id: StringName in _ids:
		if _windows[id].keycode == key.keycode:
			toggle(id)
			get_viewport().set_input_as_handled()
			return


## Call once: [param ui] is the layer, [param settings] where places are kept (null: nowhere).
func setup(ui: UiRoot, settings: SoundSettings) -> void:
	_ui = ui
	_settings = settings
	_room = Vector2(ui.room())


## Adds [param added] (closed, at its [member UiWindow.default_place]), unless one with its id is
## already here.
func register(added: UiWindow) -> void:
	if _windows.has(added.window_id):
		return
	_windows[added.window_id] = added
	_ids.append(added.window_id)
	add_child(added)
	added.fit_size()
	added.place_at(added.default_place, _room)
	added.open_changed.connect(_on_window_changed)
	added.moved.connect(_on_window_changed)


## The window called [param id], or null.
func window(id: StringName) -> UiWindow:
	return _windows.get(id, null)


## Every window's id, in the order they were registered.
func ids() -> Array[StringName]:
	return _ids.duplicate()


## True while the window called [param id] is open.
func is_open(id: StringName) -> bool:
	var found: UiWindow = window(id)
	return found != null and found.is_open()


## Opens the window called [param id] and brings it to the front. One of the bar's never moved
## takes, the first time it opens in a room, the place [method UiRoot.first_place] works out
## then, as the frame and the other open windows stand; it stays there while open.
func open_window(id: StringName) -> void:
	var found: UiWindow = window(id)
	if found == null:
		return
	raise(found)
	var first: bool = not found.is_open() and not found.placed and not _opened.has(id)
	found.open()
	if first and found.on_bar and _ui != null:
		_opened[id] = true
		found.fit_size()  # opened, its content may ask another size
		var others: Array[UiWindow] = []
		for each: UiWindow in order():
			if each.is_open():
				others.append(each)
		found.default_place = _ui.first_place(found, others)
		found.place_at(found.default_place, _room)


## Closes the window called [param id].
func close_window(id: StringName) -> void:
	var found: UiWindow = window(id)
	if found != null:
		found.close()


## Closes every open window that covers any part of [param area], a rectangle in UI pixels.
func close_over(area: Rect2) -> void:
	for shown: UiWindow in order():
		if shown.is_open() and shown.get_global_rect().intersects(area):
			shown.close()


## Opens the window called [param id] if it is closed (at the front), closes it if it is open.
func toggle(id: StringName) -> void:
	if is_open(id):
		close_window(id)
	else:
		open_window(id)


## The open window in front of every other, or null when none is open.
func front() -> UiWindow:
	for index: int in range(get_child_count() - 1, -1, -1):
		var child: UiWindow = get_child(index) as UiWindow
		if child != null and child.is_open():
			return child
	return null


## The windows from the back to the front, open or not.
func order() -> Array[UiWindow]:
	var made: Array[UiWindow] = []
	for child: Node in get_children():
		if child is UiWindow:
			made.append(child as UiWindow)
	return made


## The front-most open window under [param at], a point in the viewport's coordinates (where
## input events are), or null.
func window_at(at: Vector2) -> UiWindow:
	for index: int in range(get_child_count() - 1, -1, -1):
		var child: UiWindow = get_child(index) as UiWindow
		if child == null or not child.is_open() or not child.is_visible_in_tree():
			continue
		var local: Vector2 = child.get_global_transform_with_canvas().affine_inverse() * at
		if Rect2(Vector2.ZERO, child.size).has_point(local):
			return child
	return null


## Brings [param window] in front of every other window.
func raise(window_to_raise: UiWindow) -> void:
	if (
		window_to_raise.get_parent() == self
		and window_to_raise.get_index() != get_child_count() - 1
	):
		move_child(window_to_raise, -1)
		_show_front()


## Puts every window back at its default place, worked out again (the open ones apart, as
## [method _place_unmoved] has them), and saves.
func reset_places() -> void:
	if _ui != null:
		_ui.place_defaults()  # from the frame as it stands now
	for id: StringName in _ids:
		_windows[id].placed = false
	_place_unmoved()
	save()
	changed.emit()


## Keeps every window inside a room of [param room] UI pixels (the window was resized).
func fit_room(room: Vector2i) -> void:
	_room = Vector2(room)
	size = _room
	for id: StringName in _ids:
		if _windows[id].placed:
			_windows[id].fit_in(_room)
	_place_unmoved()


## Puts every window the player never moved at its default place, but for the bar's open ones:
## those, from the back to the front, take [method UiRoot.first_place] again, clear of the windows
## placed before them, so open windows never land on one spot. Each closed one is worked out
## afresh as it next opens.
func _place_unmoved() -> void:
	_opened.clear()
	var settled: Array[UiWindow] = []
	var waiting: Array[UiWindow] = []
	for shown: UiWindow in order():
		if not _windows.has(shown.window_id):
			continue
		if not shown.placed and shown.on_bar and shown.is_open() and _ui != null:
			waiting.append(shown)
			continue
		if not shown.placed:
			shown.place_at(shown.default_place, _room)
		if shown.is_open():
			settled.append(shown)
	for shown: UiWindow in waiting:
		_opened[shown.window_id] = true
		shown.default_place = _ui.first_place(shown, settled)
		shown.place_at(shown.default_place, _room)
		settled.append(shown)


## Puts back each window's place, as the settings file has it, and notes which were open:
## [method open_waiting] opens them.
func restore() -> void:
	if _settings == null:
		return
	var kept: Variant = SettingsFile.read(_settings.file_path()).get(SETTINGS_KEY)
	var saved: Dictionary = kept if kept is Dictionary else {}
	_restoring = true
	for id: StringName in _ids:
		var entry: Variant = saved.get(String(id), null)
		if not entry is Dictionary:
			continue
		var place: Dictionary = entry
		var x: Variant = place.get("x", null)
		var y: Variant = place.get("y", null)
		if x is float and y is float:  # JSON numbers are floats
			var at := Vector2(x as float, y as float)
			_windows[id].place_at(at, _room)
			_windows[id].placed = true
		if place.get("open", false) != true or _waiting.has(id):
			continue
		if not bring_back.has(id) or _brought_back(id, place.get(SHOWING_KEY)):
			_waiting.append(id)
	_restoring = false


## True when window [param id] shows again the one that [param kept], from the settings file, names.
func _brought_back(id: StringName, kept: Variant) -> bool:
	return kept is float and bring_back[id].call(int(kept as float))  # JSON numbers are floats


## Opens the windows that were open last session, once, as play starts (under the away report,
## when there is one).
func open_waiting() -> void:
	var opening: Array[StringName] = _waiting.duplicate()
	_waiting.clear()
	_opening_waiting = true
	for id: StringName in opening:
		open_window(id)
	_opening_waiting = false


## True while [method open_waiting] is opening the windows left open last session.
func is_opening_waiting() -> bool:
	return _opening_waiting


## True when [param at], in the viewport's coordinates, is on what [member over] shows.
func _is_over(at: Vector2) -> bool:
	return over != null and over.is_visible_in_tree() and UiFormat.on_screen(over).has_point(at)


## True when [param at], in the viewport's coordinates (where input events are), is on an open
## window or the button bar: what lies under it must not answer the mouse there.
func covers(at: Vector2) -> bool:
	if window_at(at) != null:
		return true
	var bar: Control = _ui.bar if _ui != null else null
	if bar == null or not bar.is_visible_in_tree():
		return false
	var local: Vector2 = bar.get_global_transform_with_canvas().affine_inverse() * at
	return Rect2(Vector2.ZERO, bar.size).has_point(local)


## Writes every window's place, whether it is open and which one it shows ([member showing]) to the
## settings file, keeping everything else in it. Called on every such change the windows tell of;
## whoever has an open window show another one calls it.
func save() -> void:
	if _settings == null or _restoring:
		return
	var places: Dictionary = {}
	for id: StringName in _ids:
		var shown: UiWindow = _windows[id]
		var entry: Dictionary = {"open": shown.is_open() or _waiting.has(id)}
		if shown.placed:  # a window never moved takes the default of whatever room it is in
			entry["x"] = shown.position.x
			entry["y"] = shown.position.y
		if showing.has(id):
			entry[SHOWING_KEY] = showing[id].call()
		places[String(id)] = entry
	SettingsFile.keep(_settings.file_path(), SETTINGS_KEY, places)


func _on_window_changed(_window: UiWindow) -> void:
	save()
	changed.emit()


## Gives each window the front look or the look behind, as the order and what is open now say.
func _show_front() -> void:
	var top: UiWindow = front()
	for child: Node in get_children():
		var each: UiWindow = child as UiWindow
		if each != null:
			each.show_front(each == top)


## A window added (registered or not, as the away report is): its look follows the order, and its
## close button tells the keys that close it.
func _on_child_entered(child: Node) -> void:
	var added: UiWindow = child as UiWindow
	if added == null:
		return
	if not added.open_changed.is_connected(_on_open_changed):
		added.open_changed.connect(_on_open_changed)
	if _ui != null and _ui.tip != null:
		_ui.tip.attach(added.close_button, added.close_tip)
	_show_front()


func _on_open_changed(_window: UiWindow) -> void:
	_show_front()
