class_name WindowContent
extends VBoxContainer
## What every window on the button bar shows: each is the content of a [UiWindow] on the UI
## layer, made by its [WindowEntry] (the shop, the map and the tally by the [Hud], so they hear
## the simulation from the start) and put in its window by [UiRoot]. Opening and closing go
## through the window and its [UiWindows], so the content opens at the front; without a window
## (a HUD on its own) it never opens.
##
## As it opens, by any way in (its key, its button on the bar, a goal, a saved window put back),
## it closes the "While you were away" report if [member closes_away] is set (but not as it opens
## under the report, left open last session), and [method _shown] lets it bring itself up to date.

## Emitted when what the window's tag on the button bar says changes: [param text], or "" for no
## tag.
signal badge_changed(text: String)

## The fewest lines a fitted scroll shows where it holds more ([method _fit_scroll]).
const FIT_LINES: int = 3

## True when its opening closes the away report: the shop, the map and the tally do; help, the
## journal and the orders open beside it.
var closes_away: bool = true
## True from the content's opening to its closing, so [method _shown] runs once per opening.
var _was_open: bool = false
## The count on the window's tag, as last told: 0 for none.
var _badge: int = 0
## True once a fitted scroll follows its window's moves and the room ([method _follow_room]).
var _following: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED:
		return
	var open_now: bool = is_open()
	if open_now and not _was_open:
		_was_open = true
		var holder: UiWindow = window()
		if holder != null and closes_away:
			AwayWindow.close_in(holder.get_parent() as UiWindows)
		_shown()
	elif not open_now and _was_open:
		_was_open = false
		_hidden()


## The window holding this content, or null.
func window() -> UiWindow:
	var node: Node = get_parent()
	while node != null and not node is UiWindow:
		node = node.get_parent()
	return node as UiWindow


## True while its window is open.
func is_open() -> bool:
	var holder: UiWindow = window()
	return holder != null and holder.is_open()


## Opens its window at the front.
func open() -> void:
	var holder: UiWindow = window()
	if holder == null:
		return
	var windows: UiWindows = holder.get_parent() as UiWindows
	if windows != null:
		windows.open_window(holder.window_id)
	else:
		holder.open()


## Closes its window.
func close() -> void:
	var holder: UiWindow = window()
	if holder != null:
		holder.close()


## Opens its window if it is closed, closes it if it is open.
func toggle() -> void:
	if is_open():
		close()
	else:
		open()


## Brings what it shows up to date and runs its animations on by [param _delta] seconds. Called
## every frame by whoever made it ([UiRoot], or the [Hud] for its own); tests call it.
func advance(_delta: float) -> void:
	pass


## The count on the window's tag on the bar, as last told: 0 for none. A window takes it as it is
## built, since the content may have told it before anything listened.
func badge() -> int:
	return _badge


## Puts [param count] on the window's tag on the bar (no tag for 0 or less), telling the bar only
## when it changes.
func _show_badge(count: int) -> void:
	var shown: int = maxi(count, 0)
	if shown == _badge:
		return
	_badge = shown
	badge_changed.emit(str(shown) if shown > 0 else "")


## Gives the content [param _tips], the tooltip it shares with the bar, for its controls.
func add_tips(_tips: UiTip) -> void:
	pass


## Called as the window opens: bring what it shows up to date.
func _shown() -> void:
	pass


## Called as the window closes.
func _hidden() -> void:
	pass


## A box called [param scroll_name] whose content scrolls up and down, never sideways, and lets the
## mouse through where nothing in it takes it.
static func scroll_box(scroll_name: String) -> ScrollContainer:
	var made := ScrollContainer.new()
	made.name = scroll_name
	made.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return made


## Makes [param scroll] as tall as [param tall], what it holds, as far as the room above the
## button bar lets its window grow ([constant HudFrame.FRAME_GAP] short of the bar's top); past
## that it scrolls. Never under [constant FIT_LINES] lines where it holds more: a window too low
## for that is as tall as at its default place, and may hang past the bar as any dragged window
## may. Sizes are known only once the window is themed, in the tree: a content calls it as it
## opens and as what it holds changes, and [method _fit] is called again when its window is
## moved or the room changes.
func _fit_scroll(scroll: ScrollContainer, tall: float) -> void:
	_follow_room()
	var fitted := Vector2(scroll.custom_minimum_size.x, minf(tall, _room_for(scroll)))
	if scroll.custom_minimum_size != fitted:
		scroll.custom_minimum_size = fitted


## Fits a scroll to what it holds as [method _fit_scroll] does; a content that has one says how.
func _fit() -> void:
	pass


## UI pixels [param scroll] may take before its window comes within [constant HudFrame.FRAME_GAP]
## of the button bar's top, at its place or, where that leaves under [constant FIT_LINES] lines,
## at its default place; no end while the window is not on a layer with a bar.
func _room_for(scroll: ScrollContainer) -> float:
	var holder: UiWindow = window()
	var ui: UiRoot = _layer()
	if ui == null or ui.bar == null:
		return INF
	var around: float = holder.get_combined_minimum_size().y - scroll.custom_minimum_size.y
	var bottom: float = ui.bar.rect_in(ui.room()).position.y - HudFrame.FRAME_GAP - around
	var least: float = FIT_LINES * UiText.LINE_HEIGHT
	var room: float = floorf(bottom - holder.position.y)
	if room < least:
		room = floorf(bottom - holder.default_place.y)
	return maxf(room, least)


## The UI layer its window is on, or null.
func _layer() -> UiRoot:
	var node: Node = window()
	while node != null and not node is UiRoot:
		node = node.get_parent()
	return node as UiRoot


## Fits again, once this frame's moves are made, when its window is dragged or the windows' room
## changes. Connected once, the first time a scroll is fitted on a window among the others.
func _follow_room() -> void:
	if _following:
		return
	var holder: UiWindow = window()
	var windows: UiWindows = holder.get_parent() as UiWindows if holder != null else null
	if windows == null:
		return
	_following = true
	holder.moved.connect(_on_moved, CONNECT_DEFERRED)
	windows.resized.connect(_fit, CONNECT_DEFERRED)


func _on_moved(_holder: UiWindow) -> void:
	_fit()
