extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/302-a-settings-window/spec.md, one per requirement, on the main
## scene with real clicks and keys. No real window is changed: full screen is asked of a
## [WindowSettings] with a file of this test's own and no window.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## A settings file as the game wrote it before there was a volume.
const OLD_FILE: String = (
	'{"help_seen":true,"sfx_muted":true,'
	+ '"windows":{"journal":{"open":true,"x":300.0,"y":120.0},"orders":{"open":false}}}'
)

var _window_path: String = save_path("window", "window")


func after_each() -> void:
	mouse_move(Vector2(-10, -10))
	super()
	var bus: int = AudioServer.get_bus_index(SoundPlayer.BUS)
	AudioServer.set_bus_mute(bus, false)
	AudioServer.set_bus_volume_db(bus, SoundPlayer.BUS_VOLUME_DB)


## A main scene for [param room] keeping its settings in this test's file, with window settings
## of its own, every window closed and the bar settled.
func _game_with_settings(room: Vector2i = ROOM_LARGE) -> Main:
	var made: Main = make_main()
	made.window_settings = WindowSettings.new(_window_path)
	var main: Main = _laid_out(made, room, SoundSettings.new(_settings_path))
	for id: StringName in main.ui.windows.ids():
		main.ui.windows.close_window(id)
	main.hud.advance(STEP)
	await _frames()
	main.ui.bar.refresh()
	return main


## The settings window's content in [param main], or null.
func _settings_of(main: Main) -> SettingsPanel:
	var shown: UiWindow = main.ui.windows.window(SettingsPanel.ID)
	assert_not_null(shown, "there is a Settings window")
	return shown.content as SettingsPanel if shown != null else null


## [method _settings_of] with its window open and laid out.
func _open_settings(main: Main) -> SettingsPanel:
	var panel: SettingsPanel = _settings_of(main)
	if panel != null:
		main.ui.windows.open_window(SettingsPanel.ID)
		await _frames()
		main.ui.advance(STEP)
	return panel


func _bus_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundPlayer.BUS))


## How many clicks of the interface [param main] has started since last asked.
func _clicks_heard(main: Main) -> int:
	return main.sound.drain_started().count(&"ui_click")


# --- R1 ------------------------------------------------------------------------


func test_r1_a_settings_window_on_the_bar() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _game_with_settings(room)
		var bar: UiButtonBar = main.ui.bar
		var windows: UiWindows = main.ui.windows
		var button: UiButton = bar.row.get_child(-1) as UiButton
		assert_eq(button.text, "Settings", "%s: the last button's word" % room)
		assert_eq(bar.row.get_child(-2), bar.parting, "%s: after the line" % room)
		assert_eq(button.key_drawn, "S", "%s: its key" % room)
		assert_not_null(button.icon, "%s: a picture" % room)
		for child: Node in bar.row.get_children():
			if child is UiButton:
				assert_ne((child as UiButton).text, "Reset", "%s: no Reset on the bar" % room)
		var panel: SettingsPanel = _settings_of(main)
		if panel == null:
			main.free()
			continue
		var gear: PixelSheet = PixelSheet.load_sheet(UiRoot.ICONS_PATH)
		assert_eq(button.icon, gear.part(&"settings"), "%s: the gear" % room)
		var shown: UiWindow = windows.window(SettingsPanel.ID)
		assert_eq(shown.title_label.text, "Settings", "%s: its title" % room)
		assert_eq((shown.key_cap as UiWindow.KeyCap).letter, "S", "%s: its title's key" % room)
		_click(main, button)
		assert_true(shown.is_open(), "%s: a click opens it" % room)
		assert_true(button.lit, "%s: and lights the button" % room)
		await _frames()
		# At the right, just under the stage list, or as low as the foot lets it stand.
		var rect: Rect2 = shown.get_global_rect()
		var list: Rect2 = main.hud.ladder.get_global_rect()
		var lowest: float = main.ui.window_area().end.y - rect.size.y
		assert_eq(rect.end.x, room.x - UiRoot.PLACE_GAP, "%s: at the right" % room)
		assert_eq(
			rect.position.y,
			minf(list.end.y + UiRoot.PLACE_GAP, lowest),
			"%s: under the stage list %s" % [room, list]
		)
		assert_lt(rect.end.y, bar.get_global_rect().position.y, "%s: above the bar" % room)
		assert_eq(shown.size, shown.get_combined_minimum_size().ceil(), "%s: no larger" % room)
		assert_lt(rect.size.x, ROOM_SMALL.x / 3.0, "%s: small" % room)
		assert_lt(rect.size.y, 180.0, "%s: and low" % room)
		_click(main, button)
		assert_false(shown.is_open(), "%s: and closes it" % room)
		_press(main, KEY_S)
		assert_true(shown.is_open(), "%s: S opens it" % room)
		# Remembered like any window.
		# Far enough left that the headless window's own small room, which the next game puts the
		# window back in before its room is set, keeps it there.
		_drag(main.ui, shown, Vector2(-400, -30))
		var left_at: Vector2 = shown.position
		main.free()
		var again: Main = _main(room, SoundSettings.new(_settings_path))
		var kept: UiWindow = again.ui.windows.window(SettingsPanel.ID)
		assert_true(kept.is_open(), "%s: open as it was left" % room)
		assert_true(kept.placed, "%s: as the player placed it" % room)
		assert_eq(kept.position, left_at, "%s: where it was dragged" % room)
		_press(again, KEY_S)
		assert_false(kept.is_open(), "%s: S closes it" % room)
		again.free()
		DirAccess.remove_absolute(_settings_path)
	assert_has(KeyBook.entries(), ["S", "Open or close Settings"], "the help lists it")


# --- R2 ------------------------------------------------------------------------


func test_r2_sound_with_a_volume() -> void:
	# The file: a round trip, held to 0..10; without a volume, or with nonsense, it means 10.
	var file := SoundSettings.new(_settings_path)
	assert_eq(file.volume(), 10, "no file: 10")
	assert_true(file.set_volume(4), "written")
	assert_eq(SoundSettings.new(_settings_path).volume(), 4, "and read again")
	file.set_volume(99)
	assert_eq(file.volume(), 10, "held to 10")
	file.set_volume(-3)
	assert_eq(file.volume(), 0, "and to 0")
	for said: String in ['{"sfx_muted":true}', '{"sfx_volume":"loud"}', '{"sfx_volume":-2}', "x"]:
		var writer: FileAccess = FileAccess.open(_settings_path, FileAccess.WRITE)
		writer.store_string(said)
		writer.close()
		assert_eq(file.volume(), 10, "%s means 10" % said)
	DirAccess.remove_absolute(_settings_path)

	# The bus.
	var main: Main = await _game_with_settings()
	assert_eq(main.sound.volume(), 10, "a new game: 10")
	assert_almost_eq(_bus_db(), -12.0, 0.01, "today's loudness")
	main.sound.set_volume(5)
	assert_almost_eq(_bus_db(), -27.0, 0.01, "five steps of 3 dB down")
	main.sound.set_volume(0)
	assert_lt(db_to_linear(_bus_db()), 0.00001, "0 is silent")
	assert_false(main.sound.is_muted(), "which is not muted")
	main.sound.set_volume(10)

	# The row's controls.
	var panel: SettingsPanel = await _open_settings(main)
	if panel == null:
		return
	_clicks_heard(main)
	var pips: VolumePips = panel.pips
	assert_eq(pips.step, 10, "ten lit")
	assert_true(panel.more_button.disabled, "no more than 10")
	var on_pips: Transform2D = pips.get_global_transform()
	_click_ui(main.ui, on_pips * pips.pip_rect(2).get_center())
	assert_eq(main.sound.volume(), 3, "a click on the third pip")
	assert_eq(pips.step, 3, "lights three")
	assert_almost_eq(_bus_db(), -33.0, 0.01, "heard so")
	assert_eq(_clicks_heard(main), 1, "with one click")
	assert_eq(SoundSettings.new(_settings_path).volume(), 3, "and kept")
	await _frames()
	assert_eq(pips.pips_lit(), 3, "three are painted lit")

	# A drag: each step taken, the clicks held apart, the last value heard.
	main.sound._process(1.0)
	panel.advance(1.0)
	_clicks_heard(main)
	mouse_move(main.ui.ui_to_world(on_pips * pips.pip_rect(3).get_center()))
	mouse_button(main.ui.ui_to_world(on_pips * pips.pip_rect(3).get_center()), true)
	for index: int in range(4, 9):
		mouse_move(main.ui.ui_to_world(on_pips * pips.pip_rect(index).get_center()), true)
		assert_eq(main.sound.volume(), index + 1, "dragged to %d" % (index + 1))
	assert_eq(_clicks_heard(main), 1, "one click in the same moment")
	main.sound._process(0.1)
	panel.advance(0.1)
	assert_eq(_clicks_heard(main), 0, "none 0.1 s on")
	main.sound._process(0.06)
	panel.advance(0.06)
	assert_eq(_clicks_heard(main), 1, "the last value's once 0.15 s have gone")
	mouse_move(main.ui.ui_to_world(on_pips * Vector2(-30, 5)), true)
	assert_eq(main.sound.volume(), 0, "past the left end: silent")
	mouse_button(main.ui.ui_to_world(on_pips * Vector2(-30, 5)), false)
	mouse_move(main.ui.ui_to_world(on_pips * pips.pip_rect(6).get_center()))
	assert_eq(main.sound.volume(), 0, "let go: a move does nothing")
	main.ui.advance(STEP)
	assert_true(panel.less_button.disabled, "no less than 0")
	_click(main, panel.more_button)
	_click(main, panel.more_button)
	assert_eq(main.sound.volume(), 2, "+ twice")
	_click(main, panel.less_button)
	assert_eq(main.sound.volume(), 1, "- once")

	# The switch and M.
	assert_true(panel.sound_switch.lit, "the switch is on")
	var minus_at: Vector2 = panel.less_button.global_position
	_press(main, KEY_M)
	main.ui.advance(STEP)
	await _frames()
	assert_eq(panel.less_button.global_position, minus_at, "the row stands still")
	assert_true(main.sound.is_muted(), "M mutes")
	assert_false(panel.sound_switch.lit, "and the switch follows")
	assert_eq(panel.sound_switch.text, "Off", "in words too")
	_click(main, panel.sound_switch)
	assert_false(main.sound.is_muted(), "the switch unmutes")
	assert_true(panel.sound_switch.lit, "and is on")
	assert_eq(main.sound.volume(), 1, "the volume as it was")
	main.free()

	# The next game starts at the volume kept.
	var next: Main = await _game_with_settings()
	assert_eq(next.sound.volume(), 1, "kept for the next game")
	assert_almost_eq(_bus_db(), -39.0, 0.01, "and on the bus")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_picture() -> void:
	var main: Main = await _game_with_settings()
	var panel: SettingsPanel = await _open_settings(main)
	if panel == null:
		return
	var kept: WindowSettings = main.window_settings
	assert_null(kept.window, "no real window")
	assert_false(panel.full_switch.lit, "windowed: off")
	_press(main, KEY_F11)
	main.ui.advance(STEP)
	assert_eq(kept.mode, WindowSettings.Mode.FULL_SCREEN, "F11: full screen")
	assert_true(panel.full_switch.lit, "the switch follows")
	_click(main, panel.full_switch)
	assert_eq(kept.mode, WindowSettings.Mode.WINDOWED, "the switch: back to the window")
	assert_false(panel.full_switch.lit, "and off")
	_click(main, panel.full_switch)
	assert_eq(kept.mode, WindowSettings.Mode.FULL_SCREEN, "and full screen again")

	var camera: WorldCamera = main.world.camera
	assert_eq(panel.whole_button.text, "Whole room", "the first choice")
	assert_eq(panel.close_button.text, "Close", "the second")
	assert_true(panel.whole_button.lit and not panel.close_button.lit, "the whole room shows")
	_click(main, panel.close_button)
	assert_eq(camera.zoom_level(), 2, "Close zooms in")
	assert_true(panel.close_button.lit and not panel.whole_button.lit, "and is chosen")
	_click(main, panel.close_button)
	assert_eq(camera.zoom_level(), 2, "chosen again: no change")
	_press(main, KEY_Z)
	main.ui.advance(STEP)
	assert_eq(camera.zoom_level(), 1, "Z zooms out")
	assert_true(panel.whole_button.lit and not panel.close_button.lit, "and the choice follows")
	_click(main, panel.close_button)
	_click(main, panel.whole_button)
	assert_eq(camera.zoom_level(), 1, "Whole room zooms out")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_windows() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _game_with_settings(room)
		var windows: UiWindows = main.ui.windows
		var panel: SettingsPanel = await _open_settings(main)
		if panel == null:
			main.free()
			continue
		var own: UiWindow = windows.window(SettingsPanel.ID)
		var first: Vector2 = own.position
		windows.open_window(UiRoot.JOURNAL)
		await _frames()
		var journal: UiWindow = windows.window(UiRoot.JOURNAL)
		var beside: Vector2 = journal.position
		_drag(main.ui, journal, Vector2(30, 60))
		_drag(main.ui, own, Vector2(-40, -50))
		assert_true(journal.placed and own.placed, "%s: both dragged" % room)
		_click(main, panel.back_button)
		assert_true(own.is_open(), "%s: Settings still open" % room)
		assert_eq(own.position, first, "%s: at its first place" % room)
		assert_eq(journal.position, beside, "%s: and so is the journal" % room)
		for id: StringName in windows.ids():
			var each: UiWindow = windows.window(id)
			assert_false(each.placed, "%s: %s not where it was dragged" % [room, id])
			assert_eq(each.position, each.default_place, "%s: %s in its place" % [room, id])
		assert_eq(panel.back_button.text, "Put back", "%s: the button's word" % room)
		main.free()
		DirAccess.remove_absolute(_settings_path)


# --- R5 ------------------------------------------------------------------------


func test_r5_each_row_says_its_key() -> void:
	var main: Main = await _game_with_settings()
	var panel: SettingsPanel = await _open_settings(main)
	if panel == null:
		return
	var right: float = -1.0
	for pair: Array in [
		[&"sound", "M", panel.sound_switch],
		[&"full_screen", "F11", panel.full_switch],
		[&"zoom", "Z", panel.close_button],
	]:
		var action: StringName = pair[0]
		var beside: Control = pair[2]
		var cap: UiWindow.KeyCap = panel.key_caps.get(action, null)
		assert_not_null(cap, "%s: a key cap" % action)
		if cap == null:
			continue
		assert_eq(cap.letter, str(pair[1]), "%s: its key" % action)
		assert_true(cap.cap_drawn.has_area(), "%s: painted" % action)
		var rect: Rect2 = cap.get_global_rect()
		assert_gt(rect.position.x, beside.get_global_rect().end.x, "%s: at the right" % action)
		assert_almost_eq(
			rect.get_center().y, beside.get_global_rect().get_center().y, 1.0, "%s: level" % action
		)
		if right >= 0.0:
			assert_eq(rect.end.x, right, "%s: in line with the one above" % action)
		right = rect.end.x
	assert_eq(panel.key_caps.size(), 3, "no key puts the windows back")

	var tips: Array[Control] = [
		panel.sound_switch,
		panel.less_button,
		panel.pips,
		panel.more_button,
		panel.full_switch,
		panel.whole_button,
		panel.close_button,
		panel.back_button,
	]
	for control: Control in tips:
		var said: String = main.ui.tip.text_for(control)
		assert_ne(said, "", "%s: a tooltip" % control.name)
		assert_false(said.contains("\n"), "%s: unbroken" % control.name)
		assert_lte(float(UiText.width(said)), UiTip.WIDTH, "%s: of one line" % said)
	assert_eq(
		main.ui.tip.text_for(panel.back_button),
		"Put every window back in its place",
		"the bar's Reset's own"
	)


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_else_changes() -> void:
	var writer: FileAccess = FileAccess.open(_settings_path, FileAccess.WRITE)
	writer.store_string(OLD_FILE)
	writer.close()
	var kept := SoundSettings.new(_settings_path)
	assert_true(kept.muted(), "muted as it was")
	assert_true(kept.help_seen(), "help seen")
	assert_eq(kept.volume(), 10, "at the full volume")
	var main: Main = _main(ROOM_LARGE, SoundSettings.new(_settings_path))
	var windows: UiWindows = main.ui.windows
	assert_true(main.sound.is_muted(), "the game starts muted")
	assert_false(windows.is_open(UiRoot.HELP), "with no welcome")
	assert_true(windows.is_open(UiRoot.JOURNAL), "the journal open")
	assert_eq(windows.window(UiRoot.JOURNAL).position, Vector2(300, 120), "where it was")
	assert_false(windows.is_open(SettingsPanel.ID), "Settings closed")
	# A volume written keeps every other choice, and they it.
	main.sound.set_volume(6)
	assert_true(kept.muted() and kept.help_seen(), "the volume leaves the choices alone")
	main.sound.set_muted(false)
	windows.close_window(UiRoot.JOURNAL)
	assert_eq(kept.volume(), 6, "and they leave it alone")

	# Every key but the one new row, in the order it was.
	var keys: Array[String] = []
	for entry: Array in KeyBook.entries():
		keys.append(str(entry[0]))
	assert_eq(keys.count("S"), 1, "one new key")
	keys.erase("S")
	var before: String = "H,Esc,- +,A,U,B,1-7,1-3,Q E,Tab,Shift+Tab,J,O,T,L,W,G,Z,M,F11,F3"
	assert_eq(",".join(keys), before, "the rest as they were")
	var wiki: String = FileAccess.get_file_as_string("res://docs/wiki/index.html")
	assert_true(wiki.contains('<h3 id="settings">Settings (<kbd>S</kbd>)</h3>'), "the wiki has it")
