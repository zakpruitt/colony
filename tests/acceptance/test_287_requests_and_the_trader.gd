extends CampFixture
## Acceptance tests for specs/287-requests-and-the-trader/spec.md, one per requirement.

const REQUESTS: ShopWindow.Page = ShopWindow.Page.REQUESTS


## A camp in [param room] whose board has three requests and
## whose trader is here with an offer in every place.
func _asked(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	sim.requests.open_board()
	_frame(main, 1)
	var offers: Array[StringName] = Content.trade_ids().slice(0, Trader.PLACES)
	sim.trader.restore(true, 100_000, offers, [false, false, false] as Array[bool])
	return main


## Every label of [param card] that shows is whole inside it, and it is whole inside [param room].
func _whole(card: Control, room: Rect2, what: String) -> void:
	var at: Rect2 = card.get_global_rect()
	assert_true(card.is_visible_in_tree(), "%s shows" % what)
	assert_true(room.grow(0.5).encloses(at), "%s: %s in %s" % [what, at, room])
	for part: Node in card.find_children("*", "Label", true, false):
		var label := part as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			var words: Rect2 = label.get_global_rect()
			assert_true(at.grow(0.5).encloses(words), "%s: '%s'" % [what, label.text])


func test_r1_six_tabs() -> void:
	assert_eq(CampTabs.NAMES.size(), 6)
	assert_eq(CampTabs.NAMES[REQUESTS], "Requests")
	assert_eq(ShopWindow.Page.size(), 6)
	assert_eq(CampTabs.TIPS.size(), 6)
	var main: Main = _asked()
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
	shop.waits.requests = 2
	shop.trader._unseen = true
	assert_eq(shop.waiting_on(REQUESTS), 3, "the board's and the trader's")
	for opens: Callable in [
		shop.campsite.board.picked.emit,
		shop.campsite.trader.picked.emit,
		shop.strip.picked.emit.bind(CampStrip.BOARD),
		main.hud.camp_watch.picked.emit.bind(CampReadings.TRADER),
	]:
		shop.set_page(ShopWindow.Page.UPGRADES)
		opens.call()
		await _play_still(main)
		assert_eq(shop.page(), REQUESTS, "%s opens it" % opens)
		assert_true(shop.tab_buttons[REQUESTS].lit)


func test_r2_seen_at_once() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _asked(room)
		var shop: ShopWindow = await _camp_on(main, REQUESTS)
		_frame(main, 0, TraderTab.READ_EVERY)
		await _play_still(main)
		var seen: Rect2 = shop.requests_scroll.get_global_rect()
		var needs: float = (shop.requests_scroll.get_child(0) as Control).size.y
		gut.p("%s: the six need %s of %s" % [room, needs, seen.size.y])
		assert_false(shop.requests_scroll.get_v_scroll_bar().visible, "%s: no bar" % room)
		for note: BoardNote in shop.board.notes:
			_whole(note, seen, "%s, note %d" % [room, note.place])
		for card: TradeCard in shop.trader.cards:
			_whole(card, seen, "%s, offer %d" % [room, card.get_parent().get_index()])
		var why: Label = shop.board.notes[0].words
		assert_true(why.is_visible_in_tree(), "%s: why, with room for it" % room)
		var none: Array[StringName] = [&"", &"", &""]
		main.simulation.trader.restore(false, 9000, none, [false, false, false] as Array[bool])
		_frame(main, 0, TraderTab.READ_EVERY)
		await _play_still(main)
		assert_true(why.is_visible_in_tree(), "%s: he is away" % room)
		assert_false(shop.requests_scroll.get_v_scroll_bar().visible, "%s: away, no bar" % room)
		main.free()
		main = _main(room)
		shop = await _camp_on(main, REQUESTS)
		_frame(main, 0, TraderTab.READ_EVERY)
		await _play_still(main)
		seen = shop.requests_scroll.get_global_rect()
		needs = shop.board.size.y + shop.trader.size.y
		gut.p("%s: what is to come needs %s of %s" % [room, needs, seen.size.y])
		assert_false(shop.requests_scroll.get_v_scroll_bar().visible, "%s: early, no bar" % room)
		_whole(shop.board.coming, seen, "%s, the board to come" % room)
		_whole(shop.trader.coming, seen, "%s, the trader to come" % room)
		main.free()


func test_r2_seen_at_once_under_a_heros_window() -> void:
	var main: Main = _asked(ROOM_SMALL)
	main.ui.hero_windows.open_hero(main.simulation.party.heroes[0].id)
	var shop: ShopWindow = await _camp_on(main, REQUESTS)
	assert_lt(shop.requests_scroll.size.y, ShopWindow.ASKED_ROOM, "setup: it stands low")
	assert_false(shop.board.notes[0].words.is_visible_in_tree(), "why gives way")
	assert_true(shop.trader.cards[0].is_visible_in_tree())


func test_r3_an_offer_reads_as_a_recipe() -> void:
	# Each trade there is, holding far more than it asks: the longest words fit.
	var main: Main = _asked()
	var shop: ShopWindow = await _camp_on(main, REQUESTS)
	var card: TradeCard = shop.trader.cards[0]
	# No two held in the same number, and all of them long.
	main.simulation.party.gold = 1_234_567
	for id: StringName in Content.resource_ids():
		main.simulation.party.set_resource(id, 12_000 + Content.resource_ids().find(id))
	main.simulation.works.restore_material(&"firebrick", 1_500)
	main.simulation.works.restore_material(&"tonic", 1_600)
	for id: StringName in Content.trade_ids():
		var def: TradeDef = Content.trade(id)
		var offers: Array[StringName] = [id, id, id]
		main.simulation.trader.restore(true, 9000, offers, [false, true, false] as Array[bool])
		_frame(main, 0, TraderTab.READ_EVERY)
		await _frames()
		var line: float = card.wants.get_global_rect().position.y
		assert_eq(card.gives.get_global_rect().position.y, line, "%s: one line" % id)
		assert_lt(card.wants.global_position.x, card.gives.global_position.x)
		assert_gt(card.wants_held.global_position.y, line, "%s: what is held under it" % id)
		_whole(card, card.get_parent_control().get_global_rect(), String(id))
		var tip: String = _camp_tip(main, card.button)[1]
		var held: int = main.simulation.trader.held(def.gives)
		assert_string_contains(tip, "You have %s." % TradeWords.amount(def.gives, held))


func test_r4_a_request_is_as_tall_as_its_words() -> void:
	var main: Main = _asked()
	var shop: ShopWindow = await _camp_on(main, REQUESTS)
	for note: BoardNote in shop.board.notes:
		var pays: Rect2 = note.pays.get_global_rect()
		var button: Rect2 = note.button.get_global_rect()
		assert_gt(button.position.x, pays.end.x, "beside what it pays")
		assert_true(button.position.y < pays.end.y and pays.position.y < button.end.y, "level")
		assert_almost_eq(note.get_global_rect().end.y - button.end.y, BoardNote.PAD, 1.0)
	# The longest there is still leaves the button its room.
	var note: BoardNote = shop.board.notes[0]
	for id: StringName in Content.request_ids():
		for area: StringName in Content.area_ids():
			note.show_request(Content.request(id), area, 1, true, 1_234_567)
			await get_tree().process_frame
			_whole(note, note.get_global_rect(), "%s in %s" % [id, area])
			assert_true(note.get_global_rect().encloses(note.button.get_global_rect()), "%s" % id)


func test_r5_still_frames_cost_nothing() -> void:
	var main: Main = _asked()
	var shop: ShopWindow = await _camp_on(main, REQUESTS)
	for i: int in 4:
		_frame(main, 0, TraderTab.READ_EVERY)
	var worded: int = shop.board.worded + shop.trader.worded
	var changes: int = WindowText.changes
	for i: int in 20:
		_frame(main, 0, TraderTab.READ_EVERY)
	assert_eq(shop.board.worded + shop.trader.worded, worded)
	assert_eq(WindowText.changes, changes)
