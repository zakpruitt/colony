extends MainFixture
## Spec 210, where windows open: a window's first place clear of the frame's left column (the
## place plate and the goals plate) and its foot (the hero frames, the button bar and the
## ticker), the left windows beside the goals, hero windows opened together each showing a title,
## two bar windows on a side apart, a chosen place kept, and an open window left where it is.

const ROOMS: Array[Vector2i] = [ROOM_LARGE, ROOM_SMALL]
## The left windows of the bar, which start beside the goals.
const LEFT_IDS: Array[StringName] = [UiRoot.JOURNAL, &"tally", UiRoot.ORDERS]
## How tall a strip of every title bar shows clear of the windows in front of it.
const TITLE_SHOWN: float = 20.0


## A new game laid out for [param room] with three goals up and a line in the ticker, every
## window closed.
func _started(room: Vector2i, settings: SoundSettings = null) -> Main:
	UiWindow.eases = false
	var main: Main = _main(room, settings)
	var hud: Hud = main.hud
	main.simulation.party.gold = 1_000_000  # a third goal: buy an upgrade
	hud.journal.announce("Mira learned Lockpicking at Mossy Hollow 12, far below")
	hud.advance(STEP)
	hud.goals_view.catch_up()
	_close_every_window(main)
	return main


func _close_every_window(main: Main) -> void:
	for id: StringName in main.ui.windows.ids():
		main.ui.windows.close_window(id)


## The bar's windows' ids.
func _bar_ids(main: Main) -> Array[StringName]:
	var made: Array[StringName] = []
	for id: StringName in main.ui.windows.ids():
		if main.ui.windows.window(id).on_bar:
			made.append(id)
	return made


## The pieces of the frame a first place keeps clear of, by name, as they stand now.
func _frame_rects(main: Main) -> Dictionary[String, Rect2]:
	var hud: Hud = main.hud
	var made: Dictionary[String, Rect2] = {
		"place plate": hud.place_panel.get_global_rect(),
		"goals plate": hud.goals_view.get_global_rect(),
		"button bar": main.ui.bar.get_global_rect(),
		"ticker": hud.ticker.get_global_rect(),
	}
	for frame: HeroFrameView in hud.frames:
		made[String(frame.name)] = frame.get_global_rect()
	return made


## The foot of the frame's top band, which the place plate, the purse and the boss bar keep
## inside, in UI pixels.
func _band_foot(main: Main) -> float:
	return ceilf(main.ui.world_to_ui(Vector2(0, HudFrame.TOP_BAND)).y)


## Opens the window [param id] (a hero's window for a hero window's id) alone and gives it time
## to settle.
func _open_alone(main: Main, id: StringName) -> UiWindow:
	_close_every_window(main)
	if String(id).begins_with(HeroWindows.PREFIX):
		var shown: HeroWindow = main.ui.windows.window(id) as HeroWindow
		main.hud.hero_windows.open(shown.hero_id)
	else:
		main.ui.windows.open_window(id)
	await _frames()
	return main.ui.windows.window(id)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_first_place_is_clear_of_the_frame() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _started(room)
		assert_eq(main.hud.goals.lines().size(), 3, "%s: three goals up" % room)
		assert_true(main.hud.ticker.visible, "%s: a line in the ticker" % room)
		var ids: Array[StringName] = _bar_ids(main)
		ids.append(HeroWindows.id_for(0))
		for id: StringName in ids:
			var shown: UiWindow = await _open_alone(main, id)
			assert_true(shown.is_open(), "%s: %s open" % [room, id])
			var rect: Rect2 = shown.get_rect()
			var frame: Dictionary[String, Rect2] = _frame_rects(main)
			var goals: Rect2 = frame["goals plate"]
			# The x a window clear of the goals would need, and the most the room holds.
			var beside: float = goals.end.x + HudFrame.FRAME_GAP
			var most: float = room.x - UiRoot.PLACE_GAP - rect.size.x
			for piece: String in frame:
				if piece == "goals plate" and beside > most:
					continue
				assert_false(
					rect.intersects(frame[piece]),
					"%s: %s at %s clear of the %s at %s" % [room, id, rect, piece, frame[piece]]
				)
			if beside > most:  # it covers no more of the goals than the room forces
				assert_eq(rect.position.x, most, "%s: %s as far right as it goes" % [room, id])
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_left_windows_start_beside_the_goals() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _started(room)
		var ids: Array[StringName] = LEFT_IDS.duplicate()
		ids.append(HeroWindows.id_for(0))
		for id: StringName in ids:
			var shown: UiWindow = await _open_alone(main, id)
			var goals: Rect2 = main.hud.goals_view.get_global_rect()
			var x: float = minf(
				goals.end.x + HudFrame.FRAME_GAP, room.x - UiRoot.PLACE_GAP - shown.size.x
			)
			var y: float = _band_foot(main) + HudFrame.FRAME_GAP
			assert_eq(shown.position, Vector2(x, y), "%s: %s beside the goals" % [room, id])
		var band: float = _band_foot(main)
		assert_gte(
			band, main.hud.place_panel.get_global_rect().end.y, "%s: the plate in the band" % room
		)
		assert_gte(band, main.hud.purse.get_global_rect().end.y, "%s: the purse in the band" % room)
		for id: StringName in [UiRoot.HELP, ShopWindow.ID, AreaMapWindow.ID]:
			var shown: UiWindow = await _open_alone(main, id)
			var purse: Rect2 = main.hud.purse.get_global_rect()
			assert_false(
				shown.get_rect().intersects(purse), "%s: %s clear of the purse" % [room, id]
			)
			assert_gt(
				shown.position.x,
				main.hud.goals_view.get_global_rect().end.x,
				"%s: %s on the right" % [room, id]
			)
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_hero_windows_each_show_a_title() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _started(room)
		var heroes: Array[Hero] = main.simulation.party.heroes
		for count: int in range(2, heroes.size() + 1):
			_close_every_window(main)
			var opened: Array[HeroWindow] = []
			for i: int in count:
				main.hud.hero_windows.open(heroes[i].id)
				opened.append(main.hud.hero_windows.window_of(heroes[i].id))
			await _frames()
			var order: Array[UiWindow] = main.ui.windows.order()
			for shown: HeroWindow in opened:
				assert_true(
					shown.is_open(), "%s, %d open: %s open" % [room, count, shown.window_id]
				)
				var title: Rect2 = shown.title_bar.get_global_rect()
				assert_true(
					Rect2(Vector2.ZERO, Vector2(room)).encloses(title),
					"%s, %d open: %s's title in the room" % [room, count, shown.window_id]
				)
				for other: HeroWindow in opened:
					if order.find(other) <= order.find(shown):
						continue  # not in front of it
					var under: Rect2 = title.intersection(other.get_rect())
					var clear: float = title.size.y - (under.size.y if under.has_area() else 0.0)
					assert_gte(
						clear,
						TITLE_SHOWN,
						(
							"%s, %d open: %s's title %s under %s at %s"
							% [
								room,
								count,
								shown.window_id,
								title,
								other.window_id,
								other.get_rect()
							]
						)
					)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_two_on_a_side_stand_apart() -> void:
	var main: Main = _started(ROOM_LARGE)
	for pair: Array[StringName] in [
		[UiRoot.JOURNAL, &"tally"] as Array[StringName],
		[ShopWindow.ID, AreaMapWindow.ID] as Array[StringName],
	]:
		_close_every_window(main)
		main.ui.windows.open_window(pair[0])
		await _frames()
		main.ui.windows.open_window(pair[1])
		await _frames()
		var first: Rect2 = main.ui.windows.window(pair[0]).get_rect()
		var second: Rect2 = main.ui.windows.window(pair[1]).get_rect()
		assert_false(
			first.intersects(second), "%s at %s, %s at %s" % [pair[0], first, pair[1], second]
		)
		var frame: Dictionary[String, Rect2] = _frame_rects(main)
		for piece: String in frame:
			assert_false(second.intersects(frame[piece]), "%s clear of the %s" % [pair[1], piece])
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_chosen_place_is_kept() -> void:
	var main: Main = _started(ROOM_LARGE, SoundSettings.new(_settings_path))
	var windows: UiWindows = main.ui.windows
	var journal: UiWindow = windows.window(UiRoot.JOURNAL)
	windows.open_window(UiRoot.JOURNAL)
	await _frames()
	_drag(main.ui, journal, Vector2(120, 200))
	var put: Vector2 = journal.position
	assert_true(journal.placed, "the journal was moved")
	windows.close_window(UiRoot.JOURNAL)
	windows.open_window(UiRoot.JOURNAL)
	await _frames()
	assert_eq(journal.position, put, "closed and opened, where it was put")
	# A window never moved takes the new first place, beside the goals, alone.
	windows.close_window(UiRoot.JOURNAL)
	var tally: UiWindow = windows.window(&"tally")
	windows.open_window(&"tally")
	await _frames()
	var goals: Rect2 = main.hud.goals_view.get_global_rect()
	assert_eq(tally.position.x, goals.end.x + HudFrame.FRAME_GAP, "the tally beside the goals")
	windows.close_window(&"tally")
	windows.open_window(UiRoot.JOURNAL)
	main.free()

	var again: Main = _main(ROOM_LARGE, SoundSettings.new(_settings_path))
	var kept: UiWindow = again.ui.windows.window(UiRoot.JOURNAL)
	assert_true(kept.is_open(), "open as it was left")
	assert_eq(kept.position, put, "after a restart, where it was put")
	again.ui.windows.close_window(UiRoot.JOURNAL)
	again.ui.windows.open_window(UiRoot.JOURNAL)
	assert_eq(kept.position, put, "and there again when opened")


# --- R6 ------------------------------------------------------------------------


func test_r6_an_open_window_stays() -> void:
	var main: Main = _started(ROOM_LARGE)
	var hud: Hud = main.hud
	main.ui.windows.open_window(UiRoot.JOURNAL)
	hud.hero_windows.open(main.simulation.party.heroes[0].id)
	await _frames()
	var journal: UiWindow = main.ui.windows.window(UiRoot.JOURNAL)
	var hero: UiWindow = hud.hero_windows.window_of(main.simulation.party.heroes[0].id)
	var goals: Rect2 = hud.goals_view.get_global_rect()
	assert_eq(journal.position.x, goals.end.x + HudFrame.FRAME_GAP, "the journal beside the goals")
	var journal_at: Vector2 = journal.position
	var hero_at: Vector2 = hero.position
	var before: Array[String] = hud.goals.lines()
	var e: Expedition = main.simulation.expedition
	e.deepest_depth += 1  # the goal of reaching the next stage is done
	for i: int in 240:
		hud.advance(STEP)
	hud.goals_view.catch_up()
	await _frames()
	assert_ne(hud.goals.lines(), before, "the goals moved on: %s" % [hud.goals.lines()])
	assert_eq(journal.position, journal_at, "the journal stays where it opened")
	assert_eq(hero.position, hero_at, "the hero's window stays where it opened")
	main.free()
