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
			var hero: bool = shown is HeroWindow  # a hero window may cover the goals (spec 218)
			for piece: String in frame:
				if piece == "goals plate" and (beside > most or hero):
					continue
				assert_false(
					rect.intersects(frame[piece]),
					"%s: %s at %s clear of the %s at %s" % [room, id, rect, piece, frame[piece]]
				)
			if beside > most and not hero:  # it covers no more of the goals than the room forces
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
			if shown is HeroWindow:  # centred in the room (spec 218)
				x = floorf((room.x - shown.size.x) / 2.0)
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
			if id == ShopWindow.ID:
				# Spec 251: the Camp is too wide to stand beside the goals at 960x540; it may
				# cover them, at the room's right.
				assert_eq(
					shown.get_rect().end.x,
					room.x - UiRoot.PLACE_GAP,
					"%s: Camp at the right" % room
				)
				continue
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
			var opened: Array[UiWindow] = []
			for i: int in count:
				main.hud.hero_windows.open(heroes[i].id)
				opened.append(main.hud.hero_windows.window_of(heroes[i].id))
			await _frames()
			for shown: UiWindow in opened:
				assert_true(shown.is_open(), "%s, %d open: %s" % [room, count, shown.window_id])
			_assert_titles_shown(main.ui, opened, "%s, %d open" % [room, count], TITLE_SHOWN)
		main.free()
	# A benched hero's window, opened with the four, shows its title and leaves theirs.
	for room: Vector2i in ROOMS:
		var main: Main = await _with_bench(room)
		var opened: Array[UiWindow] = []
		for hero: Hero in main.simulation.party.heroes:
			main.hud.hero_windows.open(hero.id)
			opened.append(main.hud.hero_windows.window_of(hero.id))
		var benched: Hero = main.simulation.party.bench[0]
		main.hud.hero_windows.open_hero(benched.id)
		opened.append(main.hud.hero_windows.window_of(benched.id))
		await _frames()
		assert_eq(opened[-1].window_id, HeroWindows.BENCH_ID, "%s: the bench's window" % room)
		_assert_titles_shown(main.ui, opened, "%s, four and the bench" % room, TITLE_SHOWN)
		main.free()


## Hero windows are one size, as tall as the open cascade lets them be: with one open a knight's
## tree and medallions show whole; more shorten every one so all four clear the foot, and closing
## back to one brings the whole tab back. Four scroll in either room.
func test_r3_hero_windows_shorten_only_for_a_long_cascade() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _started(room)
		var what: String = "%dx%d" % [room.x, room.y]
		var windows: HeroWindows = main.hud.hero_windows
		var heroes: Array[Hero] = main.simulation.party.heroes
		var knight: Hero = heroes[0]
		raise(knight, TalentPoints.last_paying_level(knight.def()) + 3)
		knight.set_talents(AbilityTree.nodes(knight.def()))
		windows.open(knight.id, HeroWindow.Page.TALENTS)
		for i: int in 3:
			main.hud.advance(STEP)
		await _frames()
		var shown: HeroWindow = windows.window_of(knight.id)
		var alone: Vector2 = shown.size
		_assert_whole_where_it_fits(shown, room, "%s, one open" % what)
		var opened: Array[UiWindow] = [shown]
		for i: int in range(1, heroes.size()):
			windows.open(heroes[i].id)
			opened.append(windows.window_of(heroes[i].id))
		await _frames()
		_assert_titles_shown(main.ui, opened, "%s, four open" % what, TITLE_SHOWN)
		var frame: Dictionary[String, Rect2] = _frame_rects(main)
		for other: UiWindow in opened:
			var named: String = "%s, four open: %s" % [what, other.window_id]
			assert_eq(other.size.y, shown.size.y, "%s as tall as the knight's" % named)
			for piece: String in frame:
				if piece == "goals plate":
					continue  # a hero window may cover the goals (spec 218)
				assert_false(
					other.get_global_rect().intersects(frame[piece]),
					"%s, four open: %s clear of the %s" % [what, other.window_id, piece]
				)
		assert_lt(shown.size.y, alone.y, "%s, four open: shortened" % what)
		assert_true(shown.scrolls(), "%s, four open: scrolls" % what)
		var bar: VScrollBar = shown.scroll.get_v_scroll_bar()
		assert_true(bar.visible, "%s, four open: bar visible" % what)
		shown.scroll.scroll_vertical = int(bar.max_value)
		await _frames()
		var foot: float = shown.abilities.paragon_cells[0].get_global_rect().end.y
		assert_eq(shown.get_global_rect().end.y - foot, HeroWindow.FOOT, what)
		for i: int in range(1, heroes.size()):
			windows.window_of(heroes[i].id).close()
		await _frames()
		assert_eq(shown.size, alone, "%s, one open again: the size of one alone" % what)
		_assert_whole_where_it_fits(shown, room, "%s, one open again" % what)
		main.free()


## [param shown], open alone in [param room], shows its talents tab whole at 1280x720; at 960x540
## the tree and its medallions are taller than the window and scroll (spec 220).
func _assert_whole_where_it_fits(shown: HeroWindow, room: Vector2i, what: String) -> void:
	if room == ROOM_LARGE:
		_assert_whole(shown, what)
	else:
		assert_true(shown.scrolls(), "%s: the page scrolls" % what)


## [param shown]'s talents tab shows whole: no scroll bar, 8 pixels under the medallions.
func _assert_whole(shown: HeroWindow, what: String) -> void:
	var cells: Array[ParagonCell] = shown.abilities.paragon_cells
	assert_true(cells[0].is_visible_in_tree(), "%s: setup: the medallions show" % what)
	assert_false(shown.scrolls(), "%s: the tree and its medallions whole" % what)
	assert_false(shown.scroll.get_v_scroll_bar().visible, "%s: no scroll bar" % what)
	var lowest: float = 0.0
	for cell: ParagonCell in cells:
		lowest = maxf(lowest, cell.get_global_rect().end.y)
	var under: float = shown.get_global_rect().end.y - lowest
	assert_eq(under, HeroWindow.FOOT, "%s: 8 pixels under the medallions" % what)


## A new game laid out for [param room] with a hero recruited onto the bench, every window
## closed.
func _with_bench(room: Vector2i) -> Main:
	var class_id: StringName = add_recruit_class()
	var main: Main = _started(room)
	var sim: Simulation = main.simulation
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, class_id, sim.party.heroes[0].id)
	_frame(main)
	sim.roster.recruit(class_id)
	_frame(main)
	await _frames()
	assert_eq(sim.party.bench.size(), 1, "%s: a hero on the bench" % room)
	_close_every_window(main)
	return main


# --- R4 ------------------------------------------------------------------------


## Spec 251: the Camp may overlap the Map, so Help and the Map are the two on the right.
func test_r4_two_on_a_side_stand_apart() -> void:
	var main: Main = _started(ROOM_LARGE)
	for pair: Array[StringName] in [
		[UiRoot.JOURNAL, &"tally"] as Array[StringName],
		[UiRoot.HELP, AreaMapWindow.ID] as Array[StringName],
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


## The windows [param first] and [param second] on [param main]'s layer, both open, do not meet.
func _assert_apart(main: Main, first: StringName, second: StringName, what: String) -> void:
	var one: UiWindow = main.ui.windows.window(first)
	var two: UiWindow = main.ui.windows.window(second)
	assert_true(one.is_open() and two.is_open(), "%s: both open" % what)
	assert_false(
		one.get_rect().intersects(two.get_rect()),
		"%s: %s at %s, %s at %s" % [what, first, one.get_rect(), second, two.get_rect()]
	)


## Spec 251: the Camp may overlap the Map, so Help and the Map are the two on the right.
func test_r4_apart_after_a_reset_and_a_change_of_room() -> void:
	var main: Main = _started(ROOM_LARGE)
	for pair: Array[StringName] in [
		[UiRoot.HELP, AreaMapWindow.ID] as Array[StringName],
		[UiRoot.JOURNAL, &"tally"] as Array[StringName],
	]:
		_close_every_window(main)
		main.ui.windows.open_window(pair[0])
		main.ui.windows.open_window(pair[1])
		await _frames()
		main.ui.windows.reset_places()
		await _frames()
		_assert_apart(main, pair[0], pair[1], "after Reset")
		for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
			main.ui.set_room_for_test(room)
			await _frames()
			_assert_apart(main, pair[0], pair[1], "in %s" % room)
	main.free()


func test_r4_two_saved_open_stand_apart() -> void:
	var first: Main = _started(ROOM_LARGE, SoundSettings.new(_settings_path))
	first.ui.windows.open_window(UiRoot.JOURNAL)
	first.ui.windows.open_window(&"tally")
	await _frames()
	first.free()
	var again: Main = _main(ROOM_LARGE, SoundSettings.new(_settings_path))
	await _frames()
	_assert_apart(again, UiRoot.JOURNAL, &"tally", "opened as the game starts")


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
	# The Rogue is to learn a skill with a longer name, so its goal and the goals plate widen.
	for each: Hero in main.simulation.party.heroes:
		if each.class_id == &"rogue":
			main.simulation.set_skill(each.id, &"trapspotter")
	for i: int in 240:
		hud.advance(STEP)
		main.ui.advance(STEP)
	hud.goals_view.catch_up()
	await _frames()
	assert_ne(hud.goals.lines(), before, "the goals moved on: %s" % [hud.goals.lines()])
	var wider: Rect2 = hud.goals_view.get_global_rect()
	assert_gt(wider.end.x, goals.end.x, "the goals plate is wider: %s, was %s" % [wider, goals])
	assert_eq(journal.position, journal_at, "the journal stays where it opened")
	assert_eq(hero.position, hero_at, "the hero's window stays where it opened")
	main.free()


# --- R7 ------------------------------------------------------------------------


## A banner showing over the tally at its first place: a click where it covers one of the
## tally's switches (its Session switch, or where the banner stands above that, a measure's tab)
## lands on the tally, and the banner stays until its time is up.
func test_r7_a_banner_takes_no_click() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _started(room)
		var what: String = "%dx%d" % [room.x, room.y]
		var tally: TallyWindow = main.hud.tally
		await _open_alone(main, &"tally")
		tally.spans.choose(Tally.Span.LAST_FIGHT)
		tally.measures.choose(Tally.Measure.DAMAGE)
		var moment: UiMoment = main.ui.moment
		var line: String = "+6% damage and healing for every point, on every hero going down"
		moment.announce(&"power", "Sharp Blades, rank 5", line)
		moment.advance(0.0)
		moment.advance(0.5)
		await _frames()
		var banner: Rect2 = moment.banner.get_global_rect()
		var switch: Control = tally.span_buttons[Tally.Span.SESSION]
		var target: Control = switch
		for measure: Tally.Measure in [Tally.Measure.TAKEN, Tally.Measure.HEALING]:
			if not banner.intersects(target.get_global_rect()):
				target = tally.tab_buttons[measure]
		var under: Rect2 = banner.intersection(target.get_global_rect())
		assert_true(under.has_area(), "%s: setup: the banner over a switch" % what)
		_click_ui(main.ui, under.get_center())
		await _frames()
		if target == switch:
			assert_eq(tally.spans.chosen(), Tally.Span.SESSION, "%s: Session chosen" % what)
		else:
			var chosen: int = tally.measures.chosen()
			assert_eq(tally.tab_buttons[chosen], target, "%s: the tab chosen" % what)
		assert_eq(moment.shown_headline(), "Sharp Blades, rank 5", "%s: the banner stays" % what)
		main.free()


## A click through a banner onto nothing of the layer leaves the keys to the game: Tab, pressed
## after it, opens a hero's window.
func test_r7_a_click_through_a_banner_leaves_the_keys() -> void:
	var main: Main = _started(ROOM_LARGE)
	var moment: UiMoment = main.ui.moment
	moment.announce(&"power", "Sharp Blades, rank 5", "+6% damage and healing")
	moment.advance(0.0)
	moment.advance(0.5)
	await _frames()
	_click_ui(main.ui, moment.banner.get_global_rect().get_center())
	await _frames()
	_press(main, KEY_TAB)
	assert_not_null(main.hud.hero_windows.top(), "Tab opens a hero's window")
	main.free()
