extends ColonyTest
## UiFormat.hours_minutes: real seconds as "h:mm", minutes rounded down, "under a minute" below
## one (specs/254-gathering-on-screen, R6).


func test_whole_hours_and_minutes() -> void:
	assert_eq(UiFormat.hours_minutes(4320.0), "1:12", "an hour and twelve minutes")
	assert_eq(UiFormat.hours_minutes(7200.0), "2:00", "two hours")
	assert_eq(UiFormat.hours_minutes(28800.0), "8:00", "eight hours")
	assert_eq(UiFormat.hours_minutes(36000.0), "10:00", "ten hours")


func test_minutes_round_down() -> void:
	assert_eq(UiFormat.hours_minutes(300.0), "0:05", "five minutes")
	assert_eq(UiFormat.hours_minutes(359.9), "0:05", "just short of six")
	assert_eq(UiFormat.hours_minutes(60.0), "0:01", "one minute")
	assert_eq(UiFormat.hours_minutes(4379.0), "1:12", "1:12 and 59 s")


func test_under_a_minute() -> void:
	assert_eq(UiFormat.hours_minutes(59.0), "under a minute", "59 s")
	assert_eq(UiFormat.hours_minutes(0.0), "under a minute", "none")
	assert_eq(UiFormat.hours_minutes(-5.0), "under a minute", "past")
