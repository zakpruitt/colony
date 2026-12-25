extends MainFixture
## Acceptance tests for specs/294-asleep-with-the-game-open/spec.md. A sleep is given to the driver
## as the time between two frames: no test can put the machine to sleep.

const SECOND: int = 1_000_000
const HOUR: float = 3600.0
const CLAYPITS: StringName = &"claypits"

## The tick the last replay ended on.
var _ended_at: int = -1


func after_each() -> void:
	_forget_files()
	super()


func after_all() -> void:
	_forget_files()
	super()


func _forget_files() -> void:
	for path: String in [_settings_path, _save_path, _save_path + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## [param main]'s next frame comes [param seconds] after its last.
func _sleep(main: Main, seconds: float) -> void:
	main.driver.advance(roundi(seconds * SECOND))
	await get_tree().process_frame


## Waits for the hours to be played, then stops the driver, so the ticks can be counted.
func _awake(main: Main) -> void:
	var ended: Array[int] = []
	main.caught_up.connect(
		func(_report: AwayReport) -> void: ended.append(main.simulation.tick), CONNECT_ONE_SHOT
	)
	await wait_until(func() -> bool: return not main.is_catching_up(), 60.0, "the hours end")
	main.driver.set_process(false)
	main.hud_layer.layer = 129
	main.ui.layer = 130
	_ended_at = ended[0] if ended.size() == 1 else -1


func test_r1_a_long_sleep_is_played() -> void:
	var main: Main = _main()
	var before: int = main.simulation.tick
	await _sleep(main, HOUR)
	assert_true(main.is_catching_up(), "the hour is being played")
	assert_not_null(main.catch_up_bar, "behind the bar")
	assert_null(main.world, "with no world to show it")
	await _awake(main)
	assert_eq(_ended_at, before + GamePace.ticks_in(HOUR), "every tick of it")
	assert_null(main.catch_up_bar, "the bar goes")
	assert_almost_eq(main.away_report.seconds, HOUR, 0.001, "the report tells of the hour")
	assert_true(main.away_window.is_open(), "and opens")

	var long: Main = _main()
	await _sleep(long, 48 * HOUR)
	assert_eq(long.replay.total_ticks, GamePace.ticks_in(8 * HOUR), "at most what is kept")


func test_r1_the_clock_of_the_driver_tells_of_the_sleep() -> void:
	var main: Main = _main()
	main.driver._last_clock_usec -= roundi(HOUR * SECOND)
	main.driver._process(0.0)
	main.driver.advance(SECOND)  # time dropped again before the frame ends
	await get_tree().process_frame
	assert_true(main.is_catching_up(), "the hour is being played")
	assert_almost_eq(main.replay.report.seconds, HOUR, 5.0, "all of it, once")
	await _awake(main)
	assert_true(main.away_window.is_open(), "the report opens")
	assert_null(main.catch_up_bar, "over the game, the bar gone")
	assert_eq(main.ui.frame.find_children("CatchUpBar", "", true, false).size(), 0)


func test_r1_as_quick_in_the_background() -> void:
	assert_eq(Main.slice_usec(0), Main.SLICE_USEC, "no limit")
	assert_eq(Main.slice_usec(144), Main.SLICE_USEC, "a fast screen")
	var background: int = Main.slice_usec(SimDriver.BACKGROUND_MAX_FPS)
	assert_eq(background, Main.SLICE_USEC * 6, "a sixth of the frames, each six times the work")
	assert_lt(background, 1_000_000 / SimDriver.BACKGROUND_MAX_FPS, "within its frame")


func test_r2_the_same_game_goes_on() -> void:
	var main: Main = _main(ROOM_SMALL, SoundSettings.new(_settings_path))
	main.ui.windows.open_window(UiRoot.JOURNAL)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[CLAYPITS] = true
	raise_party(sim, 60)
	var fighting: Callable = func() -> bool:
		return sim.expedition.state == Expedition.State.FIGHTING
	assert_true(step_until(sim, fighting, 20000), "setup: a fight")
	sim.set_destination(CLAYPITS, 0)
	assert_eq(sim.expedition.travel.pending_area, CLAYPITS, "setup: a journey waits for its end")
	var world: World = main.world
	var held: Array[int] = [main.get_child_count(), main.world_viewport.get_child_count()]
	held.append(main.hud_layer.get_child_count())
	var hash_before: int = sim.state_hash()
	main.driver.advance(roundi(HOUR * SECOND))
	assert_eq(sim.state_hash(), hash_before, "nothing is stepped before the bar shows")
	await get_tree().process_frame
	assert_same(main.replay.simulation, sim, "the game that was open is the one played")
	assert_false(is_instance_valid(world), "its old picture is gone")
	await _awake(main)
	assert_eq(sim.expedition.area, CLAYPITS, "the journey asked for was made")
	assert_same(main.simulation, sim)
	assert_same(main.world.simulation, sim, "and shown")
	assert_same(main.driver.simulation, sim, "and driven")
	var now: Array[int] = [main.get_child_count(), main.world_viewport.get_child_count()]
	now.append(main.hud_layer.get_child_count())
	assert_eq(now, held, "one of each part, none left behind")
	assert_true(main.ui.windows.window(UiRoot.JOURNAL).is_open(), "the journal is open again")
	assert_eq(main.ui.windows.front(), main.away_window, "under the report")
	var tick: int = sim.tick
	main.driver.advance(SECOND)
	assert_eq(sim.tick, tick + GamePace.ticks_in(1.0), "and it goes on at its pace")


func test_r3_a_short_stall_is_as_before() -> void:
	var main: Main = _main()
	var world: World = main.world
	var before: int = main.simulation.tick
	await _sleep(main, 50.0)
	assert_false(main.is_catching_up(), "no bar")
	while main.driver.advance(0) > 0:
		pass
	assert_eq(main.simulation.tick, before + GamePace.ticks_in(50.0), "all of it stepped in play")
	assert_same(main.world, world, "in the same world")
	assert_null(main.away_window, "and no report")


func test_r4_quitting_part_way_loses_nothing() -> void:
	var main: Main = _main_of(Simulation.new(Main.SIMULATION_SEED))
	await _sleep(main, HOUR)
	assert_true(main.is_catching_up())
	main.save_now()  # as closing the window does
	var saved: Dictionary = SaveStore.new(_save_path).read_accepted(Main._is_good_save)
	var owed: float = Main.time_away(saved, Time.get_unix_time_from_system(), 8 * HOUR)
	assert_almost_eq(owed, HOUR, 10.0, "the save still owes the hour")


func test_r5_the_report_waits_to_be_closed() -> void:
	var main: Main = _main()
	await _sleep(main, 120.0)
	await _awake(main)
	mouse_move(Vector2(1, 1))
	main.away_window.advance(HOUR)
	assert_true(main.away_window.is_open(), "still there an hour later, the mouse off it")
	await _frames()
	_click_on(main, main.away_window.close_button_bottom)
	assert_false(main.away_window.is_open(), "its button closes it")


func test_r6_an_unread_report_is_added_to() -> void:
	var main: Main = _main()
	await _sleep(main, 600.0)
	await _awake(main)
	var first: AwayReport = main.away_report
	var kills: int = first.kills
	var gold: int = first.gold_gained
	assert_gt(kills, 0, "setup: something was slain")
	await _sleep(main, 900.0)
	assert_lt(main.replay.fraction(), 0.3, "the bar starts low again")
	await _awake(main)
	assert_almost_eq(main.away_report.seconds, 1500.0, 0.001, "both times away")
	assert_gt(main.away_report.kills, kills, "and all that was slain")
	assert_gt(main.away_report.gold_gained, gold)
	main.away_window.close()
	await _sleep(main, 300.0)
	await _awake(main)
	assert_almost_eq(main.away_report.seconds, 300.0, 0.001, "once read, only what is new")
