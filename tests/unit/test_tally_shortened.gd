extends ColonyTest
## The tally's caption in a narrow row: shortened at a whole part, never mid-word
## (TallyText.shortened).

const FIGHT: String = "2 cave bats, Mossy Hollow 1, 4 s"
const SESSION: String = "12 fights in 4:10"


func _width_of(words: String) -> float:
	return float(UiText.width(words) - UiText.SPACING)


func test_whole_when_it_fits() -> void:
	assert_eq(TallyText.shortened(FIGHT, _width_of(FIGHT)), FIGHT)
	assert_eq(TallyText.shortened(SESSION, _width_of(SESSION)), SESSION)


func test_keeps_as_many_leading_parts_as_fit() -> void:
	assert_eq(TallyText.shortened(FIGHT, _width_of(FIGHT) - 1), "2 cave bats, Mossy Hollow 1")
	assert_eq(TallyText.shortened(FIGHT, _width_of("2 cave bats, Mossy")), "2 cave bats")


func test_a_session_drops_its_time_first() -> void:
	assert_eq(TallyText.shortened(SESSION, _width_of(SESSION) - 1), "12 fights")


func test_cut_with_dots_only_when_the_first_part_is_too_long() -> void:
	var shown: String = TallyText.shortened(FIGHT, _width_of("2 cave b..."))
	assert_eq(shown, TallyText.cut(FIGHT, _width_of("2 cave b...")))
	assert_true(shown.ends_with("..."), shown)
