extends ColonyTest
## GamePace: the one number that turns real time into game time, and its sums.

const TPS: int = Simulation.TICKS_PER_SECOND


func test_the_pace_is_one_and_a_half() -> void:
	assert_eq(GamePace.RATE, 1.5, "a second and a half of game time in a real second")
	assert_eq(GamePace.TICKS_A_SECOND, 15.0, "fifteen ticks in a real second")


func test_game_time_to_real_time_and_back() -> void:
	var rate: float = GamePace.RATE
	assert_almost_eq(GamePace.real(3.0 * rate), 3.0, 0.000001, "game seconds to real ones")
	assert_almost_eq(GamePace.real_of_ticks(roundi(4.0 * rate * TPS)), 4.0, 0.000001, "ticks too")
	assert_almost_eq(GamePace.a_second(2.0), 2.0 * rate, 0.000001, "a rate a real second")
	assert_eq(GamePace.ticks_in(60.0), roundi(60.0 * rate * TPS), "real seconds to ticks")
	assert_eq(GamePace.ticks_in(0.0), 0)
	for ticks: int in [0, 1, 7, 15, 54_000, 432_000]:
		var back: int = GamePace.ticks_in(GamePace.real_of_ticks(ticks))
		assert_eq(back, ticks, "%d ticks there and back" % ticks)


func test_the_stall_window_widens_with_the_pace_rounded_up() -> void:
	var half_a_game_second: int = TPS / 2
	assert_eq(World.STALL_TICKS, ceili(half_a_game_second * GamePace.RATE), "five ticks, widened")
	assert_eq(World.ANIMATE_TICKS, World.STALL_TICKS, "and what is recent")
