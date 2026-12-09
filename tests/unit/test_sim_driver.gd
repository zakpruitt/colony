extends ColonyTest

const SECOND: int = 1_000_000
const HOUR: int = 3600 * SECOND
## The ticks the game's pace makes of an hour: 15 a second.
const TICKS_AN_HOUR: int = 54_000

var _saved_max_fps: int


func before_each() -> void:
	_saved_max_fps = Engine.max_fps


func after_each() -> void:
	super()
	Engine.max_fps = _saved_max_fps


func _new_driver() -> SimDriver:
	var driver := SimDriver.new()
	driver.simulation = Simulation.new(1)
	autofree(driver)
	return driver


## The real microseconds in which [param game_usec] of game time pass.
static func _real(game_usec: int) -> int:
	return roundi(game_usec / GamePace.RATE)


## An hour, to the microsecond, in frames of 16,667 microseconds and then in uneven ones: 54,000
## ticks each time, none lost to rounding.
func test_r2_an_hour_is_fifty_four_thousand_ticks() -> void:
	var even := _new_driver()
	var sent: int = 0
	var stepped: int = 0
	while sent < HOUR:
		var frame: int = mini(16_667, HOUR - sent)
		stepped += even.advance(frame)
		sent += frame
	assert_eq(sent, HOUR, "(an hour of frames)")
	assert_eq(stepped, TICKS_AN_HOUR, "54,000 ticks in an hour of 60 fps frames")
	assert_eq(even.simulation.tick, TICKS_AN_HOUR, "each of them a step")
	assert_eq(even.backlog_usec(), 0, "and nothing left over")

	var uneven := _new_driver()
	var rng := SimRng.new(7)
	sent = 0
	while sent < HOUR:
		# From a third of a millisecond to a stall of a quarter second.
		var frame: int = mini(rng.next_int(333, 250_000), HOUR - sent)
		uneven.advance(frame)
		sent += frame
	assert_eq(uneven.simulation.tick, TICKS_AN_HOUR, "54,000 in uneven frames too")
	assert_eq(uneven.backlog_usec(), 0, "nothing left over")
	assert_eq(uneven.simulation.state_hash(), even.simulation.state_hash(), "the same hour")
	assert_eq(GamePace.ticks_in(3600.0), TICKS_AN_HOUR, "as the pace's home counts it")


func test_ticked_reports_the_count_and_only_when_ticks_ran() -> void:
	var driver := _new_driver()
	watch_signals(driver)
	driver.advance(_real(60_000))
	assert_signal_not_emitted(driver, "ticked", "less than a tick steps nothing")
	driver.advance(_real(290_000))
	assert_signal_emitted_with_parameters(driver, "ticked", [3])


func test_backlog_exactly_at_the_cap_drops_nothing() -> void:
	var driver := _new_driver()
	watch_signals(driver)
	driver.advance(SimDriver.MAX_BACKLOG_USEC)
	assert_signal_not_emitted(driver, "time_dropped")
	driver.advance(SimDriver.MAX_BACKLOG_USEC)
	var stepped: int = _real(SimDriver.MAX_TICKS_PER_FRAME * Simulation.TICK_USEC)
	assert_signal_emitted_with_parameters(
		driver, "time_dropped", [SimDriver.MAX_BACKLOG_USEC - stepped]
	)


func test_negative_elapsed_time_is_ignored() -> void:
	var driver := _new_driver()
	driver.advance(_real(150_000))
	assert_eq(driver.advance(-SECOND), 0)
	assert_almost_eq(driver.backlog_usec(), _real(50_000), 1)


func test_repeated_focus_out_still_restores_the_first_limit() -> void:
	Engine.max_fps = 90
	var driver := _new_driver()
	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_eq(Engine.max_fps, 90)


func test_focus_in_without_focus_out_changes_nothing() -> void:
	Engine.max_fps = 90
	var driver := _new_driver()
	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_eq(Engine.max_fps, 90)


func test_leaving_the_tree_unfocused_restores_the_limit() -> void:
	Engine.max_fps = 90
	var driver := SimDriver.new()
	driver.simulation = Simulation.new(1)
	add_child(driver)
	driver.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	remove_child(driver)
	driver.free()
	assert_eq(Engine.max_fps, 90)
