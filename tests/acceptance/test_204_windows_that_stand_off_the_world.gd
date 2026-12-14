extends MainFixture
## Spec 204, windows that stand off the world: a title bar of a name, a key in a cap and a quiet
## close button; the front window told apart; a window that eases open and closed while being
## open or closed at once; nothing eased where it should not be; and no work at rest.

## A moment of an ease checked against its end, in seconds.
const NEAR: float = 0.001

## A button whose key is in a cap, to compare a window's cap with.
var _capped: UiButton


## The main scene at 1280x720 with every bar window laid out once (opened and closed in one frame),
## keeping its windows' places in this test's settings file.
func _laid_main() -> Main:
	UiWindow.eases = false
	var main: Main = _main(ROOM_LARGE, SoundSettings.new(_settings_path))
	var windows: UiWindows = main.ui.windows
	for entry: WindowEntry in main.ui.entries:
		windows.open_window(entry.id)
	await _frames()
	for entry: WindowEntry in main.ui.entries:
		windows.close_window(entry.id)
	return main


## What the settings file says of the window called [param id]: its entry, or an empty one.
func _saved(id: StringName) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_settings_path)) != OK:
		return {}
	var data: Dictionary = json.data
	var places: Dictionary = data.get(UiWindows.SETTINGS_KEY, {})
	return places.get(String(id), {})


## True when the settings file says the window called [param id] is open.
func _saved_open(id: StringName) -> bool:
	var open: Variant = _saved(id).get("open", false)
	return open is bool and open as bool


## The middle of [param window]'s body (under its title bar), in the world's coordinates.
func _body_point(ui: UiRoot, window: UiWindow) -> Vector2:
	var rect: Rect2 = window.get_global_rect()
	var below_bar: float = window.title_bar.get_global_rect().end.y
	return ui.ui_to_world(Vector2(rect.get_center().x, (below_bar + rect.end.y) / 2.0))


## The colour [param label]'s text is drawn in.
func _ink(label: Label) -> Color:
	return label.get_theme_color(&"font_color")


## [param window]'s key cap drawn as [param like] draws its own (a button with a cap, as the
## bar's are): the same colours, the face inside an edge with two pixels of it below.
## A button with its key in a cap, drawn: the bar's buttons show a bare letter (spec 208), so a
## window's cap is compared with a capped button of its own.
func _capped_button(ui: UiRoot) -> void:
	_capped = UiButton.new("Camp", "U")
	_capped.key_cap = true
	ui.frame.add_child(_capped)
	await _frames()


func _check_cap(cap: UiWindow.KeyCap, like: UiButton, what: String) -> void:
	assert_eq(cap.cap_drawn, Rect2(Vector2.ZERO, cap.size), "%s: the cap drawn whole" % what)
	assert_eq(cap.cap_drawn.size.y, UiText.LINE_HEIGHT + 2.0, "%s: as tall as a button's" % what)
	assert_eq(
		cap.cap_face, Rect2(Vector2.ONE, cap.size - Vector2(2, 3)), "%s: its face, 2 below" % what
	)
	assert_eq(cap.cap_edge, UiColours.colour(UiColours.EDGE), "%s: an edge border" % what)
	assert_eq(cap.cap_fill, UiColours.colour(UiColours.FILL), "%s: a fill face" % what)
	assert_eq(cap.key_colour, UiColours.colour(UiColours.SOFT), "%s: a soft letter" % what)
	if like == null:
		return
	assert_eq(cap.cap_edge, like.cap_edge, "%s: the edge a button's cap has" % what)
	assert_eq(cap.cap_fill, like.cap_fill, "%s: the face a button's cap has" % what)
	assert_eq(cap.key_colour, like.key_colour, "%s: the letter a button's cap has" % what)
	assert_eq(cap.cap_face.size.y, like.cap_face.size.y, "%s: as a button's face" % what)


func _check_title_bar(ui: UiRoot, window: UiWindow, what: String) -> void:
	var bar: Control = window.title_bar
	var title: Label = window.title_label
	assert_eq(title.get_theme_font(&"font"), UiText.font(true), "%s: the title in bold" % what)
	var hints: Array[Label] = []
	_labels(bar, hints)
	for label: Label in hints:
		assert_false(label.text.contains("Esc"), "%s: no hint label (%s)" % [what, label.text])
	var close: UiButton = window.close_button
	assert_eq(close.text, "x", "%s: the close button reads x" % what)
	assert_true(close.quiet, "%s: and is quiet" % what)
	assert_eq(close.look(), &"quiet_rest", "%s: drawn as a quiet button" % what)
	var row: Node = close.get_parent()
	assert_eq(close.get_index(), row.get_child_count() - 1, "%s: the close button last" % what)
	var bar_box: StyleBox = bar.get_theme_stylebox(&"panel")
	assert_eq(
		close.get_global_rect().end.x,
		bar.get_global_rect().end.x - bar_box.get_margin(SIDE_RIGHT),
		"%s: at the right of the bar" % what
	)
	var tall: float = (
		UiTheme.BUTTON_HEIGHT + bar_box.get_margin(SIDE_TOP) + bar_box.get_margin(SIDE_BOTTOM)
	)
	assert_eq(bar.size.y, tall, "%s: the bar is as tall as before" % what)
	var keyed: bool = not window.key_hint.is_empty()
	var tip: String = "Close (%s or Esc)" % window.key_hint if keyed else "Close (Esc)"
	if window is HeroWindow:  # a hero window's close button tells its keys and the next hero's
		tip = (
			"Close (%s or Esc)\n%s next hero"
			% [KeyBook.label(&"close_hero"), KeyBook.label(&"next_hero")]
		)
	assert_eq(ui.tip.text_for(close), tip, "%s: the close button's tooltip" % what)
	if not keyed:
		assert_null(window.key_cap, "%s: no key, no cap" % what)
		return
	var cap: UiWindow.KeyCap = window.key_cap as UiWindow.KeyCap
	assert_not_null(cap, "%s: the key in a cap" % what)
	if cap == null:
		return
	assert_eq(cap.letter, window.key_hint, "%s: the cap's letter" % what)
	_check_cap(cap, _capped, what)
	var ink_end: float = title.get_global_rect().position.x + WindowText.ink(title)
	assert_eq(cap.get_global_rect().position.x, ink_end + 6.0, "%s: 6 after the title" % what)
	var bar_rect: Rect2 = bar.get_global_rect()
	assert_true(bar_rect.encloses(cap.get_global_rect()), "%s: the cap inside the bar" % what)
	assert_lt(
		cap.get_global_rect().end.x, close.get_global_rect().position.x, "%s: before x" % what
	)


func test_r1_the_title_bar_is_a_name_a_key_and_a_close() -> void:
	var main: Main = await _laid_main()
	var ui: UiRoot = main.ui
	await _capped_button(ui)
	var windows: UiWindows = ui.windows
	for entry: WindowEntry in ui.entries:
		var shown: UiWindow = windows.window(entry.id)
		windows.open_window(entry.id)
		await _frames()
		_check_title_bar(ui, shown, String(entry.id))
		windows.close_window(entry.id)
	var hero: Hero = main.simulation.party.heroes[0]
	ui.hero_windows.open(hero.id)
	await _frames()
	var hero_window: HeroWindow = ui.hero_windows.window_of(hero.id)
	_check_title_bar(ui, hero_window, "a hero's")
	ui.hero_windows.close_all()
	var away: AwayWindow = ui.show_away(AwayReport.new(), main.simulation.party)
	await _frames()
	_check_title_bar(ui, away, "the away report")
	away.close()

	var help: UiWindow = windows.window(UiRoot.HELP)
	windows.open_window(UiRoot.HELP)
	await _frames()
	var was: Vector2 = help.position
	_drag(ui, help, Vector2(-40, 30))
	assert_eq(help.position, was + Vector2(-40, 30), "a drag of the bar still moves it")
	assert_false(help.is_dragging(), "and lets go")


func test_r2_the_front_window_is_told_apart() -> void:
	var main: Main = await _laid_main()
	var windows: UiWindows = main.ui.windows
	var three: Array[UiWindow] = [
		windows.window(UiRoot.HELP), windows.window(UiRoot.JOURNAL), windows.window(UiRoot.ORDERS)
	]
	var check: Callable = func(front: UiWindow, what: String) -> void:
		assert_eq(windows.front(), front, "%s: (in front)" % what)
		for shown: UiWindow in three:
			if not shown.is_open():
				continue
			var ahead: bool = shown == front
			assert_eq(
				shown.theme_type_variation,
				UiTheme.WINDOW if ahead else UiTheme.WINDOW_BACK,
				"%s: %s's look" % [what, shown.window_id]
			)
			assert_eq(
				_ink(shown.title_label),
				UiColours.colour(UiColours.BONE if ahead else UiColours.SOFT),
				"%s: %s's title" % [what, shown.window_id]
			)
	for shown: UiWindow in three:
		windows.open_window(shown.window_id)
		check.call(shown, "%s opened" % shown.window_id)
	windows.raise(three[0])
	check.call(three[0], "help raised")
	_click_ui(main.ui, three[1].title_label.get_global_rect().get_center())
	check.call(three[1], "the journal clicked")
	three[1].close()
	check.call(three[0], "the journal closed")
	three[0].close()
	check.call(three[2], "help closed")
	var before: int = WindowText.changes
	for i: int in 10:
		_frame(main)
		await get_tree().process_frame
	assert_eq(WindowText.changes, before, "no title is coloured again while the order stands")


func test_r3_a_window_eases_open() -> void:
	var main: Main = await _laid_main()
	var ui: UiRoot = main.ui
	var windows: UiWindows = ui.windows
	var journal: UiWindow = windows.window(UiRoot.JOURNAL)
	windows.open_window(UiRoot.JOURNAL)
	await _frames()
	_drag(ui, journal, Vector2(30, 20))  # placed, so the settings file keeps its place
	journal.close()
	windows.open_window(UiRoot.HELP)
	var place: Vector2 = journal.position
	UiWindow.eases = true

	press(journal.keycode)
	assert_true(journal.is_open(), "open at once")
	assert_eq(windows.front(), journal, "in front at once")
	assert_eq(journal.position, place, "at its place")
	assert_eq(windows.window_at(_body_point(ui, journal)), journal, "the window under the mouse")
	assert_almost_eq(journal.drawn_below(), UiWindow.RISE, NEAR, "drawn 6 below at 0 s")
	assert_almost_eq(journal.modulate.a, 0.0, NEAR, "and clear")
	assert_true(journal.is_processing_internal(), "easing")
	var saved: Dictionary = _saved(UiRoot.JOURNAL)
	assert_true(_saved_open(UiRoot.JOURNAL), "saved open")
	var x: float = saved.get("x", -1.0)
	var y: float = saved.get("y", -1.0)
	assert_eq(Vector2(x, y), place, "saved with no rise")

	journal.ease_by(0.06)
	var half: float = journal.drawn_below()
	assert_almost_eq(half, 1.5, 0.01, "at 0.06 s three quarters of the way up (eased out)")
	assert_almost_eq(journal.modulate.a, 0.75, 0.01, "and three quarters seen")
	assert_eq(journal.position, place, "its place unmoved")
	assert_eq(windows.window_at(_body_point(ui, journal)), journal, "the mouse finds it there")
	journal.ease_by(0.06)
	assert_almost_eq(journal.drawn_below(), 0.0, NEAR, "at its place at 0.12 s")
	assert_almost_eq(journal.modulate.a, 1.0, NEAR, "wholly seen")
	assert_false(journal.is_processing_internal(), "and resting")

	# A click at 0 s is taken: the close button of a window just opened closes it.
	var orders: UiWindow = windows.window(UiRoot.ORDERS)
	press(orders.keycode)
	assert_almost_eq(orders.drawn_below(), UiWindow.RISE, NEAR, "(the orders just opened)")
	_click_ui(ui, orders.close_button.get_global_rect().get_center())
	assert_false(orders.is_open(), "a click at 0 s is taken")


func test_r4_a_window_eases_closed() -> void:
	var main: Main = await _laid_main()
	var ui: UiRoot = main.ui
	var windows: UiWindows = ui.windows
	var help: UiWindow = windows.window(UiRoot.HELP)
	var journal: UiWindow = windows.window(UiRoot.JOURNAL)
	windows.open_window(UiRoot.HELP)
	windows.open_window(UiRoot.JOURNAL)
	await _frames()
	UiWindow.eases = true
	var middle: Vector2 = _body_point(ui, journal)

	press(journal.keycode)
	assert_false(journal.is_open(), "not open at once")
	assert_true(journal.is_closing(), "closing")
	assert_eq(windows.front(), help, "the next one in front")
	assert_ne(windows.window_at(middle), journal, "the mouse does not find it")
	assert_false(ui.bar.buttons[UiRoot.JOURNAL].lit, "its button on the bar no longer chosen")
	assert_false(_saved_open(UiRoot.JOURNAL), "the settings say closed")
	assert_true(journal.visible, "still drawn")
	assert_almost_eq(journal.drawn_below(), 0.0, NEAR, "from its place")
	assert_almost_eq(journal.modulate.a, 1.0, NEAR, "wholly seen")
	press(KEY_ESCAPE)
	assert_false(help.is_open(), "Esc closes the next window, not the one closing")

	journal.ease_by(0.04)
	assert_true(journal.visible, "still drawn at 0.04 s")
	assert_between(journal.drawn_below(), 0.0, UiWindow.SINK, "sinking")
	assert_between(journal.modulate.a, 0.0, 1.0, "fading")
	journal.ease_by(0.04)
	assert_false(journal.visible, "hidden at 0.08 s")
	assert_false(journal.is_closing(), "closed")
	assert_almost_eq(journal.drawn_below(), 0.0, NEAR, "at rest")
	assert_false(journal.is_processing_internal(), "and resting")

	# Opened again while closing: it eases open from the look it has.
	press(journal.keycode)
	journal.ease_by(UiWindow.OPEN_SECONDS)
	press(journal.keycode)
	journal.ease_by(0.04)
	var below: float = journal.drawn_below()
	var seen: float = journal.modulate.a
	press(journal.keycode)
	assert_true(journal.is_open(), "open again at 0.04 s")
	assert_false(journal.is_closing(), "no longer closing")
	assert_eq(windows.front(), journal, "in front")
	assert_almost_eq(journal.drawn_below(), below, NEAR, "from where it had sunk")
	assert_almost_eq(journal.modulate.a, seen, NEAR, "and as clear as it was")
	journal.ease_by(UiWindow.OPEN_SECONDS)
	assert_almost_eq(journal.drawn_below(), 0.0, NEAR, "then up into its place")
	assert_almost_eq(journal.modulate.a, 1.0, NEAR, "wholly seen")
	assert_true(journal.visible, "and shown")

	# A window being dragged that closes stops being dragged.
	var grip: Vector2 = journal.title_bar.get_global_rect().position + Vector2(12, 6)
	mouse_move(ui.ui_to_world(grip))
	mouse_button(ui.ui_to_world(grip), true)
	assert_true(journal.is_dragging(), "(held)")
	journal.close()
	assert_false(journal.is_dragging(), "a closing window is let go")
	mouse_button(ui.ui_to_world(grip), false)
	journal.ease_by(UiWindow.CLOSE_SECONDS)

	await _check_no_click_while_closing(main)
	_check_away_eases_closed(main)
	await _check_hero_keeps_place_while_closing(main)


func _check_at_once(window: UiWindow, what: String) -> void:
	assert_true(window.is_open(), "%s: open" % what)
	assert_almost_eq(window.drawn_below(), 0.0, NEAR, "%s: at its place at once" % what)
	assert_almost_eq(window.modulate.a, 1.0, NEAR, "%s: wholly seen at once" % what)
	assert_false(window.is_processing_internal(), "%s: no ease" % what)


func _check_shut_at_once(window: UiWindow, what: String) -> void:
	assert_false(window.is_open(), "%s: closed" % what)
	assert_false(window.visible, "%s: hidden at once" % what)
	assert_false(window.is_closing(), "%s: no ease" % what)


func test_r5_not_everything_eases() -> void:
	var main: Main = await _laid_main()
	var windows: UiWindows = main.ui.windows
	var journal: UiWindow = windows.window(UiRoot.JOURNAL)

	# Off: one frame.
	press(journal.keycode)
	_check_at_once(journal, "eases off")
	press(journal.keycode)
	_check_shut_at_once(journal, "eases off")

	# The world catching up: one frame.
	UiWindow.eases = true
	_frame(main, World.STALL_TICKS + 4)
	assert_true(main.world.catching_up(), "(the world catches up on a stall)")
	press(journal.keycode)
	_check_at_once(journal, "catching up")
	press(journal.keycode)
	_check_shut_at_once(journal, "catching up")
	_frame(main)
	assert_false(main.world.catching_up(), "(caught up)")
	press(journal.keycode)
	assert_true(journal.is_processing_internal(), "(caught up, it eases)")
	journal.ease_by(UiWindow.OPEN_SECONDS)

	# The windows put back as play starts: one frame.
	await get_tree().process_frame
	assert_true(_saved_open(UiRoot.JOURNAL), "(the journal is saved open)")
	remove_child(main)
	main.free()
	var again: Main = _main(ROOM_LARGE, SoundSettings.new(_settings_path))
	_check_at_once(again.ui.windows.window(UiRoot.JOURNAL), "put back as play starts")


func test_r6_a_resting_window_costs_nothing() -> void:
	var main: Main = await _laid_main()
	var windows: UiWindows = main.ui.windows
	var journal: UiWindow = windows.window(UiRoot.JOURNAL)
	var draws: Array[int] = [0]
	journal.draw.connect(func() -> void: draws[0] += 1)
	UiWindow.eases = true
	assert_false(journal.is_processing(), "a window has no _process of its own")

	windows.open_window(UiRoot.JOURNAL)
	assert_true(journal.is_processing_internal(), "easing open: at work")
	for i: int in 600:
		if not journal.is_processing_internal():
			break
		await get_tree().process_frame
	assert_false(journal.is_processing_internal(), "the ease ends by itself")
	assert_almost_eq(journal.drawn_below(), 0.0, NEAR, "at its place")
	await _frames()
	draws[0] = 0
	for i: int in 30:
		_frame(main)
		await get_tree().process_frame
	assert_false(journal.is_processing(), "open and resting: no _process")
	assert_false(journal.is_processing_internal(), "and no ease")
	assert_eq(draws[0], 0, "open and resting: not drawn over 30 quiet frames")

	windows.close_window(UiRoot.JOURNAL)
	for i: int in 600:
		if not journal.is_closing():
			break
		await get_tree().process_frame
	assert_false(journal.visible, "the close ends by itself, hidden")
	draws[0] = 0
	for i: int in 30:
		_frame(main)
		await get_tree().process_frame
	assert_false(journal.is_processing_internal(), "closed: no ease")
	assert_eq(draws[0], 0, "closed: not drawn over 30 quiet frames")


## A click on a control in a closing window's body reaches nothing: the Camp's Heroes tab, which
## a click on the open window presses.
func _check_no_click_while_closing(main: Main) -> void:
	var windows: UiWindows = main.ui.windows
	var camp: UiWindow = windows.window(ShopWindow.ID)
	var tab: UiButton = main.hud.shop.tab_buttons[1]
	var presses: Array[int] = [0]
	tab.pressed.connect(func() -> void: presses[0] += 1)
	UiWindow.eases = false
	windows.open_window(ShopWindow.ID)
	await _frames()
	UiWindow.eases = true
	_click_ui(main.ui, tab.get_global_rect().get_center())
	assert_eq(presses[0], 1, "(a click on the open Camp's tab presses it)")
	main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
	press(camp.keycode)
	assert_true(camp.is_closing(), "(the Camp closing)")
	_click_ui(main.ui, tab.get_global_rect().get_center())
	assert_eq(presses[0], 1, "a click on a closing window's tab presses nothing")
	assert_false(camp.is_open(), "nor opens it again")
	camp.ease_by(UiWindow.CLOSE_SECONDS)


## The away report eases closed as any window does, then is freed; with no ease it is freed at once.
func _check_away_eases_closed(main: Main) -> void:
	var away: AwayWindow = main.ui.show_away(AwayReport.new(), main.simulation.party)
	away.ease_by(UiWindow.OPEN_SECONDS)
	away.close_button_bottom.pressed.emit()
	assert_false(away.is_open(), "the away report is not open at once")
	assert_true(away.is_closing(), "it eases closed")
	assert_false(away.is_queued_for_deletion(), "and is not gone yet")
	away.ease_by(UiWindow.CLOSE_SECONDS)
	assert_false(away.visible, "hidden after the ease")
	assert_true(away.is_queued_for_deletion(), "then gone")
	UiWindow.eases = false
	var plain: AwayWindow = main.ui.show_away(AwayReport.new(), main.simulation.party)
	plain.close_button_bottom.pressed.emit()
	assert_true(plain.is_queued_for_deletion(), "with no ease, gone at once")
	UiWindow.eases = true


## A hero window opened while another closes does not take the closing one's place.
func _check_hero_keeps_place_while_closing(main: Main) -> void:
	var heroes: HeroWindows = main.ui.hero_windows
	var first: Hero = main.simulation.party.heroes[0]
	var second: Hero = main.simulation.party.heroes[1]
	heroes.open(first.id)
	heroes.window_of(first.id).ease_by(UiWindow.OPEN_SECONDS)
	await _frames()
	var closing: HeroWindow = heroes.window_of(first.id)
	closing.close()
	assert_true(closing.is_closing(), "(the first hero's window closing)")
	heroes.open(second.id)
	var opened: HeroWindow = heroes.window_of(second.id)
	assert_ne(opened.position, closing.position, "the second does not stand on the closing one")
	closing.ease_by(UiWindow.CLOSE_SECONDS)
	opened.ease_by(UiWindow.OPEN_SECONDS)
