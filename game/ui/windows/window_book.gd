class_name WindowBook
extends RefCounted
## The windows on the button bar, one [WindowEntry] each, in the bar's order. [UiRoot] makes the
## windows from [method entries], the bar takes each button's name, key and tooltip from them and
## [KeyBook] the help's line for each. A new window is a new entry here.
##
## Help, the journal, the orders and the settings are made here, and [UiRoot] advances them. The
## shop, the map and the tally are the [Hud]'s, made as it is set up so they hear the simulation
## from the start; their entries hand the HUD's over, and the HUD advances them.

## UI pixels a window on the right stands above the top of the area a first place keeps to: half
## [constant UiRoot.PLACE_GAP] under the top band, where the left ones stand
## [constant HudFrame.FRAME_GAP] under it.
const RIGHT_RISE: float = HudFrame.FRAME_GAP - UiRoot.PLACE_GAP / 2.0

## Entries added beside the bar's own while the game runs ([method add]), after them in order.
static var _added: Array[WindowEntry] = []
## The bar's own entries made once without contents, for reading names and keys
## ([method key_of], [method listed]).
static var _named: Array[WindowEntry] = []


## Every window on the bar, in order, made anew: their contents are made with
## [param simulation], [param hud] and [param tips] (the tooltip they share).
static func entries(simulation: Simulation, hud: Hud, tips: UiTip) -> Array[WindowEntry]:
	var made: Array[WindowEntry] = _own(simulation, hud, tips)
	made.append_array(_added)
	return made


## Every window on the bar, in order, to read their names and keys: made once, so no
## [member WindowEntry.make_content] of the bar's own may be called.
static func listed() -> Array[WindowEntry]:
	if _named.is_empty():
		_named = _own(null, null, null)
	var made: Array[WindowEntry] = _named.duplicate()
	made.append_array(_added)
	return made


## The key of the window [param id], or 0 for no window on the bar.
static func key_of(id: StringName) -> int:
	if _named.is_empty():
		_named = _own(null, null, null)
	for entry: WindowEntry in _named:
		if entry.id == id:
			return entry.key
	for entry: WindowEntry in _added:
		if entry.id == id:
			return entry.key
	return 0


## The bar's own entries, in order, their contents made with [param simulation], [param hud] and
## [param tips].
static func _own(simulation: Simulation, hud: Hud, tips: UiTip) -> Array[WindowEntry]:
	var help := WindowEntry.new(
		UiRoot.HELP,
		HelpPanel.TITLE,
		"Help",
		KEY_H,
		"how Colony works, and every key it answers to.",
		func() -> WindowContent: return HelpPanel.new(),
		WindowBook.top_right
	)
	help.help_line = "Open or close Help"
	var journal := WindowEntry.new(
		UiRoot.JOURNAL,
		"Journal",
		"Journal",
		KEY_J,
		"what has happened to the party, newest first.",
		func() -> WindowContent: return _journal_view(hud)
	)
	var orders := WindowEntry.new(
		UiRoot.ORDERS,
		OrdersPanel.TITLE,
		"Orders",
		KEY_O,
		"how careful the party is, and whether it fights guardians.",
		func() -> WindowContent: return _orders_panel(simulation, tips)
	)
	var shop := WindowEntry.new(
		ShopWindow.ID,
		ShopWindow.TITLE,
		"Camp",
		KEY_U,
		"spend gold on upgrades, recruit heroes and choose the four who go down.",
		func() -> WindowContent: return _handed(hud.shop if hud != null else null, tips),
		WindowBook.top_right
	)
	var map := WindowEntry.new(
		AreaMapWindow.ID,
		AreaMapWindow.TITLE,
		"Map",
		KEY_W,
		"the areas the party can go to, and what each holds.",
		func() -> WindowContent: return _handed(hud.area_map if hud != null else null, tips),
		WindowBook.top_right
	)
	var tally := WindowEntry.new(
		TallyWindow.ID,
		TallyWindow.TITLE,
		"Tally",
		KEY_T,
		"who deals, heals and takes the damage.",
		func() -> WindowContent: return _handed(hud.tally if hud != null else null, tips)
	)
	var settings := WindowEntry.new(
		SettingsPanel.ID,
		SettingsPanel.TITLE,
		"Settings",
		KEY_S,
		"sound, the picture and where the windows stand.",
		func() -> WindowContent: return _handed(SettingsPanel.new(), tips),
		func(window: UiWindow, area: Rect2, _windows: UiWindows) -> Vector2:
			return _under_stages(window, area, hud)
	)
	settings.help_line = "Open or close Settings"
	for owned: WindowEntry in [shop, map, tally]:
		owned.advanced_elsewhere = true
	var made: Array[WindowEntry] = [help, journal, orders, shop, map, tally, settings]
	return made


## Adds [param entry] to the bar's windows, after the others, for every layer made from then on.
static func add(entry: WindowEntry) -> void:
	remove(entry.id)
	_added.append(entry)


## Takes the window [param id] added by [method add] off the list again.
static func remove(id: StringName) -> void:
	for i: int in range(_added.size() - 1, -1, -1):
		if _added[i].id == id:
			_added.remove_at(i)


## A place at the top left of [param area] (the part of the room a first place keeps to,
## [method UiRoot.window_area]): beside the goals, moved left only as far as the room needs.
static func top_left(window: UiWindow, area: Rect2, _windows: UiWindows) -> Vector2:
	var x: float = minf(area.position.x, area.end.x - window.size.x)
	return Vector2(maxf(x, UiRoot.PLACE_GAP), area.position.y)


## A place at the top right of [param area], clear of the purse; it may cover the stage list.
## It stands [constant RIGHT_RISE] above the area's top: the purse ends inside the top band, and
## the help is whole in 960x540 only with those pixels.
static func top_right(window: UiWindow, area: Rect2, _windows: UiWindows) -> Vector2:
	var x: float = maxf(area.end.x - window.size.x, UiRoot.PLACE_GAP)
	return Vector2(x, area.position.y - RIGHT_RISE)


## A place at the right of [param area], [constant UiRoot.PLACE_GAP] under where [param hud]'s stage
## list stands (at the area's top with no HUD), higher only as far as the area's foot needs.
static func _under_stages(window: UiWindow, area: Rect2, hud: Hud) -> Vector2:
	var at: Vector2 = top_right(window, area, null)
	if hud != null and hud.ladder != null:
		at.y = maxf(at.y, hud.ladder.get_global_rect().end.y + UiRoot.PLACE_GAP)
	at.y = maxf(minf(at.y, area.end.y - window.size.y), area.position.y - RIGHT_RISE)
	return at


static func _journal_view(hud: Hud) -> WindowContent:
	var view := JournalView.new()
	if hud != null and hud.journal != null:
		view.setup(hud.journal)
	return view


static func _orders_panel(simulation: Simulation, tips: UiTip) -> WindowContent:
	var panel := OrdersPanel.new()
	panel.setup(simulation, tips)
	return panel


## [param content], one of the HUD's, given [param tips] for its tooltips; null without it.
static func _handed(content: WindowContent, tips: UiTip) -> WindowContent:
	if content != null:
		content.add_tips(tips)
	return content
