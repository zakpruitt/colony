extends MainFixture
## Acceptance tests for specs/321-the-session-holds/spec.md. A sleep is given as the time between
## two frames, to the driver or, behind the bar, to the clock the bar was last moved by: no test can
## put the machine to sleep.

const SECOND: int = 1_000_000
const HOUR: float = 3600.0
const CLAYPITS: StringName = &"claypits"
const KING: StringName = &"slime_king"
const KING_STAGE: int = 5
const BEATEN: String = "Beaten by the Slime King on Mossy Hollow 5"
const STRONG: int = 60

# --- Helpers -------------------------------------------------------------------


## [param main]'s next frame comes [param seconds] after its last.
func _sleep(main: Main, seconds: float) -> void:
	main.driver.advance(roundi(seconds * SECOND))
	await get_tree().process_frame


## The bar's next frame comes [param seconds] after its last.
func _sleep_behind_the_bar(main: Main, seconds: float) -> void:
	main._last_slice_usec -= roundi(seconds * SECOND)
	main._catch_up()


## Waits for the time away to be played, then lays the game out to be played by hand again.
## Returns the tick the replay ended on.
func _awake(main: Main) -> int:
	var ended: Array[int] = []
	main.caught_up.connect(
		func(_report: AwayReport) -> void: ended.append(main.simulation.tick), CONNECT_ONE_SHOT
	)
	# A short time away can fit in one slice. Waiting after it has ended lets a frame be played live.
	if main.is_catching_up():
		await wait_until(func() -> bool: return not main.is_catching_up(), 60.0, "the bar fills")
	main.driver.set_process(false)
	main.world.set_process(false)
	main.effects.set_process(false)
	main.hud.set_process(false)
	main.hud_layer.layer = 129
	main.ui.layer = 130
	return ended[0] if ended.size() == 1 else -1


## Plays [param main] a frame at a time until [param done] holds; false if it never does.
func _played_until(main: Main, done: Callable) -> bool:
	for i: int in LIMIT_TICKS_10_MIN:
		if done.call():
			return true
		_frame(main, 1, 0.1)
	return done.call()


## Has the party meet the guardian of stage 5 and lose to it. True once it is down.
func _lose_to_the_king(main: Main) -> bool:
	var sim: Simulation = main.simulation
	var e: Expedition = sim.expedition
	var busy: Array[Expedition.State] = [Expedition.State.REVIVING, Expedition.State.FIGHTING]
	_played_until(main, func() -> bool: return not busy.has(e.state))
	sim.set_guardian_order(e.guardian_order)  # sent in: a beaten party is wary
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	if not _played_until(main, func() -> bool: return e.battle != null):
		return false
	for fighter: Combatant in e.battle.heroes:
		fighter.health = 0
	return _played_until(main, func() -> bool: return e.state == Expedition.State.REVIVING)


## All that [param tally] has counted for the session of [param sim]'s heroes.
static func _session(tally: Tally, sim: Simulation) -> Dictionary:
	var counted: Dictionary = {"fights": tally.fights(), "side paths": tally.side_paths.lines()}
	for hero: Hero in sim.party.heroes:
		var of_hero: Array = [tally.quests(hero.id)]
		for measure: Tally.Measure in [
			Tally.Measure.DAMAGE, Tally.Measure.HEALING, Tally.Measure.TAKEN
		]:
			of_hero.append(tally.value(hero.id, measure, Tally.Span.SESSION))
			of_hero.append(tally.by_ability(hero.id, measure, Tally.Span.SESSION))
		counted[hero.id] = of_hero
	return counted


static func _window_order(windows: UiWindows) -> Array[StringName]:
	var ids: Array[StringName] = []
	for window: UiWindow in windows.order():
		ids.append(window.window_id)
	return ids


## True when the settings file says the window called [param id] is open.
func _kept_open(id: StringName) -> bool:
	var places: Dictionary = SettingsFile.read(_settings_path).get(UiWindows.SETTINGS_KEY, {})
	var entry: Dictionary = places.get(String(id), {})
	return entry.get("open", false) == true


## Where everything on [param view] lies, and what its texts say.
static func _layout(view: DefeatNoteView) -> Array:
	var laid: Array = [view.get_rect()]
	for label: Label in view.labels:
		laid.append([label.visible, label.text, label.position])
	for button: UiButton in view.buttons:
		laid.append([button.visible, button.text, button.get_rect()])
	return laid


# --- R1 ------------------------------------------------------------------------


func test_r1_a_sleep_behind_the_bar_is_played() -> void:
	var main: Main = _main()
	var before: int = main.simulation.tick
	await _sleep(main, HOUR)
	assert_true(main.is_catching_up(), "setup: the hour is being played")
	assert_false(main.replay.is_done(), "setup: and not all of it yet")
	_sleep_behind_the_bar(main, 50.0)
	assert_eq(main.replay.total_ticks, GamePace.ticks_in(HOUR), "under a minute adds nothing")
	_sleep_behind_the_bar(main, 0.5 * HOUR)
	var ended: int = await _awake(main)
	var ticks: int = GamePace.ticks_in(1.5 * HOUR)
	assert_almost_eq(ended - before, ticks, GamePace.ticks_in(5.0), "both times are played")
	assert_almost_eq(main.away_report.seconds, 1.5 * HOUR, 5.0, "and told")


func test_r1_under_the_cap_of_any_time_away() -> void:
	var main: Main = _main()
	await _sleep(main, 7 * HOUR)
	_sleep_behind_the_bar(main, 3 * HOUR)
	assert_eq(main.replay.total_ticks, GamePace.ticks_in(8 * HOUR), "eight hours in all")
	_sleep_behind_the_bar(main, HOUR)
	assert_eq(main.replay.total_ticks, GamePace.ticks_in(8 * HOUR), "and no more")
	assert_almost_eq(main.replay.report.seconds, 8 * HOUR, 0.01)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_sleep_keeps_the_sessions_counts() -> void:
	var main: Main = _main()
	# The same game, played with nobody watching and nobody asleep.
	var twin := Simulation.new(Main.SIMULATION_SEED, Main.STAGE_SHAPE)
	var counted := Tally.new()
	counted.side_paths.area = twin.expedition.place
	for sim: Simulation in [main.simulation, twin]:
		raise_party(sim, 12)
	for i: int in 1500:
		_frame(main, 1, 0.1)
	var before: Dictionary = _session(main.hud.tally.tally, main.simulation)
	var fights: int = main.hud.tally.tally.fights()
	assert_gt(fights, 0, "setup: fights before the sleep")
	var began: int = main.hud.tally._start_tick
	await _sleep(main, 900.0)
	await _awake(main)
	while twin.tick < main.simulation.tick:
		twin.step()
		for event: SimEvent in twin.drain_events():
			counted.observe(event)
	var tally: TallyWindow = main.hud.tally
	var now: Dictionary = _session(tally.tally, main.simulation)
	assert_gt(tally.tally.fights(), fights, "the sleep's fights are counted too")
	assert_ne(now, before)
	assert_eq(now, _session(counted, twin), "what they were plus what the sleep played")
	assert_eq(tally._start_tick, began, "the session began when it did")
	tally.spans.choose(Tally.Span.SESSION)
	main.ui.windows.open_window(TallyWindow.ID)
	assert_string_contains(tally.text.caption, "Session: %d fights in " % tally.tally.fights())
	# It goes on counting what is seen, once.
	for i: int in 1500:
		_frame(main, 1, 0.1)
		twin.step()
		for event: SimEvent in twin.drain_events():
			counted.observe(event)
	assert_eq(_session(tally.tally, main.simulation), _session(counted, twin), "and it goes on")


func test_r2_the_last_fight_is_the_one_told() -> void:
	var main: Main = _main()
	raise_party(main.simulation, 12)
	for i: int in 600:
		_frame(main, 1, 0.1)
	var woke_in: Dictionary[bool, bool] = {}
	for i: int in 12:
		await _sleep(main, 61.0 + i)
		await _awake(main)
		var tally: TallyWindow = main.hud.tally
		var fighting: bool = main.simulation.expedition.battle != null
		woke_in[fighting] = true
		var said: String = tally.text.fight_text()
		if fighting:
			assert_true(said.begins_with("This fight: "), said)
		else:
			assert_eq(said, TallyText.NO_FIGHT)
			for hero: Hero in main.simulation.party.heroes:
				var left: int = tally.tally.value(
					hero.id, Tally.Measure.DAMAGE, Tally.Span.LAST_FIGHT
				)
				assert_eq(left, 0, "no numbers under No fight yet")
		if woke_in.size() == 2:
			break
	assert_eq(woke_in.size(), 2, "setup: it woke in a fight and between two")


func test_r2_a_sleep_keeps_the_streak() -> void:
	var main: Main = _main()
	set_party_level(main.simulation, 8)
	assert_true(_lose_to_the_king(main), "setup: beaten")
	assert_true(_lose_to_the_king(main), "setup: and again")
	assert_eq(main.hud.defeat_note.lines()[0], BEATEN + " (2 times)", "setup")
	set_party_level(main.simulation, STRONG)  # no monster beats it while it sleeps
	await _sleep(main, 90.0)
	await _awake(main)
	assert_eq(main.away_report.wipes, 0, "setup: nothing else beat it")
	assert_eq(main.away_report.guardians_slain, 0, "setup: nor was the king beaten")
	assert_true(_lose_to_the_king(main), "a third time")
	assert_eq(main.hud.defeat_note.lines()[0], BEATEN + " (3 times)", "still in a row")


func test_r2_what_the_sleep_played_counts_in_the_streak() -> void:
	# Beaten once more by the king while asleep; then beating him while asleep.
	for won: bool in [false, true]:
		var main: Main = _main()
		var e: Expedition = main.simulation.expedition
		set_party_level(main.simulation, 8)
		assert_true(_lose_to_the_king(main), "setup: beaten")
		_played_until(main, func() -> bool: return e.state != Expedition.State.REVIVING)
		set_party_level(main.simulation, STRONG)
		main.simulation.set_guardian_order(e.guardian_order)
		before_guardian(main.simulation, KING_STAGE, 0.0, true, true)
		assert_true(_played_until(main, func() -> bool: return e.battle != null), "setup: he waits")
		for fighter: Combatant in e.battle.monsters if won else e.battle.heroes:
			fighter.health = 1 if won else 0
		await _sleep(main, 90.0)
		await _awake(main)
		assert_eq(main.away_report.guardians_slain, int(won), "setup: the king")
		assert_eq(main.away_report.wipes, int(not won), "setup: the party")
		var streak: DefeatNote.Streak = main.hud.defeat_note.streak
		assert_eq(streak.count, 0 if won else 2, "beaten asleep: %s" % won)
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_the_wheel_raises_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	var windows: UiWindows = main.ui.windows
	windows.open_window(UiRoot.JOURNAL)
	windows.open_window(UiRoot.ORDERS)
	await _frames()
	var behind: UiWindow = windows.window(UiRoot.JOURNAL)
	windows.window(UiRoot.ORDERS).place_at(behind.position + Vector2(40, 60), main.ui.room())
	var at: Vector2 = main.ui.ui_to_world(behind.get_global_rect().position + Vector2(20, 40))
	assert_eq(windows.window_at(at), behind, "setup: the one behind is under the mouse")
	var order: Array[StringName] = _window_order(windows)
	for wheel: MouseButton in [
		MOUSE_BUTTON_WHEEL_UP,
		MOUSE_BUTTON_WHEEL_DOWN,
		MOUSE_BUTTON_WHEEL_LEFT,
		MOUSE_BUTTON_WHEEL_RIGHT
	]:
		mouse_button(at, true, wheel)
		mouse_button(at, false, wheel)
		assert_eq(_window_order(windows), order, "wheel %d" % wheel)
	mouse_button(at, true)
	mouse_button(at, false)
	assert_eq(windows.front(), behind, "a press still raises it")


func test_r3_nor_does_a_click_on_the_note() -> void:
	var main: Main = _main(ROOM_LARGE)
	var windows: UiWindows = main.ui.windows
	assert_true(_lose_to_the_king(main), "setup: beaten")
	var note: DefeatNoteView = main.hud.defeat_note.panel
	windows.open_window(UiRoot.JOURNAL)
	windows.open_window(UiRoot.ORDERS)
	await _frames()
	var behind: UiWindow = windows.window(UiRoot.JOURNAL)
	var room := Vector2(main.ui.room())
	behind.place_at(note.position + Vector2(-20, -30), room)
	windows.window(UiRoot.ORDERS).place_at(Vector2(room.x, room.y), room)
	var on_note: Vector2 = note.get_global_rect().position + Vector2(4, 4)
	assert_eq(windows.window_at(main.ui.ui_to_world(on_note)), behind, "setup: over the journal")
	_click_ui(main.ui, on_note)
	assert_eq(windows.front(), windows.window(UiRoot.ORDERS), "the order stands")
	var beside: Vector2 = behind.get_global_rect().position + Vector2(4, 50)
	assert_false(note.get_global_rect().has_point(beside), "setup: beside the note")
	_click_ui(main.ui, beside)
	assert_eq(windows.front(), behind, "a click beside the note raises it")


# --- R4 ------------------------------------------------------------------------


func test_r4_one_writer_for_the_settings_file() -> void:
	var sound := SoundSettings.new(_settings_path)
	assert_true(sound.set_volume(4))
	var main: Main = _main(ROOM_LARGE, sound)
	main.ui.windows.open_window(UiRoot.JOURNAL)
	assert_true(sound.set_muted(true))
	main.ui.windows.open_window(UiRoot.ORDERS)
	assert_true(sound.set_help_seen(true))
	main.ui.windows.close_window(UiRoot.JOURNAL)
	# A write cut short left half a file beside the real one.
	var half: FileAccess = FileAccess.open(_settings_path + ".tmp", FileAccess.WRITE)
	half.store_string('{"sfx_muted": fal')
	half.close()
	var again := SoundSettings.new(_settings_path)
	assert_eq([again.volume(), again.muted(), again.help_seen()], [4, true, true], "sound's")
	assert_eq([_kept_open(UiRoot.ORDERS), _kept_open(UiRoot.JOURNAL)], [true, false], "windows")
	# The next write from either is whole, and leaves nothing beside it.
	main.ui.windows.open_window(UiRoot.JOURNAL)
	assert_false(FileAccess.file_exists(_settings_path + ".tmp"), "renamed into place")
	assert_eq(SoundSettings.new(_settings_path).volume(), 4, "with all that was in it")
	assert_true(_kept_open(UiRoot.JOURNAL), "and what is new")


func test_r4_a_write_cut_short_leaves_a_whole_file() -> void:
	assert_true(SettingsFile.write(_settings_path, {"sfx_volume": 7}))
	# Cut between the old file going and the new one taking its name.
	DirAccess.rename_absolute(_settings_path, _settings_path + SettingsFile.TEMP_SUFFIX)
	assert_eq(SoundSettings.new(_settings_path).volume(), 7, "the one beside it is read")
	assert_true(SoundSettings.new(_settings_path).set_muted(true), "and written on from")
	assert_eq(SoundSettings.new(_settings_path).volume(), 7)
	# A file that cannot be put in place: the one before it stands.
	var folder: String = _settings_path + ".folder"
	DirAccess.make_dir_absolute(folder)
	assert_false(SettingsFile.write(folder, {"a": 1}), "not written, and said so")
	DirAccess.remove_absolute(folder)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_note_at_rest_costs_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	assert_true(_lose_to_the_king(main), "setup: beaten")
	var note: DefeatNote = main.hud.defeat_note
	var view: DefeatNoteView = note.panel
	note.advance(STEP)
	var laid: Array = _layout(view)
	assert_eq(view.labels[0].text, BEATEN, "setup: it is told")
	var counts: Array[int] = [note.suggested, view.laid_out, WindowText.changes]
	for i: int in 30:
		sim.party.gold += 0 if i % 2 == 0 else 1  # gold that buys nothing yet changes no word
		note.advance(STEP)
		view.advance(STEP)
	assert_eq(view.shown_alpha(), 1.0, "it has faded in")
	assert_eq([note.suggested, view.laid_out, WindowText.changes], counts, "at rest, no work")
	assert_eq(_layout(view), laid)

	# What it says follows what it is read from, once.
	sim.party.gold = 1_000_000
	note.advance(STEP)
	assert_has(note.suggestions(), "Buy an upgrade", "the gold is there")
	assert_eq(view.laid_out, counts[1] + 1, "laid out once for it")
	note.advance(STEP)
	assert_eq(view.laid_out, counts[1] + 1)
	raise(sim.party.heroes[0], 8)
	note.advance(STEP)
	assert_eq(note.suggestions()[0], "Spend talent points", "there are points to spend")
	assert_eq(view.buttons[0].text, "Spend talent points", "as painted")
	assert_eq(view.laid_out, counts[1] + 2, "laid out once for them")

	# Laid out afresh from nothing, it is the same: no frame was needed for it to settle.
	laid = _layout(view)
	note.lift(main.ui)
	note.advance(STEP)
	assert_eq(_layout(view), laid)

	# Fading out: its colours step, and nothing else is done.
	_played_until(main, func() -> bool: return note._linger >= 0.0)
	note.advance(DefeatNote.LINGER_SECONDS)
	note.advance(STEP)
	counts = [note.suggested, view.laid_out]
	laid = _layout(view)
	for step: int in DefeatNote.FADE_COLOURS.size():
		var colour: Color = UiColours.colour(DefeatNote.FADE_COLOURS[step])
		assert_eq(_colour(view.labels[0]), colour, "step %d" % step)
		assert_eq(_layout(view), laid)
		assert_eq([note.suggested, view.laid_out] as Array[int], counts, "no work")
		note.advance(DefeatNote.FADE_STEP)
	assert_false(note.is_shown(), "then it goes")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_report_names_the_guardian_that_fell() -> void:
	var sim := Simulation.new(321)
	set_party_level(sim, STRONG)
	sim.expedition.travel.open[CLAYPITS] = true
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	var met: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, met, LIMIT_TICKS_90_S), "setup: the king")
	sim.set_destination(CLAYPITS, 1)
	var replay := AwayReplay.new(sim, 60.0)
	while not replay.run(SECOND):
		pass
	assert_eq(sim.expedition.area, CLAYPITS, "setup: the party went on")
	assert_eq(replay.report.guardians_slain, 1, "setup: one guardian fell")
	assert_eq(replay.report.deepest_guardian, KING, "and is the one named")
	# Told in the same report, a guardian of the area it went to.
	var travelling: Callable = func() -> bool:
		return sim.expedition.state == Expedition.State.TRAVELLING
	assert_true(step_until(sim, travelling, LIMIT_TICKS_90_S), "setup: no fight in hand")
	before_guardian(sim, KING_STAGE, 0.0, true, true)
	assert_true(step_until(sim, met, LIMIT_TICKS_90_S), "setup: the colossus")
	sim.expedition.battle.monsters[0].health = 1
	replay.add(60.0)
	while not replay.run(SECOND):
		pass
	assert_eq(replay.report.guardians_slain, 2, "setup: another")
	assert_eq(replay.report.deepest_guardian, &"clay_colossus", "as far on, and later")
