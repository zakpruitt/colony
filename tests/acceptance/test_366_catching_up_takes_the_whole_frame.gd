extends MainFixture
## Acceptance tests for specs/366-catching-up-takes-the-whole-frame/spec.md. A headless Godot has no
## screen to wait for, so what a slice leaves of a screen's frames is worked out from its size.

const SECOND: int = 1_000_000
const HOUR: float = 3600.0
## What a frame does beside the slice, taken as more than was measured.
const BESIDE_USEC: int = 5_000
const LEAST_SHARE: float = 0.8
const LEAST_MOVES_A_SECOND: float = 8.0

# --- Helpers -------------------------------------------------------------------


## Real time from one move of the bar to the next on a screen of [param hz]: the slice and what
## goes with it, up to the screen's next refresh.
static func _between_moves(hz: int) -> float:
	var refresh: float = float(SECOND) / hz
	return ceilf((Main.slice_usec(0) + BESIDE_USEC) / refresh) * refresh


## The slice under a limit of [param max_fps], as a share of the time that limit gives a frame.
static func _share_of_limit(max_fps: int) -> float:
	return float(Main.slice_usec(max_fps) * max_fps) / SECOND


## All that [param report] holds, by name.
static func _fields_of_report(report: AwayReport) -> Dictionary:
	var told: Dictionary = {}
	for property: Dictionary in report.get_property_list():
		var usage: int = property["usage"]
		var called: StringName = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			told[called] = report.get(called)
	return told


# --- R1 ------------------------------------------------------------------------


func test_r1_the_replay_has_the_frame() -> void:
	for hz: int in [60, 75, 120, 144, 240]:
		var between: float = _between_moves(hz)
		assert_gte(Main.slice_usec(0) / between, LEAST_SHARE, "its share at %d Hz" % hz)
		assert_gte(SECOND / between, LEAST_MOVES_A_SECOND, "the bar's moves at %d Hz" % hz)
	for limit: int in [60, 144]:
		assert_eq(Main.slice_usec(limit), Main.slice_usec(0), "limited to %d, the same" % limit)


func test_r1_a_lower_limit_keeps_its_share() -> void:
	assert_almost_eq(_share_of_limit(30), 0.6, 0.001, "30 frames a second")
	assert_almost_eq(_share_of_limit(SimDriver.BACKGROUND_MAX_FPS), 0.6, 0.001, "in the background")
	for limit: int in 241:
		assert_lte(Main.slice_usec(limit), SECOND / 5, "no longer than a fifth: %d" % limit)


func test_r1_a_frame_of_the_bar_plays_a_slice() -> void:
	var main: Main = _main()
	main.driver.advance(roundi(HOUR * SECOND))
	await get_tree().process_frame
	assert_true(main.is_catching_up(), "setup: the hour is being played")
	var filled: float = main.catch_up_bar.fraction
	var began: int = Time.get_ticks_usec()
	main._catch_up()
	var took: int = Time.get_ticks_usec() - began
	assert_true(main.is_catching_up(), "setup: and not all of it in one slice")
	assert_gte(took, roundi(LEAST_SHARE * SECOND / 12.0), "most of several frames at 60 Hz")
	assert_gt(main.catch_up_bar.fraction, filled, "and the bar moves")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_slice_changes_nothing_played() -> void:
	var hashes: Array[int] = []
	var reports: Array[Dictionary] = []
	for slice: int in [1_000, 10_000, Main.slice_usec(0)]:
		var sim := Simulation.new(366, Main.STAGE_SHAPE)
		raise_party(sim, 40)
		var replay := AwayReplay.new(sim, 0.25 * HOUR)
		while not replay.run(slice):
			pass
		assert_eq(replay.done_ticks, GamePace.ticks_in(0.25 * HOUR), "every tick, once")
		hashes.append(sim.state_hash())
		reports.append(_fields_of_report(replay.report))
		assert_gt(replay.report.kills, 0, "setup: there is something to tell")
	for i: int in [1, 2]:
		assert_eq(hashes[i], hashes[0], "the same state")
		assert_eq(reports[i], reports[0], "the same report")
