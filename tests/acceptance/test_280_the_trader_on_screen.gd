extends CampFixture
## Acceptance tests for specs/280-the-trader-on-screen/spec.md, one per requirement.

const MINUTE: int = 60 * Simulation.TICKS_PER_SECOND
const OFFERS: Array[StringName] = [
	&"embers_for_tonics", &"gold_for_firebrick", &"caps_for_firebrick"
]


## A game with every area open, both workshops built, the Beacon's footing raised, and the trader
## here for half his stay more, with [constant OFFERS] of which the first can be paid.
func _visited(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.great.restore(CampBeacon.BEACON, 1)
	sim.party.gold = 0
	sim.party.set_resource(&"embers", 1234)
	sim.party.set_resource(&"glowcaps", 20)
	_stay(sim, true, Trader.STAY_MINUTES / 2)
	return main


static func _stay(sim: Simulation, here: bool, minutes: int) -> void:
	var offers: Array[StringName] = OFFERS.duplicate()
	if not here:
		offers = [&"", &"", &""]
	sim.trader.restore(here, minutes * MINUTE, offers, [false, false, false] as Array[bool])


func _on_tab(main: Main) -> TraderTab:
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.REQUESTS)
	for i: int in 3:
		_frame(main, 0, TraderTab.READ_EVERY)
		await _frames()
	return main.hud.shop.trader


func test_r1_the_tab_says_who_and_how_long() -> void:
	var before: Main = _main(ROOM_SMALL)
	before.simulation.works.restore_workshop(&"apothecary", 1, 0, 0, 0)
	var early: TraderTab = await _on_tab(before)
	assert_eq(early.line.text, TraderTab.UNKNOWN)
	assert_true(early.line.is_visible_in_tree())
	assert_false(early.heading.is_visible_in_tree(), "nobody yet")
	before.free()
	var main: Main = _visited()
	var tab: TraderTab = await _on_tab(main)
	assert_eq(tab.time_label.text, "Leaves in 2 h")
	assert_almost_eq(tab.bar.fraction, 0.5, 0.01)
	assert_false(tab.line.is_visible_in_tree())
	assert_eq(tab.cards.size(), 3)
	for card: TradeCard in tab.cards:
		assert_true(card.is_visible_in_tree())
	_stay(main.simulation, false, Trader.AWAY_MINUTES / 4)
	_frame(main, 0, TraderTab.READ_EVERY)
	await _frames()
	assert_eq(tab.time_label.text, "Back in 1 h 30 min")
	assert_almost_eq(tab.bar.fraction, 0.75, 0.01, "three quarters of his way back")
	assert_eq(tab.line.text, TraderTab.GONE)
	assert_false(tab.cards[0].is_visible_in_tree())


func test_r2_a_card_is_a_trade() -> void:
	var main: Main = _visited()
	var tab: TraderTab = await _on_tab(main)
	var able: TradeCard = tab.cards[0]
	assert_eq(able.wants.text, "90 embers")
	assert_eq(able.wants_held.text, "1,234 / 90")
	assert_eq(able.gives.text, "5 tonics")
	assert_string_contains(tab._button_tip(0), "You have 0 tonics.")
	assert_eq(able.button.look(), &"offers")
	var short: TradeCard = tab.cards[2]
	assert_eq(short.wants_held.text, "20 / 120")
	assert_true(short.button.disabled)
	assert_ne(short.button.look(), &"offers")
	for card: TradeCard in tab.cards:
		var icons: Array[Node] = card.find_children("Icon", "TextureRect", true, false)
		assert_eq(icons.size(), 2)
		for icon: TextureRect in icons:
			assert_not_null(icon.texture)
			assert_gte(icon.size.y, 8.0, "an icon to be seen")
	var none: Array[StringName] = [&"", OFFERS[1], OFFERS[2]]
	var trader: Trader = main.simulation.trader
	trader.restore(true, MINUTE, none, [false, false, true] as Array[bool])
	_frame(main, 0, TraderTab.READ_EVERY)
	await _frames()
	assert_true(able.none_label.is_visible_in_tree(), "an empty place says so")
	assert_false(able.button.is_visible_in_tree())
	assert_true(short.done_label.is_visible_in_tree(), "one taken has its tick")
	assert_false(short.button.is_visible_in_tree(), "and no button")


func test_r3_a_click_trades() -> void:
	var main: Main = _visited()
	var tab: TraderTab = await _on_tab(main)
	var bursts: int = tab.moment.bursts_seen()
	_click(main, tab.cards[0].button)
	assert_false(tab.cards[0].done_label.visible, "not on the click")
	_frame(main, 1)
	_frame(main, 0, TraderTab.READ_EVERY)
	assert_eq(main.simulation.works.material(&"tonic"), 5)
	assert_eq(main.simulation.party.resource(&"embers"), 1144)
	assert_true(tab.cards[0].done_label.is_visible_in_tree())
	assert_eq(tab.moment.bursts_seen(), bursts + 1)


func test_r4_he_stands_in_the_camp() -> void:
	var main: Main = _visited()
	var scene: CampScene = await _opened_camp(main)
	var trader: CampTrader = scene.trader
	assert_not_null(trader.figure)
	assert_true(trader.figure.is_visible_in_tree())
	assert_between(
		CampSpots.at(CampTrader.SPOT), CampSpots.at(&"tent_right"), CampSpots.at(&"beacon")
	)
	var stay: UiBar = scene.bars.bars[CampTrader.SPOT]
	assert_true(stay.is_visible_in_tree())
	assert_almost_eq(stay.fraction, 0.5, 0.03)
	assert_eq(_camp_tip(main, trader.box), PackedStringArray(["The trader", "Leaves in 2 h"]))
	trader.picked.emit()
	assert_eq(main.hud.shop.page(), ShopWindow.Page.REQUESTS)
	_stay(main.simulation, false, 1)
	_frame(main, 0)
	assert_null(trader.figure, "gone with him")
	assert_false(stay.visible)
	# He comes while the Camp is open: from the right, on foot, to his spot.
	_stay(main.simulation, false, 1)
	main.simulation.trader.restore(
		false, 1, [&"", &"", &""] as Array[StringName], [false, false, false] as Array[bool]
	)
	_frame(main, 1)
	assert_not_null(trader.figure)
	assert_true(trader.is_walking())
	assert_gt(trader.figure.position.x, scene.place_of(CampTrader.SPOT).x)
	_frame(main, 0, CampTrader.WALK_SECONDS)
	assert_false(trader.is_walking())
	assert_eq(trader.figure.position, scene.place_of(CampTrader.SPOT))


func test_r5_told_outside_the_camp() -> void:
	var main: Main = _visited()
	var sim: Simulation = main.simulation
	_stay(sim, false, 1)
	main.hud.camp_watch.refresh()
	assert_false(main.hud.camp_watch.tile_of(CampReadings.TRADER).visible)
	var badge: int = main.hud.shop.badge()
	sim.trader.restore(
		false, 1, [&"", &"", &""] as Array[StringName], [false, false, false] as Array[bool]
	)
	_frame(main, 1)
	assert_true(main.hud.journal.sentence_of(0).contains(TradeWords.CAME))
	assert_eq(main.hud.shop.trader.waiting(), 1, "a mark until he is seen")
	assert_eq(main.hud.shop.badge(), badge + 1)
	main.hud.camp_watch.refresh()
	assert_true(main.hud.camp_watch.tile_of(CampReadings.TRADER).is_visible_in_tree())
	var tab: TraderTab = await _on_tab(main)
	assert_eq(tab.waiting(), 0, "seen")
	var done := SimEvent.new(
		SimEvent.Kind.TRADE_DONE, 0, 0, Content.trade_ids().find(&"embers_for_tonics"), 5
	)
	assert_eq(TradeWords.line(done), "Traded 90 embers for 5 tonics.")
	var away: Main = _visited()
	var said: PackedStringArray = []
	for row: AwayStory.Row in _away_rows(away.simulation, 60.0):
		if row.tone == UiColours.GOLD:
			said.append(row.text())
	assert_has(said, TradeWords.IS_HERE)


func test_r6_still_and_in_room() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _visited(room)
		var tab: TraderTab = await _on_tab(main)
		var seen: Rect2 = main.hud.shop.requests_scroll.get_global_rect()
		assert_false(main.hud.shop.requests_scroll.get_v_scroll_bar().visible, "%s" % room)
		for card: TradeCard in tab.cards:
			var at: Rect2 = card.get_global_rect()
			assert_true(seen.encloses(at), "%s: %s in %s" % [room, at, seen])
			for label: Node in card.find_children("*", "Label", true, false):
				var words := label as Label
				if words.is_visible_in_tree():
					assert_true(at.encloses(words.get_global_rect()), words.text)
					assert_lte(WindowText.ink(words), words.size.x + 1.0, words.text)
		var worded: int = tab.worded
		var changes: int = WindowText.changes
		for i: int in 8:
			_frame(main, 0, TraderTab.READ_EVERY)
		assert_eq(tab.worded, worded)
		assert_eq(WindowText.changes, changes)
		main.free()
