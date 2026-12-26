extends MainFixture
## Acceptance tests for specs/374-the-map-and-orders-say-what-happens/spec.md, one per
## requirement: the lines of the Map and of Orders, read from the windows as the player opens them.

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const CRYPT: StringName = &"old_crypt"
const GUARDIANS: int = PartyOrders.GUARDIANS
const CHALLENGE: int = Expedition.GuardianOrder.CHALLENGE
const HOLD: int = Expedition.GuardianOrder.HOLD
const KING_STAGE: int = 5
const FIGHTS: String = "Fights them"
const FIGHTS_TIP: String = "The party fights each guardian that blocks its way on."
const WAITING: String = "Waiting after a loss: click to go now"
const WAITING_TIP: String = (
	"Beaten, the party keeps away for now. " + "It goes back by itself, or at once on a click."
)  # --- Helpers -------------------------------------------------------------------


## The game with the Map open over a party of level 1, the Claypits open to it.
func _with_the_map() -> Main:
	var main: Main = _main()
	main.simulation.expedition.travel.open[CLAYPITS] = true
	main.hud.area_map.open()
	_frame(main, 0)
	await _frames()
	return main


## The words beside [param stage] of [param area], chosen on [param map].
func _word_for(map: AreaMapWindow, area: StringName, stage: int) -> String:
	map.choose(area)
	map.step_stage(stage - map.stage_shown())
	map.advance(0.0)
	assert_eq(map.stage_shown(), stage, "setup: stage %d of %s" % [stage, area])
	return map.risk_label.text


## Orders open in [param main].
func _open_orders(main: Main) -> OrdersPanel:
	main.ui.windows.open_window(UiRoot.ORDERS)
	_frame(main, 0)
	await _frames()
	return main.ui.windows.window(UiRoot.ORDERS).content as OrdersPanel


func _choice_card(orders: OrdersPanel, order: int, value: int) -> OrdersPanel.OrderCard:
	return orders.choice_buttons[order][value] as OrdersPanel.OrderCard


func _check_challenge(main: Main, orders: OrdersPanel, does: String, tip: String) -> void:
	orders.advance(0.0)
	var card: OrdersPanel.OrderCard = _choice_card(orders, GUARDIANS, CHALLENGE)
	assert_eq(card.does, does, "the card's line")
	assert_eq(main.ui.tip.text_for(card), tip, "its tooltip")
	var room := Rect2(Vector2.ZERO, card.size)
	assert_true(room.encloses(card.does_rect()), "%s stands in the card" % does)


# --- R1 and R2 -----------------------------------------------------------------


func test_r1_r2_a_row_says_what_a_click_does_and_whose_level_it_is() -> void:
	var main: Main = await _with_the_map()
	var map: AreaMapWindow = main.hud.area_map
	var clicks: String = "Click to choose %s: the button below sends the party."
	assert_eq(map.tip.text_for(map.row(MOSSY)), clicks % "Mossy Hollow", "where the party is")
	assert_eq(map.tip.text_for(map.row(CLAYPITS)), clicks % "The Claypits", "another open area")
	assert_eq(map.row(CLAYPITS).level_label.text, "Monsters from level 6", "an open row")
	assert_eq(map.row(CRYPT).stages_label.text, "Monsters from level 11", "a shut one")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_stage_that_looks_easy_is_easy() -> void:
	var main: Main = await _with_the_map()
	var map: AreaMapWindow = main.hud.area_map
	main.simulation.expedition.travel.stages[CLAYPITS] = Vector2i(3, 12)
	set_party_level(main.simulation, 10)
	assert_eq(_word_for(map, CLAYPITS, 3), "Easy", "level 8, under the heroes'")
	assert_eq(_word_for(map, CLAYPITS, 6), "Within reach", "level 11, a little over it")
	assert_eq(_word_for(map, CLAYPITS, 12), "Dangerous", "level 17, far over it")
	assert_eq(map.row(CLAYPITS).stages_label.text, "Safe 3, furthest 12", "where a wipe goes")


# --- R4 ------------------------------------------------------------------------


func test_r4_mastery_says_all_it_gives() -> void:
	var main: Main = await _with_the_map()
	var mastery: AreaMastery = main.simulation.expedition.mastery
	var row: AreaMapRow = main.hud.area_map.row(MOSSY)
	var says: Dictionary[int, String] = {
		0: "Mastery 0: next +4% found",
		1: "Mastery 1: +4% found here",
		10: "Mastery 10: +40% found here",
		20: "Mastery 20: +80% found here",
	}
	for rank: int in says:
		mastery.restore(MOSSY, AreaMastery.KILLS * rank * rank)
		_frame(main, 0)
		await _frames()
		assert_eq(row.mastery_label.text, says[rank], "rank %d" % rank)
		var ink: float = WindowText.ink(row.mastery_label)
		assert_lte(ink, float(AreaMapRow.MASTERY_WIDE), "rank %d: as wide as its bar" % rank)


# --- R5 ------------------------------------------------------------------------


func test_r5_challenge_says_when_the_party_waits() -> void:
	var main: Main = _main()
	var orders: OrdersPanel = await _open_orders(main)
	var run: Expedition = main.simulation.expedition
	_check_challenge(main, orders, FIGHTS, FIGHTS_TIP)

	run.wariness.begin(run, KING_STAGE)
	_frame(main, 0)
	_check_challenge(main, orders, WAITING, WAITING_TIP)
	assert_eq(
		_choice_card(orders, GUARDIANS, HOLD).does, "Keeps away", "the other card is as it was"
	)

	_click(main, _choice_card(orders, GUARDIANS, CHALLENGE))
	_frame(main)
	assert_false(run.wariness.is_wary(), "a click sends the party")
	_check_challenge(main, orders, FIGHTS, FIGHTS_TIP)


func test_r5_a_party_told_to_hold_is_not_waiting() -> void:
	var main: Main = _main()
	var orders: OrdersPanel = await _open_orders(main)
	var run: Expedition = main.simulation.expedition
	main.simulation.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_frame(main)
	run.wariness.begin(run, KING_STAGE)
	_frame(main, 0)
	_check_challenge(main, orders, FIGHTS, FIGHTS_TIP)


# --- R6 ------------------------------------------------------------------------


func test_r6_a_side_path_is_promised_only_if_it_opens() -> void:
	var main: Main = _main()
	var orders: OrdersPanel = await _open_orders(main)
	var explore: OrdersPanel.OrderCard = _choice_card(
		orders, PartyOrders.SIDE_PATHS, Expedition.SidePaths.EXPLORE
	)
	assert_eq(explore.does, "Takes those it can open", "the card")
	assert_true(Rect2(Vector2.ZERO, explore.size).encloses(explore.does_rect()), "in its card")
