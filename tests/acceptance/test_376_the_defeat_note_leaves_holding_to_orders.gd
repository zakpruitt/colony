extends HudFixture
## Acceptance tests for specs/376-the-defeat-note-leaves-holding-to-orders/spec.md, R1 to R3. R4 is
## shown by the tests of specs 206, 342, 365 and 373; R5 and R6 are read, not run.

const SEED: int = 376
const KING_STAGE: int = 5
const RICH: int = 1_000_000
## A level with talent points to spend, and one well past the last, which has paragon points.
const TALENT_LEVEL: int = 8
const PARAGON_LEVEL: int = 31
const ALL_THREE: Array[String] = ["Spend talent points", "Train Rogue", "Buy an upgrade"]


func before_each() -> void:
	_step_limit = LIMIT_TICKS_5_MIN
	_make_hud(Simulation.new(SEED))


# --- Helpers -------------------------------------------------------------------


## Gives the party a hero with talent points, another with paragon points alone, and gold.
func _give_all_three() -> void:
	raise(_sim.party.heroes[0], TALENT_LEVEL)
	var rogue: Hero = _sim.party.heroes[1]
	raise(rogue, PARAGON_LEVEL)
	_spend_talents(rogue)
	_sim.party.gold = RICH


## The words on the buttons that show, left to right.
func _on_buttons() -> Array[String]:
	var texts: Array[String] = []
	for button: UiButton in _hud.defeat_note.buttons:
		if button.is_visible_in_tree():
			texts.append(button.text)
	return texts


func _order() -> Expedition.GuardianOrder:
	return _sim.expedition.guardian_order


# --- R1 ------------------------------------------------------------------------


func test_r1_three_things_and_no_hold() -> void:
	_give_all_three()
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the guardian")
	assert_eq(_order(), Expedition.GuardianOrder.CHALLENGE, "setup: challenging")
	assert_eq(_hud.defeat_note.suggestions(), ALL_THREE, "all that apply, in order")
	assert_eq(_on_buttons(), ALL_THREE, "as painted")
	assert_true(_until_standing(), "the heroes stand")

	# Gold alone.
	for hero: Hero in _sim.party.heroes:
		_spend_talents(hero)
		hero.paragon.set_rank(TrainingDef.Stat.POWER, hero.paragon.points())
	_sim.party.gold = RICH
	assert_true(_guardian_wipe(KING_STAGE), "beaten again")
	assert_eq(_hud.defeat_note.suggestions(), ["Buy an upgrade"] as Array[String], "gold alone")
	assert_eq(_on_buttons(), ["Buy an upgrade"] as Array[String], "as painted")


# --- R2 ------------------------------------------------------------------------


func test_r2_nothing_to_offer_shows_the_lines() -> void:
	_sim.party.gold = 0
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the guardian")
	assert_eq(_order(), Expedition.GuardianOrder.CHALLENGE, "setup: challenging")
	var note: DefeatNote = _hud.defeat_note
	assert_true(note.panel.is_visible_in_tree(), "the note shows")
	assert_eq(note.lines().size(), 2, "what beat the party, and why")
	for i: int in note.lines().size():
		assert_true(note.panel.labels[i].is_visible_in_tree(), "line %d shows" % i)
		assert_eq(note.panel.labels[i].text, note.lines()[i], "as painted")
	assert_eq(note.suggestions(), [] as Array[String], "nothing to offer")
	assert_eq(_on_buttons(), [] as Array[String], "no button")


# --- R3 ------------------------------------------------------------------------


func test_r3_an_order_is_nothing_to_the_note() -> void:
	_give_all_three()
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the guardian")
	var note: DefeatNote = _hud.defeat_note
	_frame()
	var before: Array[int] = [note.suggested, note.panel.laid_out]
	_frame()
	assert_eq([note.suggested, note.panel.laid_out], before, "setup: the note is at rest")
	for order: Expedition.GuardianOrder in [
		Expedition.GuardianOrder.HOLD, Expedition.GuardianOrder.CHALLENGE
	]:
		_sim.set_guardian_order(order)
		_frame()
		_frame()
		assert_eq(_order(), order, "setup: the order is given")
		assert_true(note.is_shown(), "setup: the note still shows")
		assert_eq([note.suggested, note.panel.laid_out], before, "order %d: no work" % order)

	assert_eq(_on_buttons().size(), DefeatNote.MOST, "setup: every button shows")
	for button: UiButton in note.buttons:
		button.pressed.emit()
		_frame()
		assert_eq(_order(), Expedition.GuardianOrder.CHALLENGE, "after %s" % button.text)
