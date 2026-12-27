extends HudFixture
## Acceptance tests for specs/027-reading-the-party/spec.md, one per requirement.
##
## Most tests build a World on a seeded simulation with the CombatEffects and the Hud on it, every
## _process turned off, and step the simulation by hand. R6 and R7 also run the main scene, to see
## the game going on and every key reaching its owner.

const SEED: int = 1
const STRONG_LEVEL: int = 40
const KNIGHT: int = 1
const BARD: int = 3

var _main: Main
var _was_muted: bool = false


func before_each() -> void:
	_step_limit = LIMIT_TICKS_10_MIN
	_sim = Simulation.new(SEED)
	_build_hud(false)
	_main = null
	var bus: int = AudioServer.get_bus_index(SoundPlayer.BUS)
	_was_muted = bus >= 0 and AudioServer.is_bus_mute(bus)


func after_each() -> void:
	super()
	var bus: int = AudioServer.get_bus_index(SoundPlayer.BUS)
	if bus >= 0:
		AudioServer.set_bus_mute(bus, _was_muted)


# --- Helpers -------------------------------------------------------------------


func _in_state(state: Expedition.State) -> Callable:
	return func() -> bool: return _sim.expedition.state == state


func _at_depth(depth: int) -> Callable:
	return func() -> bool:
		return (
			_sim.expedition.depth == depth and _sim.expedition.state == Expedition.State.TRAVELLING
		)


## Takes a strong party down to depth 2, auto-push off, and leaves it travelling there.
func _down_to_two() -> bool:
	raise_party(_sim, STRONG_LEVEL)
	_sim.set_auto_push(false)
	_sim.set_target_depth(2)
	return _step_until(_at_depth(2))


## Lets the party hunt on its depth for 10 s, away from where it landed, and stop out of a fight.
func _walk_away() -> void:
	var depth: int = _sim.expedition.depth
	var until: int = _sim.tick + 100
	_step_until(func() -> bool: return _sim.tick >= until and _at_depth(depth).call())


## Emits [param kind] as the world does, stamped [param age] ticks ago.
func _emit(kind: SimEvent.Kind, source: int, target: int, amount: int, age: int = 0) -> void:
	_world.sim_event.emit(SimEvent.new(kind, _sim.tick - age, source, target, amount))


## Runs the main scene; the test's own world and HUD stop taking keys.
func _start_main() -> Main:
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	_hud.process_mode = Node.PROCESS_MODE_DISABLED
	_main = make_main()
	add_child_autofree(_main)
	return _main


func _alive_monsters() -> int:
	var count: int = 0
	for monster: Combatant in _sim.expedition.battle.monsters:
		if monster.is_alive():
			count += 1
	return count


func _party_percent() -> int:
	var health: int = 0
	var most: int = 0
	for hero: Hero in _sim.party.heroes:
		health += hero.health
		most += hero.max_health()
	return floori(100.0 * health / most)


# --- R1 ------------------------------------------------------------------------


func test_r1_status_line() -> void:
	var e: Expedition = _sim.expedition
	_hud.advance(0.0)
	assert_eq(e.state, Expedition.State.TRAVELLING)
	assert_eq(_hud.words.status_text(), "Hunting on stage 1", "travelling at the target depth")
	assert_eq(
		_hud.place_panel.status_label.text, _hud.words.status_text(), "the panel shows the line"
	)

	raise_party(_sim, STRONG_LEVEL)
	_sim.set_auto_push(false)
	_sim.set_target_depth(2)
	_sim.step()
	_hud.advance(0.0)
	assert_eq(e.state, Expedition.State.TRAVELLING)
	assert_eq(
		_hud.words.status_text(), "Heading on to stage 2", "travelling toward a further target"
	)

	assert_true(_step_until(_in_state(Expedition.State.FIGHTING)), "a fight starts")
	var count: int = _alive_monsters()
	assert_gt(count, 1, "with several monsters")
	assert_eq(
		_hud.words.status_text(), "Fighting %d monsters" % count, "fighting ordinary monsters"
	)
	var healths: Array[int] = []
	for monster: Combatant in e.battle.monsters:
		healths.append(monster.health)
	for monster: Combatant in e.battle.monsters.slice(1):
		monster.health = 0
	_hud.advance(0.0)
	assert_eq(_hud.words.status_text(), "Fighting 1 monster", "one monster left")
	for i: int in healths.size():
		e.battle.monsters[i].health = healths[i]  # the fight goes on as it was

	assert_true(_step_until(_in_state(Expedition.State.CLIMBING)), "the party climbs")
	assert_eq(
		_hud.words.status_text(), "Going on to stage 2", "crossing to the next stage (spec 054)"
	)
	assert_true(_step_until(_at_depth(2)), "and arrives")
	_walk_away()
	_sim.set_target_depth(1)
	assert_true(_step_until(_at_depth(2)), "on its way up, out of any fight")
	assert_eq(_hud.words.status_text(), "Heading back to stage 1", "toward an earlier target")
	assert_true(_step_until(_in_state(Expedition.State.CLIMBING)), "the party climbs back")
	assert_eq(_hud.words.status_text(), "Going back to stage 1", "crossing back (spec 054)")
	assert_true(_step_until(_at_depth(1)), "and arrives")

	# Resting: a won fight leaves the party hurt.
	_sim.set_target_depth(2)
	assert_true(_step_until(_in_state(Expedition.State.FIGHTING)), "another fight")
	for fighter: Combatant in e.battle.heroes:
		fighter.health = maxi(fighter.max_health / 4, 1)
	assert_true(_step_until(_in_state(Expedition.State.RESTING)), "the party rests")
	assert_eq(
		_hud.words.status_text(), "Resting, %d%% health" % _party_percent(), "with its health"
	)
	assert_string_contains(_hud.words.status_text(), "Resting")

	# Wiped, once rested and on the move again.
	assert_true(_step_until(_in_state(Expedition.State.TRAVELLING)), "the rest ends")
	for hero: Hero in _sim.party.heroes:
		hero.health = 0
	assert_true(_step_until(_in_state(Expedition.State.REVIVING), 5), "the party is wiped")
	assert_eq(_hud.words.status_text(), "Chased home! Regrouping", "wiped, reviving")

	# A guardian, once the party is back on its feet.
	assert_true(_step_until(_in_state(Expedition.State.TRAVELLING)), "the party revives")
	before_guardian(_sim, 5)
	raise_party(_sim, STRONG_LEVEL)
	assert_true(_step_until(_in_state(Expedition.State.FIGHTING)), "the guardian's fight starts")
	assert_eq(_hud.words.status_text(), "Fighting the Slime King", "fighting a guardian")


# --- R2 ------------------------------------------------------------------------


func test_r2_road_to_stable() -> void:
	var e: Expedition = _sim.expedition
	e.stable_seconds = 30.0
	_hud.advance(0.0)
	assert_eq(e.seconds_to_stable(), 0.0, "depth 1 is stable from the start")
	_sim.set_auto_push(false)
	_hud.advance(0.0)
	# Spec 039 R2: at the target with auto-push off, the note says the party stays.
	assert_eq(_hud.words.stable_text(), "Stable, staying on stage 1", "a stable depth reads Stable")
	assert_false(_hud.countdown.bar.visible, "with no bar")

	assert_true(_down_to_two(), "the party reaches depth 2")
	var arrived: int = _sim.tick
	_hud.advance(0.0)
	assert_almost_eq(e.seconds_to_stable(), 30.0, 0.001, "the whole time is still to hold")
	var whole: String = "Stable in " + UiFormat.clock(GamePace.real(30.0))
	assert_eq(_hud.words.stable_text(), whole, "counting from the arrival, in real seconds")
	assert_true(_hud.countdown.bar.visible, "with its bar")
	_step_until(func() -> bool: return _sim.tick >= arrived + 15)
	assert_almost_eq(e.seconds_to_stable(), 28.5, 0.001, "1.5 s later")
	var less: String = "Stable in " + UiFormat.clock(GamePace.real(28.5))
	assert_eq(_hud.words.stable_text(), less, "the text counts down")
	assert_almost_eq(_hud.words.stable_progress(), 1.5 / 30.0, 0.001, "and the bar fills")

	# Reading changes nothing.
	var before: int = _sim.state_hash()
	for i: int in 3:
		e.seconds_to_stable()
		_hud.words.stable_text()
		_hud.words.status_text()
	assert_eq(_sim.state_hash(), before, "reading leaves the state hash unchanged")

	# The simulation's own timing: the depth becomes stable exactly when the count runs out.
	var predicted: int = roundi(e.seconds_to_stable() * Simulation.TICKS_PER_SECOND)
	var started: int = _sim.tick
	var stable_at: int = -1
	for i: int in 600:
		_sim.step()
		for event: SimEvent in _sim.drain_events():
			if event.kind == SimEvent.Kind.STABLE_DEPTH_REACHED and stable_at < 0:
				stable_at = event.tick
		if stable_at >= 0:
			break
	assert_eq(stable_at - started, predicted, "the count ends on the tick the depth turns stable")
	_hud.advance(0.0)
	assert_eq(e.seconds_to_stable(), 0.0, "0 at a stable depth")
	assert_eq(_hud.words.stable_text(), "Stable, staying on stage 2", "Stable (spec 039 R2)")
	assert_false(_hud.countdown.bar.visible, "no bar")

	# Auto-push: what happens next.
	e.last_stable_depth = 1
	e.target_depth = 2
	_sim.set_auto_push(true)
	_hud.advance(0.0)
	assert_string_starts_with(_hud.words.stable_text(), "Stable in ", "not stable again")
	assert_string_ends_with(
		_hud.words.stable_text(), ", then stage 3", "auto-push says what is next"
	)
	_sim.set_auto_push(false)
	_hud.advance(0.0)
	assert_eq(_hud.words.stable_text().find("then"), -1, "not with auto-push off")


# --- R3 ------------------------------------------------------------------------


func test_r3_journal() -> void:
	var journal: Journal = _hud.journal
	assert_not_null(journal, "the HUD has a journal")
	if journal == null:
		return
	for i: int in 125:
		_sim.step()
	_sim.drain_events()
	# The journal's clock: the real time the ticks so far come to.
	var said_at: String = Journal.clock(125)
	var said_before: String = Journal.clock(125 - World.ANIMATE_TICKS - 1)
	_hud.advance(0.0)
	assert_eq(journal.lines().size(), 0, "nothing yet")
	assert_eq(journal.ticker_text(), "", "nothing showing")
	var upgrade: UpgradeDef = Content.upgrade(Content.upgrade_ids()[1])
	var slain: MonsterDef = Content.monster(_sim.expedition.chambers.guardian_of(5))

	_emit(SimEvent.Kind.DEPTH_CHANGED, -1, -1, 2)
	assert_eq(
		journal.lines()[0],
		said_at + "  Reached Mossy Hollow 2, the furthest yet",
		"a new deepest depth"
	)
	_emit(SimEvent.Kind.DEPTH_CHANGED, -1, -1, 1)
	_emit(SimEvent.Kind.DEPTH_CHANGED, -1, -1, 2)
	assert_eq(journal.lines().size(), 1, "only a new deepest depth is written")
	_emit(SimEvent.Kind.STABLE_DEPTH_REACHED, -1, -1, 2)
	assert_eq(
		journal.lines()[0], said_at + "  Mossy Hollow 2 is now stable", "a depth becoming stable"
	)
	_emit(SimEvent.Kind.LEVEL_UP, -1, BARD, 4)
	assert_eq(journal.lines()[0], said_at + "  Bard reached level 4", "a level up")
	_sim.expedition.depth = 7
	_sim.expedition.last_stable_depth = 3
	_hud.advance(0.0)
	_emit(SimEvent.Kind.PARTY_WIPED, -1, -1, 0)
	# Spec 041 R6, spec 046 R6: the defeat note's first line (with no fight lost, only where),
	# then where the party falls back to.
	assert_eq(
		journal.lines()[0],
		said_at + "  Beaten on Mossy Hollow 7; falling back to Mossy Hollow 3",
		"a wipe"
	)
	_sim.expedition.last_stable_depth = 7
	_hud.advance(0.0)
	_emit(SimEvent.Kind.PARTY_WIPED, -1, -1, 0)
	assert_eq(
		journal.lines()[0],
		said_at + "  Beaten on Mossy Hollow 7; falling back to Mossy Hollow 6",
		"on a safe stage: the one before it (spec 384)"
	)
	_emit(SimEvent.Kind.GUARDIAN_SLAIN, 777, -1, 5)
	var guardian_line: String = said_at + "  Slew the %s on Mossy Hollow 5" % slain.display_name
	assert_eq(journal.lines()[0], guardian_line, "a guardian slain")
	_emit(SimEvent.Kind.UPGRADE_BOUGHT, 1, -1, 2)
	var bought: String = said_at + "  Bought %s, rank 2" % upgrade.display_name
	assert_eq(journal.lines()[0], bought, "an upgrade bought")
	_emit(SimEvent.Kind.HIT, 1, 100, 5)
	_emit(SimEvent.Kind.GOLD_GAINED, 100, -1, 5)
	assert_eq(journal.lines().size(), 7, "nothing else is written")

	# The ticker shows the newest for 4 seconds, then fades.
	assert_eq(journal.ticker_text(), "Bought %s, rank 2" % upgrade.display_name, "the newest")
	assert_true(_hud.ticker.visible, "on screen")
	journal.advance(3.9)
	assert_ne(journal.ticker_text(), "", "still showing at 3.9 s")
	journal.advance(1.0)
	assert_eq(journal.ticker_text(), "", "gone after 4 s and its fade")
	assert_false(_hud.ticker.visible, "off screen")

	# Old events go in the journal, not the ticker.
	_emit(SimEvent.Kind.LEVEL_UP, -1, KNIGHT, 9, World.ANIMATE_TICKS + 1)
	assert_eq(
		journal.lines()[0], said_before + "  Knight reached level 9", "an old event is written"
	)
	assert_eq(journal.ticker_text(), "", "but not shown")

	# The journal keeps the last 50, newest at the top. (Spec 058 moved its panel to a window on
	# the UI layer, which shows them all; J opening and closing it is tested there, in R8.)
	for level: int in range(10, 70):
		_emit(SimEvent.Kind.LEVEL_UP, -1, KNIGHT, level)
	assert_eq(journal.lines().size(), 50, "at most 50 lines are kept")
	assert_eq(journal.lines()[0], said_at + "  Knight reached level 69", "newest first")
	assert_eq(journal.lines()[49], said_at + "  Knight reached level 20", "the oldest kept")
	var view := JournalView.new()
	add_child_autofree(view)
	view.setup(journal)
	assert_eq(
		view.shown_lines(), journal.lines(), "the journal window shows them, newest at the top"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_frames_show_who_is_down() -> void:
	var frames: Array[HeroFrameView] = _hud.frames
	assert_eq(frames.size(), 4)
	raise_party(_sim, 5)
	_hud.advance(0.0)
	var knight: Hero = _sim.party.hero(KNIGHT)
	knight.health = 0
	_hud.advance(0.016)
	assert_true(frames[0].shown.is_dimmed(), "a dead hero's frame is dimmed")
	assert_eq(frames[0].health_text(), "Down", "and reads Down where the number was")
	for i: int in range(1, 4):
		assert_eq(frames[i].level_label.text, "Lv 5", "the living show their level")
		assert_false(frames[i].shown.is_dimmed())

	for hero: Hero in _sim.party.heroes:
		hero.health = 0
	assert_true(_step_until(_in_state(Expedition.State.REVIVING), 5), "a wipe")
	for frame: HeroFrameView in frames:
		assert_eq(frame.health_text(), "Recovering", "all four recover")
		assert_true(frame.shown.is_dimmed())
	assert_true(_step_until(_in_state(Expedition.State.TRAVELLING), 100), "the revival")
	for frame: HeroFrameView in frames:
		assert_eq(frame.level_label.text, "Lv 5", "back to the level afterwards")
		assert_false(frame.shown.is_dimmed())


# --- R5 ------------------------------------------------------------------------


func test_r5_marker() -> void:
	var marker: TargetMarker = _world.target_marker
	assert_not_null(marker, "the world has a marker")
	if marker == null:
		return
	_world.sync(0.0)
	assert_false(marker.visible, "hidden at the target depth")

	raise_party(_sim, STRONG_LEVEL)
	_sim.set_auto_push(false)
	_sim.set_target_depth(2)
	_sim.step()
	_world.sync(0.1)
	assert_true(marker.visible, "shown for a deeper target")
	assert_eq(marker.pointing(), 1, "showing the way on (spec 054: sideways, not down)")
	var leader: Vector2 = _world.feet_position(KNIGHT)
	assert_lt(marker.position.y, leader.y - 24.0, "above the party's heads")
	var low: float = INF
	var high: float = -INF
	for hero: Hero in _sim.party.heroes:
		low = minf(low, _world.feet_position(hero.id).x)
		high = maxf(high, _world.feet_position(hero.id).x)
	assert_between(marker.position.x, low - 1.0, high + 1.0, "over the party")
	var heights: Dictionary[float, bool] = {}
	for i: int in 60:
		_world.sync(STEP)
		heights[marker.position.y - _world.feet_position(KNIGHT).y] = true
	assert_gt(heights.size(), 1, "it bobs")

	assert_true(_step_until(_in_state(Expedition.State.FIGHTING)), "a fight")
	assert_false(marker.visible, "hidden in a fight")
	assert_true(_step_until(_at_depth(2)), "the party reaches depth 2")
	assert_false(marker.visible, "hidden at the target depth")
	_walk_away()
	_sim.set_target_depth(1)
	assert_true(_step_until(_at_depth(2)), "on its way up, out of any fight")
	assert_true(marker.visible, "shown for a shallower target")
	assert_eq(marker.pointing(), -1, "showing the way back (spec 054: sideways, not up)")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_game_goes_on_with_the_journal_open() -> void:
	var main: Main = _start_main()
	main.ui.windows.open_window(UiRoot.JOURNAL)
	main.driver.advance(0)
	var before: int = main.simulation.tick
	main.driver.advance(2_000_000)
	assert_true(main.ui.windows.is_open(UiRoot.JOURNAL), "the journal is open")
	assert_gt(main.simulation.tick, before, "and the ticks go on")


# --- R7 ------------------------------------------------------------------------


func test_r7_keys() -> void:
	var main: Main = _start_main()
	var sim: Simulation = main.simulation
	var windows: UiWindows = main.ui.windows
	main.hud.advance(0.0)
	press(KEY_J)
	assert_true(windows.is_open(UiRoot.JOURNAL), "J opens the journal")

	var target: int = sim.expedition.target_depth
	press(KEY_EQUAL)
	sim.step()
	assert_eq(sim.expedition.target_depth, target + 1, "= raises the target")
	press(KEY_MINUS)
	sim.step()
	assert_eq(sim.expedition.target_depth, target, "- lowers it")
	var auto: bool = sim.expedition.auto_push
	press(KEY_A)
	assert_ne(sim.expedition.auto_push, auto, "A switches auto-push")
	var zoom: int = main.world.camera.zoom_level()
	press(KEY_Z)
	assert_ne(main.world.camera.zoom_level(), zoom, "Z zooms")
	var muted: bool = main.sound.is_muted()
	press(KEY_M)
	assert_ne(main.sound.is_muted(), muted, "M mutes")
	assert_true(windows.is_open(UiRoot.JOURNAL), "the journal stays open through them all")
	press(KEY_ESCAPE)
	assert_false(windows.is_open(UiRoot.JOURNAL), "Esc closes it")
	main.hud.hero_windows.open(KNIGHT)  # spec 060: a hero's sheet is its window
	press(KEY_ESCAPE)
	assert_false(main.hud.hero_windows.is_open(KNIGHT), "Esc closes a hero window too")
	press(KEY_J)
	assert_true(windows.is_open(UiRoot.JOURNAL))
	press(KEY_U)
	main.hud.advance(0.0)
	assert_true(main.hud.shop.is_open(), "U opens the shop")
