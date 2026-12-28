extends MainFixture
## Acceptance tests for specs/335-the-hero-window-tells-the-truth/spec.md, one per requirement.

const RICH: int = 10_000_000
const KNIGHT: StringName = &"knight"
const TINKER: StringName = &"tinker"
const MAGE: StringName = &"mage"
const HAT: StringName = &"wide_brim"
const COLOURWAY: StringName = &"knight_verdigris"
const NAP_SECONDS: float = 600.0
## Each class with an ability skin tried on, and the skin.
const TRIED: Dictionary[StringName, StringName] = {
	&"knight": &"cinder_cleave_duskfire",
	&"tinker": &"gadget_lob_ultraviolet",
	&"bard": &"ballad_bluesong",
}


## A Main of the test before saves again as GUT frees it, after that test's own clearing.
func before_each() -> void:
	super()
	_drop_files()


func after_each() -> void:
	await _frames()
	_drop_files()
	super()


func _drop_files() -> void:
	for path: String in [_settings_path, _save_path, _save_path + SaveStore.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


# --- Helpers -------------------------------------------------------------------


## A main scene loaded from [param sim]'s save, or with null from the file as it stands, its
## windows remembered in this test's settings file.
func _loaded(sim: Simulation) -> Main:
	if sim != null:
		var saved: Dictionary = sim.to_save()
		assert_eq(Simulation.save_problems(saved), PackedStringArray(), "setup: a good save")
		assert_true(SaveStore.new(_save_path).write(saved), "setup: saved")
	var main: Main = make_main()
	main.save_store = SaveStore.new(_save_path)
	main.away_seconds_override = 0.0
	return _laid_out(main, ROOM_LARGE, SoundSettings.new(_settings_path))


## [param main]'s machine sleeps, and the time is played.
func _nap(main: Main) -> void:
	main.driver.advance(roundi(NAP_SECONDS * 1_000_000.0))
	await get_tree().process_frame
	assert_true(main.is_catching_up(), "setup: asleep")
	await wait_until(func() -> bool: return not main.is_catching_up(), 60.0, "awake")
	main.driver.set_process(false)
	main.world.set_process(false)
	main.hud.set_process(false)


## Puts a hero of [param class_id] on [param sim]'s bench and returns its id.
func _recruit_to_bench(sim: Simulation, class_id: StringName) -> int:
	bring_to_camp(sim, [class_id])
	sim.party.gold = RICH
	assert_eq(sim.party.bench[-1].class_id, class_id, "setup: benched")
	return sim.party.bench[-1].id


## The head's portrait and the scene's figure on [param shown] wear the hat and the colourway of
## its class.
func _check_worn(main: Main, shown: HeroWindow, colourway: StringName, what: String) -> void:
	assert_true(shown != null and shown.is_open(), "%s: open" % what)
	if shown == null:
		return
	var hero: Hero = main.simulation.party.hero(shown.hero_id)
	var worn := StringName("%s%s%s" % [colourway, HeroPortrait.HAT_MARK, HAT])
	assert_eq(
		shown.portrait.texture, HeroPortrait.of(hero.def().look(), worn), "%s: the portrait" % what
	)
	var figure: CharacterSprite = shown.hero_page.landscape.figure.sprite
	assert_not_null(figure, "%s: a figure" % what)
	if figure != null:
		assert_eq(figure.look.hat, HAT, "%s: the figure's hat" % what)
		assert_eq(figure.look.colourway, colourway, "%s: the figure's colours" % what)


## The ticks from one plain strike of [param hero] to the next, counted in a fight with a monster
## that does not fall, as each begins: a bolt lands sooner the nearer the monster has walked.
func _ticks_between_strikes(hero: Hero) -> float:
	var fighter: Combatant = hero.combatant()
	fighter.abilities.clear()
	var foe: Combatant = Combatant.from_monster(Content.monster(&"slime"), 1, 100)
	foe.max_health = 100_000_000
	foe.health = foe.max_health
	foe.damage = 0
	var battle := Battle.new([fighter], [foe], 0.0, 6.0, true, SimRng.new(3))
	var begun: Array[int] = []
	for i: int in 400:
		battle.step()
		if not _of_kind(battle.drain_events(), SimEvent.Kind.ATTACK_STARTED, hero.id).is_empty():
			begun.append(battle.tick)
	assert_gt(begun.size(), 5, "setup: it strikes")
	return (begun[-1] - begun[0]) / (begun.size() - 1.0) if begun.size() > 5 else 1.0


## The sentence of the first line whole on screen in [param view], and how far under the top of
## the view it stands.
func _line_at_top(view: JournalView) -> Array:
	var top: float = view.scroll.global_position.y
	for i: int in view._journal.count():
		var y: float = view.row(i).global_position.y
		if view.row(i).visible and y >= top:
			return [view.sentence_label(i).text, y - top]
	return []


# --- R1 ------------------------------------------------------------------------


func test_r1_the_attack_speed_is_the_one_fought_at() -> void:
	var main: Main = _main()
	var quickness: TrainingDef.Stat = TrainingDef.Stat.QUICKNESS
	var cases: Array[Array] = [
		[&"rogue", 0], [&"rogue", 3], [&"rogue", 4], [&"rogue", 15], [&"knight", 0], [&"bard", 0]
	]
	var said: Dictionary[String, String] = {}
	for case: Array in cases:
		var class_id: StringName = case[0]
		var points: int = case[1]
		for hero: Hero in main.simulation.party.heroes:
			if hero.class_id != class_id:
				continue
			hero.paragon.set_rank(quickness, points)
			main.hud.hero_windows.open(hero.id)
			main.hud.advance(STEP)
			var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
			var text: String = shown.stats.value_labels[&"stat_attack_speed"].text
			var struck: float = 1.0 / GamePace.real_of_ticks(_ticks_between_strikes(hero))
			assert_almost_eq(text.to_float(), struck, 0.011, "%s with %d" % [class_id, points])
			said["%s %d" % [class_id, points]] = text
			var reason: String = shown.stats.reason_labels[&"stat_attack_speed"].text
			var expected: String = "+%d%% Quickness" % (points * 3) if points > 0 else ""
			assert_eq(reason, expected, "%s with %d: its reason" % [class_id, points])
	assert_eq(
		said,
		(
			{
				"rogue 0": "2.14/s",
				"rogue 3": "2.34/s",
				"rogue 4": "2.40/s",
				"rogue 15": "3.11/s",
				"knight 0": "0.94/s",
				"bard 0": "1.15/s",
			}
			as Dictionary[String, String]
		),
		"as measured"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_looks_show_from_the_first_frame() -> void:
	var sim := Simulation.new(1)
	# Kept from the guardian: a hero who is down as the machine wakes shows a skull for a face.
	sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	for id: StringName in [HAT, COLOURWAY]:
		wear_colourway(sim, KNIGHT, id)
	sim.step()
	var main: Main = _loaded(sim)
	var knight: Hero = main.simulation.party.heroes[0]
	main.hud.hero_windows.open(knight.id)
	_check_worn(main, main.hud.hero_windows.window_of(knight.id), COLOURWAY, "loaded")

	await _nap(main)
	_check_worn(main, main.hud.hero_windows.window_of(knight.id), COLOURWAY, "after a sleep")

	assert_true(main.simulation.party.bench.is_empty(), "setup: no bench window yet")
	var id: int = _recruit_to_bench(main.simulation, TINKER)
	wear_colourway(main.simulation, TINKER, HAT)
	_frame(main)
	main.hud.hero_windows.open_hero(id)
	_check_worn(main, main.hud.hero_windows.window_of(id), &"", "the bench's")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_preview_plays_as_the_fight_does() -> void:
	var tried: Dictionary[StringName, bool] = {}
	for classes: Array[StringName] in class_parties():
		var sim := Simulation.new(1)
		for place: int in classes.size():
			stand_in(sim.party, classes[place], place)
		var main: Main = _main_of(sim, ROOM_LARGE)
		_frame(main)
		for hero: Hero in main.simulation.party.heroes:
			if TRIED.has(hero.class_id):
				_check_tried_on(main, hero)
				tried[hero.class_id] = true
		main.free()
	assert_eq(tried.size(), TRIED.size(), "every one tried on")


## The skin [constant TRIED] has for [param hero], tried on, plays its ability with the poses the
## ability has in the world.
func _check_tried_on(main: Main, hero: Hero) -> void:
	var ability: AbilityDef = Content.ability(Content.cosmetic(TRIED[hero.class_id]).ability)
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.LOOKS)
	var page: HeroLooksPage = main.hud.hero_windows.window_of(hero.id).looks_page
	page.try_on(TRIED[hero.class_id])

	var ticks: int = Combatant.seconds_to_ticks(ability.windup)
	var tick: int = main.simulation.tick
	var kind: SimEvent.Kind = SimEvent.Kind.ABILITY_STARTED
	var event := SimEvent.new(kind, tick, hero.id, hero.id, ticks)
	event.ability_id = ability.id
	FightMoves.new().heard(main.world, event, true)
	var fought: CharacterMoves = main.world.character(hero.id).moves
	var tried: CharacterMoves = page.figure.moves
	assert_not_null(fought._main, "%s: setup: it moves in the world" % ability.id)
	assert_not_null(tried._main, "%s: it moves on the page" % ability.id)
	if fought._main == null or tried._main == null:
		return
	assert_almost_eq(tried._main.lead, fought._main.lead, 0.0001, "%s: wind-up" % ability.id)
	assert_almost_eq(tried._main.recover, fought._main.recover, 0.0001, "%s: recovery" % ability.id)
	for share: float in [0.5, 0.45, 0.2]:  # drawn back, about to strike, just after
		for moves: CharacterMoves in [fought, tried]:
			moves.advance(
				fought._main.lead * share if moves == fought else tried._main.lead * share
			)
		assert_eq(tried.turns.keys(), fought.turns.keys(), "%s: the pose" % ability.id)
		for part: StringName in tried.turns:
			var turned: float = fought.turns.get(part, INF)
			assert_almost_eq(tried.turns[part], turned, 0.0001, "%s: its %s" % [ability.id, part])


# --- R4 ------------------------------------------------------------------------


func test_r4_the_journal_holds_still_under_a_reader() -> void:
	var kept: Array = []
	for i: int in 20:
		kept.append({"time": "1:00", "words": "Kept %d" % i, "tone": "bone"})
	# Lines before, lines written, where the reader is (-1: the end), what it is called.
	var cases: Array[Array] = [
		[[], 45, 7 * JournalView.ROW_PITCH, "room for more"],
		[[], 45, 7 * JournalView.ROW_PITCH + 5, "between two rows"],
		[[], 40, -1, "at the end of a list that grows"],
		[[], Journal.CAPACITY, 7 * JournalView.ROW_PITCH, "a full journal"],
		[kept + kept, 0, 3 * JournalView.ROW_PITCH, "older lines, no new one yet"],
		[kept, 25, 22 * JournalView.ROW_PITCH, "either side of the rule"],
	]
	for case: Array in cases:
		var what: String = case[3]
		var main: Main = _main()
		main.hud.journal.restore(case[0])
		var written: int = case[1]
		for i: int in written:
			main.hud.journal.write("Line %d" % i)
		main.ui.windows.open_window(UiRoot.JOURNAL)
		var view: JournalView = main.ui.windows.window(UiRoot.JOURNAL).content as JournalView
		view.refresh()
		await _frames()
		await _frames()
		var at: int = case[2]
		view.scroll.scroll_vertical = at if at >= 0 else 100_000
		await _frames()
		assert_gt(view.scroll.scroll_vertical, 0, "%s: setup: scrolled" % what)
		var before: Array = _line_at_top(view)
		for i: int in 3:
			main.hud.journal.write("New %d" % i)
			view.refresh()
			await _frames()
			assert_eq(_line_at_top(view), before, "%s: after %d" % [what, i + 1])

		view.scroll.scroll_vertical = 0
		await _frames()
		main.hud.journal.write("Newest")
		view.refresh()
		await _frames()
		assert_eq(_line_at_top(view), ["Newest", 0.0], "%s: at the top it appears" % what)
		main.free()


## A full journal drops its oldest line for each new one, so a reader at the very end cannot keep
## that line: the list stays at its end, and what is on screen moves on by one line each time.
func test_r4_the_end_of_a_full_journal_moves_on_a_line() -> void:
	var main: Main = _main()
	for i: int in Journal.CAPACITY:
		main.hud.journal.write("Line %d" % i)
	main.ui.windows.open_window(UiRoot.JOURNAL)
	var view: JournalView = main.ui.windows.window(UiRoot.JOURNAL).content as JournalView
	view.refresh()
	await _frames()
	await _frames()
	view.scroll.scroll_vertical = 100_000
	await _frames()
	var end: int = view.scroll.scroll_vertical
	assert_gt(end, 0, "setup: scrolled")
	var before: Array = _line_at_top(view)
	var first: String = before[0]
	var top: int = first.trim_prefix("Line ").to_int()
	assert_gt(top, 0, "setup: a line at the top")
	for i: int in 3:
		main.hud.journal.write("New %d" % i)
		view.refresh()
		await _frames()
		assert_eq(main.hud.journal.count(), Journal.CAPACITY, "the oldest line is dropped")
		assert_eq(view.scroll.scroll_vertical, end, "still at the end after %d" % (i + 1))
		var moved: Array = ["Line %d" % (top + i + 1), before[1]]
		assert_eq(_line_at_top(view), moved, "one line on after %d" % (i + 1))
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_the_bench_window_keeps_its_hero() -> void:
	var sim := Simulation.new(1)
	var alone: Dictionary = {}
	var tinker: int = _recruit_to_bench(sim, TINKER)
	alone = sim.to_save()
	var mage: int = _recruit_to_bench(sim, MAGE)
	var main: Main = _loaded(sim)
	main.hud.hero_windows.open_hero(tinker)
	main.hud.hero_windows.open_hero(mage)  # on the window already open
	assert_eq(main.hud.hero_windows.open_ids(), [mage] as Array[int], "setup: the Mage's")
	main.free()

	main = _loaded(null)
	assert_eq(main.hud.hero_windows.open_ids(), [mage] as Array[int], "loaded: the same hero")
	await _nap(main)
	assert_eq(main.hud.hero_windows.open_ids(), [mage] as Array[int], "after a sleep: the same")
	main.free()

	# The hero it showed is not on the bench of this save.
	assert_true(SaveStore.new(_save_path).write(alone), "setup: a save with the Tinker alone")
	main = _loaded(null)
	assert_eq(main.simulation.party.bench.size(), 1, "setup: one on the bench")
	assert_eq(main.hud.hero_windows.open_ids(), [] as Array[int], "closed")
	main.free()

	# Settings that do not say whose it was.
	SettingsFile.keep(_settings_path, UiWindows.SETTINGS_KEY, {"hero_bench": {"open": true}})
	main = _loaded(null)
	assert_eq(main.hud.hero_windows.open_ids(), [] as Array[int], "nobody named: closed")


# --- R6 ------------------------------------------------------------------------


func test_r6_gold_does_not_reword_the_talents() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	set_party_level(sim, 40)
	var knight: Hero = sim.party.heroes[0]
	var price: int = Training.reset_price(knight)
	knight.set_talents(AbilityTree.nodes(knight.def()).slice(0, 3))
	sim.party.gold = price * 10
	main.hud.hero_windows.open(knight.id, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = main.hud.hero_windows.window_of(knight.id).abilities
	var reset: UiButton = tab.points.reset_button
	main.hud.advance(STEP)
	assert_false(reset.disabled, "setup: the reset can be paid")
	var worded: int = tab.worded
	var fight: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fight, LIMIT_TICKS_10_MIN), "setup: a fight")
	main.hud.advance(STEP)
	assert_true(reset.disabled, "in a fight")
	assert_eq(tab.worded, worded + 1, "the fight's start is shown")
	var ticks: int = 0
	while sim.expedition.battle != null and ticks < LIMIT_TICKS_90_S:
		sim.party.gold += 7
		main.hud.advance(STEP)
		assert_eq(tab.worded, worded + 1, "gold in a fight rewords nothing")
		sim.step()
		ticks += 1
	assert_gt(ticks, 3, "setup: a fight of some length")
	main.hud.advance(STEP)
	assert_eq(tab.worded, worded + 2, "its end is shown")
	assert_false(reset.disabled, "and the reset can be had")

	# The moment the price can be paid, and the moment it no longer can.
	sim.party.gold = price - 3
	main.hud.advance(STEP)
	assert_true(reset.disabled, "too poor")
	assert_eq(tab.points.reset_reason_label.text, "Not enough gold")
	worded = tab.worded
	for i: int in 6:
		sim.party.gold += 1
		main.hud.advance(STEP)
		assert_eq(reset.disabled, sim.party.gold < price, "at %d of %d" % [sim.party.gold, price])
	assert_eq(tab.worded, worded + 1, "worded once on the way up")
	sim.party.gold = price - 1
	main.hud.advance(STEP)
	assert_true(reset.disabled, "short again")
	assert_eq(tab.worded, worded + 2, "and once on the way down")
	for i: int in 10:
		main.hud.advance(STEP)
	assert_eq(tab.worded, worded + 2, "a still frame rewords nothing")
