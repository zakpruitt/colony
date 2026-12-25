extends CampFixture
## Acceptance tests for specs/341-pay-in-pictures/spec.md, one per requirement.

const MOSSY: StringName = &"mossy_hollow"
## Requests of data/requests: one paying gold alone, and one 3 tonics too.
const PLAIN: StringName = &"cull_the_nests"
const TONICS: StringName = &"thin_the_hordes"
## A trade of data/trades that wants 90 embers.
const EMBERS: StringName = &"embers_for_tonics"
const EMBERS_WANTED: int = 90
## A trade of data/trades that asks gold, the one thing asked that grows with the stages held.
const GOLD_TRADE: StringName = &"gold_for_firebrick"
## The stage held in the widest case, and more gold than a request pays there or a purse is
## likely to hold.
const DEEP: int = 180
const MOST_PAID: int = 99_999_999_999
const MOST_HELD: int = 99_999_999_999


## A game in [param room] with every area open, the board holding [constant PLAIN] and
## [constant TONICS], and the trader here offering [constant EMBERS] thrice.
func _paying(room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	sim.requests.restore(0, PLAIN, MOSSY, 37, 0)
	sim.requests.restore(1, TONICS, MOSSY, 300, 0)
	sim.requests.restore(2, &"", &"", 0, 10_000_000)
	_offer(sim, EMBERS)
	return main


## The trader here with [param id] in every place, the last of them taken.
static func _offer(sim: Simulation, id: StringName) -> void:
	var offers: Array[StringName] = [id, id, id]
	sim.trader.restore(true, 9000, offers, [false, false, true] as Array[bool])


## Two frames in which the trader's cards are read and laid out.
func _read_cards(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0, TraderTab.READ_EVERY)
		await _frames()


## [param parts] all show, left to right, none on another.
func _in_a_row(parts: Array[Control], what: String) -> void:
	for i: int in parts.size():
		assert_true(parts[i].is_visible_in_tree(), "%s: part %d shows" % [what, i])
		assert_gt(parts[i].size.x, 0.0, "%s: part %d has width" % [what, i])
		if i > 0:
			var before: Rect2 = parts[i - 1].get_global_rect()
			var at: Rect2 = parts[i].get_global_rect()
			assert_gte(at.position.x, before.end.x, "%s: part %d after the last" % [what, i])
			assert_true(
				at.position.y < before.end.y and before.position.y < at.end.y, "%s: level" % what
			)


func test_r1_pay_is_drawn() -> void:
	var main: Main = _paying()
	var sim: Simulation = main.simulation
	var board: BoardTab = (await _camp_on(main, ShopWindow.Page.REQUESTS)).board
	var plain: BoardNote = board.notes[0]
	assert_eq(plain.pays.text, "Pays", "one word")
	assert_eq(plain.pay_gold.text, UiFormat.group_thousands(sim.requests.gold_at(0)), "a number")
	var coin := plain.pay_coin.texture as AtlasTexture
	assert_not_null(coin, "the coin")
	assert_eq(coin.atlas, HeroLooksMarks.coin_picture(), "the one a price has")
	_in_a_row([plain.pays, plain.pay_coin, plain.pay_gold, plain.button], "gold alone")
	assert_false(plain.pay_icon.is_visible_in_tree(), "no material: no picture")
	assert_false(plain.pay_count.is_visible_in_tree(), "and no count")
	var both: BoardNote = board.notes[1]
	assert_eq(both.pays.text, "Pays")
	assert_eq(both.pay_gold.text, UiFormat.group_thousands(sim.requests.gold_at(1)))
	assert_eq(both.pay_icon.texture, BoardNote.material_icon(&"tonic"), "the material's picture")
	assert_eq(both.pay_count.text, "3", "and its count")
	var drawn: Vector2 = both.pay_icon.texture.get_size() * WorkshopRows.ICON_SCALE
	assert_eq(both.pay_icon.size, drawn, "as large as in a workshop's store")
	var row := both.pays.get_parent() as Control
	assert_eq(row.size.y, both.button.size.y, "the line no taller for it")
	_in_a_row(
		[both.pays, both.pay_coin, both.pay_gold, both.pay_icon, both.pay_count, both.button],
		"with a material"
	)
	# The place then takes a request with no material.
	both.show_request(Content.request(PLAIN), MOSSY, 0, false, 75)
	assert_eq(both.pay_gold.text, "75")
	assert_false(both.pay_icon.is_visible_in_tree(), "the picture goes")
	assert_false(both.pay_count.is_visible_in_tree(), "and its count")
	# The Journal tells it in words.
	var index: int = Content.request_ids().find(TONICS)
	main.world.listeners.tell(SimEvent.new(SimEvent.Kind.REQUEST_PAID, sim.tick, 1, index, 1240))
	assert_eq(main.hud.journal.sentence_of(0), "Handed in: +1,240 gold, +3 tonics")


func test_r2_a_trade_shows_how_far() -> void:
	var main: Main = _paying()
	var party: Party = main.simulation.party
	var tab: TraderTab = (await _camp_on(main, ShopWindow.Page.REQUESTS)).trader
	var card: TradeCard = tab.cards[0]
	var taken: TradeCard = tab.cards[2]
	var said: Dictionary[int, String] = {
		0: "0 / 90", 29: "29 / 90", 89: "89 / 90", 90: "90 / 90", 1234: "1,234 / 90"
	}
	for held: int in said:
		party.set_resource(&"embers", held)
		await _read_cards(main)
		_says(card.wants_held, said[held], UiColours.BONE, "%d held" % held)
		_in_a_row([card.bar, card.wants_held, card.button], "%d held" % held)
		assert_eq(card.bar.size.y, UiBar.THIN_HEIGHT, "thin")
		var can: bool = held >= EMBERS_WANTED
		assert_eq(card.button.disabled, not can)
		var fill: StringName = UiColours.GOLD if can else &"ember_deep_light"
		assert_eq(card.bar.fill, fill, "%d held: gold once it can be paid" % held)
		if can:
			assert_eq(card.bar.fraction, 1.0, "%d held: full" % held)
		else:
			var share: float = float(held) / EMBERS_WANTED
			assert_almost_eq(card.bar.fraction, share, 1.0 / card.bar.size.x, "%d held" % held)
			assert_lt(card.bar.fraction * card.bar.size.x, card.bar.size.x - 0.5, "not full")
			assert_eq(card.bar.fraction > 0.0, held > 0, "%d held: any at all shows" % held)
		_says(
			taken.wants_held,
			"You have %s" % UiFormat.group_thousands(held),
			UiColours.SOFT,
			"a taken offer"
		)
		assert_false(taken.bar.is_visible_in_tree(), "taken: no bar")
		assert_true(taken.done_label.is_visible_in_tree(), "taken: Traded")
		assert_eq(taken.done_label.text, "Traded")
		assert_gt(
			taken.done_label.global_position.x,
			taken.get_global_rect().get_center().x,
			"at the card's right"
		)


func test_r2_the_least_held_shows() -> void:
	var main: Main = _paying()
	var tab: TraderTab = (await _camp_on(main, ShopWindow.Page.REQUESTS)).trader
	_offer(main.simulation, GOLD_TRADE)
	main.simulation.party.gold = 1
	await _read_cards(main)
	var bar: UiBar = tab.cards[0].bar
	var asked: int = main.simulation.trader.wants_of(GOLD_TRADE)
	assert_lt(bar.size.x / asked, 0.5, "setup: 1 is less than half a pixel")
	var rects: Array[Rect2] = []
	var inks: PackedColorArray = []
	UiBar.strokes(Rect2(Vector2.ZERO, bar.size), bar.fraction, Color.WHITE, -1.0, true, rects, inks)
	assert_eq(rects.size(), 2, "a track and a fill")
	assert_eq(rects[1].size.x, 1.0, "of one pixel, as a request's bar has")


func test_r3_a_great_price_is_told_short() -> void:
	var main: Main = _paying()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.REQUESTS)
	var card: TradeCard = shop.trader.cards[0]
	_offer(sim, GOLD_TRADE)
	var asked: int = sim.trader.wants_of(GOLD_TRADE)
	sim.party.gold = asked
	await _read_cards(main)
	var whole: String = UiFormat.group_thousands(asked)
	assert_eq(card.wants_held.text, "%s / %s" % [whole, whole], "in full while there is room")
	sim.expedition.last_stable_depth = DEEP
	asked = sim.trader.wants_of(GOLD_TRADE)
	assert_gt(asked, 1_000_000_000, "setup: a great price")
	sim.party.gold = asked - 1
	await _read_cards(main)
	var down: String = UiFormat.short_count(asked)
	var up: String = UiFormat.short_count(asked, true)
	assert_eq(card.wants_held.text, "%s / %s" % [down, up], "one short never reads as enough")
	sim.party.gold = asked
	await _read_cards(main)
	assert_eq(card.wants_held.text, "%s / %s" % [down, down], "enough never reads as short")
	assert_false(card.button.disabled)


func test_r3_nothing_is_cut() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _paying(room)
		var sim: Simulation = main.simulation
		sim.expedition.last_stable_depth = DEEP
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.REQUESTS)
		var seen: Rect2 = shop.requests_scroll.get_global_rect()
		assert_false(shop.requests_scroll.get_v_scroll_bar().visible, "%s: no bar" % room)
		var note: BoardNote = shop.board.notes[0]
		for id: StringName in Content.request_ids():
			var def: RequestDef = Content.request(id)
			assert_lt(def.gold_kills * sim.expedition.travel.kill_gold(), MOST_PAID / 10.0, "setup")
			note.show_request(def, MOSSY, def.count, true, MOST_PAID)
			await _frames()
			var what: String = "%s, %s" % [room, id]
			_whole(note, seen, what)
			var parts: Array[Control] = [note.pays, note.pay_coin, note.pay_gold]
			if def.material != &"":
				parts.append_array([note.pay_icon, note.pay_count])
			parts.append(note.button)
			_in_a_row(parts, what)
			assert_true(
				note.get_global_rect().encloses(note.button.get_global_rect()), "%s: button" % what
			)
			for label: Label in [note.pays, note.pay_gold, note.pay_count]:
				if label.is_visible_in_tree():
					assert_lte(WindowText.ink(label), label.size.x, "%s: %s" % [what, label.text])
		sim.party.gold = MOST_HELD
		for id: StringName in Content.resource_ids():
			sim.party.set_resource(id, MOST_HELD)
		sim.works.restore_material(&"firebrick", MOST_HELD)
		sim.works.restore_material(&"tonic", MOST_HELD)
		for id: StringName in Content.trade_ids():
			_offer(sim, id)
			await _read_cards(main)
			for card: TradeCard in shop.trader.cards:
				var what: String = "%s, %s, %s" % [room, id, card.wants_held.text]
				_whole(card, seen, what)
				var place: Rect2 = card.get_parent_control().get_global_rect()
				assert_eq(card.get_global_rect(), place, "%s: no wider than its place" % what)
				assert_lte(WindowText.ink(card.wants_held), card.wants_held.size.x, what)
			var open: TradeCard = shop.trader.cards[0]
			_in_a_row([open.bar, open.wants_held, open.button], "%s, %s" % [room, id])
			assert_gte(
				open.bar.size.x, TradeCard.BAR_LEAST, "%s, %s: a bar to be seen" % [room, id]
			)
		main.free()
