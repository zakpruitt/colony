extends ColonyTest
## UiFormat.duration away from the edges test_329 tries: a length rounds down, a countdown up.


func test_a_length() -> void:
	assert_eq(UiFormat.duration(4320.0, false), "1 h 12 min", "an hour and twelve minutes")
	assert_eq(UiFormat.duration(28800.0, false), "8 h", "eight hours")
	assert_eq(UiFormat.duration(300.0, false), "5 min", "five minutes")
	assert_eq(UiFormat.duration(359.9, false), "5 min", "just short of six")
	assert_eq(UiFormat.duration(4379.0, false), "1 h 12 min", "1 h 12 min and 59 s")
	assert_eq(UiFormat.duration(-5.0, false), "under a minute", "none")


func test_a_countdown() -> void:
	assert_eq(UiFormat.duration(300.1, true), "6 min", "just over five")
	assert_eq(UiFormat.duration(4379.0, true), "1 h 13 min")
	assert_eq(UiFormat.duration(-5.0, true), "1 min", "past")
	for seconds: float in [0.0, 59.9, 60.0, 60.1, 3599.0, 7200.0]:
		var minutes: int = UiFormat.minutes_up(seconds)
		assert_eq(UiFormat.duration(seconds, true), UiFormat.duration(minutes * 60.0, false))


func test_a_first_word_in_capitals_keeps_them() -> void:
	assert_eq(UiFormat.lower_first("XP +15%"), "XP +15%")
	assert_eq(UiFormat.lower_first("XP"), "XP")
	assert_eq(UiFormat.lower_first("Gold +5%"), "gold +5%")
