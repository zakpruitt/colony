extends ColonyTest
## Acceptance tests for specs/381-a-letter-measured-once/spec.md: what is worked out once comes to
## what working it out each time came to.

const TEXTS: Array[String] = ["", "Reach Mossy Hollow 12", "+1,204 (35%)", 'WAVE "Tidy" - it\'s']
## Controls given a tip and freed, one after another.
const BRIEF: int = 1000

# --- R1 ------------------------------------------------------------------------


func test_r1_a_letter_is_as_wide_as_it_is_drawn() -> void:
	for bold: bool in [false, true]:
		var font: FontFile = UiText.font(bold)
		for code: int in range("!".unicode_at(0), "~".unicode_at(0) + 1):
			var letter: String = char(code)
			var wide: int = UiText.drawn_width(letter, bold) + UiText.SPACING
			if letter.is_valid_int():
				wide = UiText.DIGIT_ADVANCE + int(bold)
			assert_eq(UiText.advance(letter, bold), wide, "%s, bold %s" % [letter, bold])
		assert_eq(UiText.advance(" ", bold), UiText.SPACE_ADVANCE, "a space")
		assert_eq(UiText.advance("\u2603", bold), 0, "one the font has no glyph for")
		for text: String in TEXTS:
			var sum: int = 0
			for letter: String in text:
				sum += UiText.advance(letter, bold)
			assert_eq(UiText.width(text, bold), sum, "'%s' is the sum of its letters" % text)
			var drawn: float = (
				font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE).x
			)
			assert_eq(roundi(drawn), sum, "'%s' as the engine lays it out" % text)


# --- R2 ------------------------------------------------------------------------


func test_r2_controls_that_come_and_go_leave_few_behind() -> void:
	var tip := UiTip.new()
	add_child_autofree(tip)
	var stays := Control.new()
	add_child_autofree(stays)
	tip.attach(stays, "It stays.")
	var most: int = 0
	for i: int in BRIEF:
		var brief := Control.new()
		tip.attach(brief, "It goes.")
		brief.free()
		most = maxi(most, tip._order.size())
	assert_lte(most, UiTip.FIRST_LOOK, "the freed do not pile up")
	assert_eq(tip.attached_count(), 1, "one is left")
	assert_eq(tip.text_for(stays), "It stays.", "with its tip")


# --- R3 ------------------------------------------------------------------------


func test_r3_one_who_comes_as_an_event_is_told_hears_the_next() -> void:
	var listeners := WorldListeners.new()
	var heard: Array[String] = []
	var late: Callable = func(event: SimEvent) -> void: heard.append("late %d" % event.tick)
	var hits: Callable = func(event: SimEvent) -> void:
		heard.append("hits %d" % event.tick)
		if event.tick == 1:
			listeners.hear(late)
	var all: Callable = func(event: SimEvent) -> void: heard.append("all %d" % event.tick)
	listeners.hear(hits, [SimEvent.Kind.HIT])
	listeners.hear(all)
	listeners.tell(SimEvent.new(SimEvent.Kind.HIT, 1))
	assert_eq(heard, ["hits 1", "all 1"] as Array[String], "in the order they came")
	heard.clear()
	listeners.tell(SimEvent.new(SimEvent.Kind.HIT, 2))
	assert_eq(heard, ["hits 2", "all 2", "late 2"] as Array[String], "and the late one after")
	heard.clear()
	listeners.stop(all)
	listeners.tell(SimEvent.new(SimEvent.Kind.HIT, 3))
	listeners.tell(SimEvent.new(SimEvent.Kind.DIED, 4))
	assert_eq(heard, ["hits 3", "late 3", "late 4"] as Array[String], "each its kinds")
