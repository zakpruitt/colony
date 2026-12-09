extends ColonyTest
## Acceptance tests for specs/001-sim-clock/spec.md, one per requirement. The driver steps at the
## game's pace: a length of real time is written here as the game time it comes to
## ([method _real]).

const SEED: int = 1234
const MS: int = 1_000
const SECOND: int = 1_000_000

var _saved_max_fps: int


func before_each() -> void:
	_saved_max_fps = Engine.max_fps


func after_each() -> void:
	super()
	Engine.max_fps = _saved_max_fps


func _driver_for(sim: Simulation) -> SimDriver:
	var driver := SimDriver.new()
	driver.simulation = sim
	autofree(driver)
	return driver


## The real microseconds in which [param game_usec] of game time pass.
static func _real(game_usec: int) -> int:
	return roundi(game_usec / GamePace.RATE)


## Calls advance with zero elapsed time until the backlog is worked off.
## Returns how many such frames it took.
func _drain(driver: SimDriver) -> int:
	var frames: int = 0
	while driver.advance(0) > 0:
		frames += 1
		assert_lt(frames, 10_000, "backlog never drained")
		if frames >= 10_000:
			break
	return frames


func test_r1_step_advances_one_tick() -> void:
	var sim := Simulation.new(SEED)
	assert_eq(sim.tick, 0, "a new simulation starts at tick 0")
	sim.step()
	assert_eq(sim.tick, 1, "one step is one tick")
	sim.step()
	sim.step()
	assert_eq(sim.tick, 3)
	assert_almost_eq(sim.seconds(), 0.3, 0.000001)


func test_r2_elapsed_time_becomes_ticks_with_remainder() -> void:
	var sim := Simulation.new(SEED)
	var driver := _driver_for(sim)
	assert_eq(driver.advance(_real(250 * MS)), 2, "250 ms of game time is two ticks")
	assert_eq(sim.tick, 2)
	assert_almost_eq(driver.backlog_usec(), _real(50 * MS), 1, "50 ms of it is kept")
	assert_eq(driver.advance(_real(50 * MS)), 1, "the kept 50 ms plus 50 ms more is one tick")
	assert_eq(sim.tick, 3)
	assert_almost_eq(driver.backlog_usec(), 0, 1)


func test_r3_tick_count_ignores_frame_split() -> void:
	var total: int = 10 * SECOND
	var frames: int = 600

	var one_frame := Simulation.new(SEED)
	var one_driver := _driver_for(one_frame)
	one_driver.advance(total)
	_drain(one_driver)

	var even := Simulation.new(SEED)
	var even_driver := _driver_for(even)
	var even_sent: int = 0
	for i: int in frames:
		# 10 s / 600 is not a whole number of microseconds; cut at exact
		# boundaries so the parts still add up to exactly 10 s.
		var cut: int = total * (i + 1) / frames
		even_driver.advance(cut - even_sent)
		even_sent = cut
	_drain(even_driver)

	var uneven := Simulation.new(SEED)
	var uneven_driver := _driver_for(uneven)
	var rng := SimRng.new(SEED)
	var weights: Array[int] = []
	var weight_sum: int = 0
	for i: int in frames:
		var weight: int = rng.next_int(1, 1000)
		weights.append(weight)
		weight_sum += weight
	var cumulative: int = 0
	var uneven_sent: int = 0
	for weight: int in weights:
		cumulative += weight
		var cut: int = total * cumulative / weight_sum
		uneven_driver.advance(cut - uneven_sent)
		uneven_sent = cut
	_drain(uneven_driver)

	assert_eq(even_sent, total)
	assert_eq(uneven_sent, total)
	var ticks: int = GamePace.ticks_in(10.0)
	assert_eq(one_frame.tick, ticks, "one 10 s frame")
	assert_eq(even.tick, ticks, "600 even frames")
	assert_eq(uneven.tick, ticks, "600 uneven frames (seed %d)" % SEED)
	for driver: SimDriver in [one_driver, even_driver, uneven_driver]:
		assert_eq(driver.backlog_usec(), 0, "no drift left over")
	assert_eq(even.state_hash(), one_frame.state_hash())
	assert_eq(uneven.state_hash(), one_frame.state_hash())


func test_r4_stall_is_capped_per_frame_and_caught_up() -> void:
	var sim := Simulation.new(SEED)
	var driver := _driver_for(sim)
	var most: int = SimDriver.MAX_TICKS_PER_FRAME
	var stall: int = GamePace.ticks_in(20.0)
	assert_eq(driver.advance(20 * SECOND), most, "50 ticks at once")
	assert_eq(sim.tick, most)
	var kept: int = 20 * SECOND - _real(most * Simulation.TICK_USEC)
	assert_almost_eq(driver.backlog_usec(), kept, 1, "the rest is kept as backlog")
	var frames: int = _drain(driver)
	assert_eq(sim.tick, stall, "the whole stall is caught up")
	assert_eq(frames, ceili(float(stall - most) / most), "50 ticks per following frame")
	assert_almost_eq(driver.backlog_usec(), 0, 1)


func test_r5_backlog_over_cap_is_dropped_and_reported() -> void:
	var sim := Simulation.new(SEED)
	var driver := _driver_for(sim)
	watch_signals(driver)
	driver.advance(300 * SECOND)
	assert_lte(driver.backlog_usec(), SimDriver.MAX_BACKLOG_USEC, "at most 60 s of backlog")
	assert_signal_emit_count(driver, "time_dropped", 1)
	assert_signal_emitted_with_parameters(driver, "time_dropped", [240 * SECOND])
	_drain(driver)
	assert_eq(sim.tick, GamePace.ticks_in(60.0), "the 60 s that were kept are stepped")


func test_r6_focus_loss_throttles_rendering_only() -> void:
	Engine.max_fps = 144
	var sim := Simulation.new(SEED)
	var driver := _driver_for(sim)

	var focused_ticks: int = driver.advance(SECOND)

	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(Engine.max_fps, SimDriver.BACKGROUND_MAX_FPS, "background rendering is throttled")
	var background_ticks: int = driver.advance(SECOND)

	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_eq(Engine.max_fps, 144, "the earlier limit is restored")

	assert_eq(focused_ticks, GamePace.ticks_in(1.0))
	assert_eq(background_ticks, focused_ticks, "the tick rate does not change")
