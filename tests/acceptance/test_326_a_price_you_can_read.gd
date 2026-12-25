extends CampFixture
## Acceptance tests for specs/326-a-price-you-can-read/spec.md, one per requirement.

const ROOMS: Array[Vector2i] = [ROOM_LARGE, ROOM_SMALL]
const BLADES: StringName = &"sharp_blades"
const PROVISIONS: StringName = &"provisions"
const GLOWCAPS: StringName = &"glowcaps"
const CLAY: StringName = &"clay"
const BONES: StringName = &"old_bones"
const EMBERS: StringName = &"embers"
## Provisions' rank whose next asks 12 of every resource, and Sharp Blades' whose next asks 8 old
## bones.
const TWELVE_RANK: int = 2
const EIGHT_BONES_RANK: int = 7
const RICH: int = 100_000_000


## A camp with every guardian beaten, Provisions a rank below one that asks 12 of each, all the
## gold it could want and [param held] of each resource in the purse's order.
func _camp_asking_twelve(room: Vector2i, held: Array[int]) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true
	sim.upgrades.set_rank(PROVISIONS, TWELVE_RANK)
	assert_eq(sim.upgrades.resource_cost(PROVISIONS), 12, "setup: 12 of each")
	sim.party.gold = RICH
	_hold_in_order(sim, held)
	return main


static func _hold_in_order(sim: Simulation, held: Array[int]) -> void:
	var ids: Array[StringName] = Content.resource_ids()
	for i: int in ids.size():
		sim.party.set_resource(ids[i], held[i])


static func _part_states(button: PriceButton) -> Array[PricePart.State]:
	var found: Array[PricePart.State] = []
	for part: PricePart in button.parts:
		found.append(part.state)
	return found


static func _part_words(button: PriceButton) -> Array[String]:
	var found: Array[String] = []
	for part: PricePart in button.parts:
		found.append(part.words)
	return found


## Where the digits of a line at [param line] ink: under its row of air, over its descenders.
static func _digits_box(line: Rect2) -> Rect2:
	return Rect2(line.position + Vector2.DOWN, Vector2(line.size.x, UiText.CAP_HEIGHT))


## Everything [param button] shows of its price stands inside its border, clear of the rest.
func _check_price_fits(button: PriceButton, what: String) -> void:
	var inside := Rect2(Vector2.ONE, button.size - Vector2(2, 2))
	var gold: Rect2 = button.name_rect()
	gold = gold.grow_side(SIDE_LEFT, PriceButton.COIN_ROOM)
	assert_true(inside.encloses(gold), "%s: '%s' at %s inside" % [what, button.text, gold])
	assert_eq(button.places.size(), button.parts.size(), "%s: every part placed" % what)
	for i: int in button.places.size():
		var place: Rect2 = _digits_box(button.places[i])
		var called: String = "%s: '%s' at %s" % [what, button.parts[i].words, place]
		assert_true(inside.encloses(place), "%s inside %s" % [called, inside])
		assert_gte(place.position.y, gold.end.y - UiText.DESCENT, "%s under the gold" % called)
		for j: int in i:
			assert_false(
				place.grow(1.0).intersects(_digits_box(button.places[j])), "%s clear" % called
			)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_price_is_its_parts() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _camp_asking_twelve(room, [50, 50, 50, 50])
		var sim: Simulation = main.simulation
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
		var button: PriceButton = Shelves.row_of(shop, PROVISIONS).buy_button
		assert_eq(button.text, UiFormat.group_thousands(sim.upgrades.cost(PROVISIONS)), "gold")
		assert_true(button.coin_drawn.has_area(), "after its coin")
		var ids: Array[StringName] = []
		for part: PricePart in button.parts:
			ids.append(part.id)
		assert_eq(ids, Content.resource_ids(), "each resource, in the purse's order")
		assert_eq(_part_words(button), ["12", "12", "12", "12"] as Array[String], "each its amount")
		assert_eq(button.inks_drawn.size(), 4, "each drawn")
		_check_price_fits(button, "%s" % room)
		for i: int in range(1, button.places.size()):
			assert_eq(button.places[i].position.y, button.places[0].position.y, "on one line")
			assert_gt(button.places[i].position.x, button.places[i - 1].end.x, "left to right")
		# The Camp's own upgrades: one resource, then gold alone on one line.
		sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
		shop = await _camp_on(main, ShopWindow.Page.UPGRADES)
		var blades: PriceButton = Shelves.row_of(shop, BLADES).buy_button
		assert_eq(_part_words(blades), ["8"] as Array[String], "one resource's amount")
		assert_eq(blades.parts[0].id, BONES, "its own")
		_check_price_fits(blades, "%s blades" % room)
		assert_true(blades.size.y > ShopRow.PRICE_HEIGHT, "two lines")
		sim.upgrades.set_rank(BLADES, 0)
		await _drawn_still(main)
		assert_eq(blades.parts.size(), 0, "gold alone")
		assert_eq(blades.size.y, float(ShopRow.PRICE_HEIGHT), "is one line")
		for row: ShopRow in shop.rows:
			assert_false(row.buy_button.text.contains("+"), "%s: no + N" % row.id)


func _drawn_still(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0)
		await _frames()


# --- R2 ------------------------------------------------------------------------


func test_r2_what_is_short_is_seen_where_it_is_short() -> void:
	var held: PricePart.State = PricePart.State.HELD
	var covered: PricePart.State = PricePart.State.COVERED
	var lacking: PricePart.State = PricePart.State.LACKING
	var bone: Color = UiColours.colour(UiColours.BONE)
	for room: Vector2i in ROOMS:
		var main: Main = _camp_asking_twelve(room, [12, 12, 12, 12])
		var sim: Simulation = main.simulation
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
		var button: PriceButton = Shelves.row_of(shop, PROVISIONS).buy_button
		assert_eq(
			_part_states(button), [held, held, held, held] as Array[PricePart.State], "all held"
		)
		for ink: Color in button.inks_drawn:
			assert_eq(ink, button.text_drawn, "in the button's own colour")
		# One short of one, with nothing to spare.
		_hold_in_order(sim, [12, 3, 12, 12])
		await _drawn_still(main)
		assert_eq(
			_part_states(button), [held, lacking, held, held] as Array[PricePart.State], "clay"
		)
		assert_eq(_part_words(button), ["12", "3/12", "12", "12"] as Array[String], "held of asked")
		assert_true(button.disabled, "it cannot be paid")
		assert_eq(button.inks_drawn[1], bone, "the short one plain to see")
		assert_eq(button.tints_drawn[1], Color.WHITE, "its icon whole")
		assert_eq(button.inks_drawn[0], button.text_drawn, "the held one quiet")
		assert_eq(button.tints_drawn[0], UiButton.ICON_OFF, "its icon dim")
		assert_eq(button.saved, -1, "the gold is held: no line")
		_check_price_fits(button, "%s one short" % room)
		# Three short, paid for by the embers, then not.
		_hold_in_order(sim, [7, 7, 7, 500])
		await _drawn_still(main)
		var swapped: Array[PricePart.State] = [covered, covered, covered, held]
		assert_eq(_part_states(button), swapped, "a swap covers three")
		_check_price_fits(button, "%s a swap" % room)
		_hold_in_order(sim, [7, 7, 7, 14])
		await _drawn_still(main)
		assert_eq(
			_part_words(button), ["7/12", "7/12", "7/12", "12"] as Array[String], "three short"
		)
		_check_price_fits(button, "%s three short" % room)
		# Gold alone short: its thin line, under the price.
		_hold_in_order(sim, [12, 12, 12, 12])
		sim.party.gold = floori(sim.upgrades.cost(PROVISIONS) / 2.0)
		await _drawn_still(main)
		assert_almost_eq(float(button.saved), button.size.x / 2.0 - 4.0, 1.0, "half the gold")
		var line: Rect2 = button.saved_rect()
		assert_gt(line.position.y, button.places[0].end.y - UiText.DESCENT, "under the parts")
		assert_true(Rect2(Vector2.ZERO, button.size).encloses(line), "inside the button")

		# Gold and a resource short: no line, so the amount itself says so.
		assert_eq(button.gold_ink_drawn, button.text_drawn, "gold short alone: the line says it")
		_hold_in_order(sim, [12, 3, 12, 12])
		await _drawn_still(main)
		assert_eq(button.saved, -1, "%s both short: no line" % room)
		assert_eq(button.gold_ink_drawn, bone, "the gold drawn as lacking")
		assert_eq(button.coin_tint_drawn, Color.WHITE, "its coin whole")
		assert_eq(button.inks_drawn[0], UiColours.colour(UiColours.FAINT), "the held ones quiet")
		sim.party.gold = RICH
		await _drawn_still(main)
		assert_eq(button.gold_ink_drawn, UiColours.colour(UiColours.FAINT), "gold in hand: quiet")
		assert_eq(button.coin_tint_drawn, HeroLooksMarks.DIM_COIN, "and its coin")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_row_always_says_what_it_does() -> void:
	var main: Main = _camp_asking_twelve(ROOM_LARGE, [0, 0, 0, 0])
	var sim: Simulation = main.simulation
	sim.upgrades.set_rank(&"deep_lore", 3)
	sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
	var shop: ShopWindow = main.hud.shop
	var purses: Array[Array] = [[0, 0, 0, 0], [500, 500, 500, 500], [0, 0, 0, 500], [1, 0, 2, 0]]
	for page: ShopWindow.Page in [ShopWindow.Page.COLONY, ShopWindow.Page.UPGRADES]:
		await _camp_on(main, page)
		for held: Array in purses:
			for gold: int in [0, RICH]:
				sim.party.gold = gold
				_hold_in_order(sim, Array(held, TYPE_INT, &"", null))
				await _drawn_still(main)
				for row: ShopRow in shop.rows:
					if not row.is_visible_in_tree():
						continue
					var what: String = "%s with %s and %d gold" % [row.id, held, gold]
					assert_true(row.gives_label.is_visible_in_tree(), "%s: what it does" % what)
					for label: Label in _said_by(row):
						assert_false(label.text.begins_with("Needs"), "%s: %s" % [what, label.text])
						assert_false(
							label.text.begins_with("Trades"), "%s: %s" % [what, label.text]
						)
	var lore: ShopRow = Shelves.row_of(shop, &"deep_lore")
	assert_eq(
		[lore.gives_label.text, lore.now_label.text, lore.arrow_label.text, lore.next_label.text],
		["Experience", "+12%", ">", "+16%"],
		"Experience +12% > +16%"
	)


func _said_by(row: ShopRow) -> Array[Label]:
	var found: Array[Label] = []
	_labels(row, found)
	return found


# --- R4 ------------------------------------------------------------------------


func test_r4_a_swap_is_told_at_the_price() -> void:
	var main: Main = _camp_asking_twelve(ROOM_LARGE, [12, 12, 12, 12])
	var sim: Simulation = main.simulation
	sim.upgrades.set_rank(&"trade_post", 2)
	assert_eq(sim.upgrades.swap_rate(), 2, "setup: two for one")
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
	var row: ShopRow = Shelves.row_of(shop, PROVISIONS)
	var button: PriceButton = row.buy_button
	var tip: String = _tip_over(main, button)
	assert_false(tip.contains("Needs") or tip.contains("Trades"), "all held: neither (%s)" % tip)
	assert_eq(button.swaps_drawn.size(), 0, "no swap marked")
	# Clay to spare pays for the other three.
	_hold_in_order(sim, [7, 100, 7, 7])
	await _drawn_still(main)
	assert_true(button.offers and not button.disabled, "a swap pays: the button is on")
	assert_eq(button.swaps_drawn.size(), 3, "a mark on each part it covers")
	var told_apart: Array[int] = [0, 2, 3]
	for i: int in 4:
		var marked: bool = button.swaps_drawn.any(
			func(mark: Rect2) -> bool: return button.places[i].encloses(mark)
		)
		assert_eq(marked, told_apart.has(i), "part %d's mark" % i)
		assert_eq(button.inks_drawn[i] != button.text_drawn, told_apart.has(i), "and ink")
		assert_eq(button.parts[i].words, "12", "none reads as lacking")
	_check_price_fits(button, "a swap")
	assert_string_contains(
		_tip_over(main, button), "Trades 30 clay for 5 glowcaps, 5 old bones and 5 embers."
	)
	# Short of one, then of three, with too little to trade.
	_hold_in_order(sim, [12, 12, 12, 9])
	await _drawn_still(main)
	assert_true(button.disabled, "off")
	assert_eq(button.swaps_drawn.size(), 0, "nothing swapped")
	assert_string_contains(_tip_over(main, button), "Needs 3 more embers.")
	_hold_in_order(sim, [11, 20, 7, 0])
	await _drawn_still(main)
	assert_string_contains(
		_tip_over(main, button), "Needs 1 more glowcap, 5 more old bones and 12 more embers."
	)
	# An upgrade of the Camp's, that asks one.
	sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
	_hold_in_order(sim, [0, 0, 1, 100])
	shop = await _camp_on(main, ShopWindow.Page.UPGRADES)
	var blades: PriceButton = Shelves.row_of(shop, BLADES).buy_button
	assert_eq(blades.swaps_drawn.size(), 1, "its bones swapped for")
	assert_string_contains(_tip_over(main, blades), "Trades 14 embers for 7 old bones.")
	_hold_in_order(sim, [0, 0, 1, 5])
	await _drawn_still(main)
	assert_string_contains(_tip_over(main, blades), "Needs 7 more old bones.")


## The words of the tooltip over [param control], on one line.
func _tip_over(main: Main, control: Control) -> String:
	var tip: UiTip = main.hud.shop.tip
	tip.point_at(control.get_global_rect().get_center())
	tip.advance(UiTip.DELAY + 0.05)
	assert_true(tip.card_shown(), "a card shows")
	var said: String = tip.card_body.text.replace("\n", " ")
	tip.point_at(UiTip.NOWHERE)
	tip.advance(0.0)
	return said


# --- R5 ------------------------------------------------------------------------


func test_r5_every_price_fits() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _camp_asking_twelve(room, [3, 3, 3, 3])
		var sim: Simulation = main.simulation
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
		var button: PriceButton = Shelves.row_of(shop, PROVISIONS).buy_button
		assert_eq(button.text.length(), 6, "setup: five-digit gold")
		assert_eq(
			_part_words(button), ["3/12", "3/12", "3/12", "3/12"] as Array[String], "all short"
		)
		_check_price_fits(button, "%s 3/12 four times" % room)
		var alone: PriceButton = Shelves.row_of(shop, BLADES).buy_button
		assert_eq(alone.parts.size(), 0, "setup: gold alone")
		alone.text = "9,999,999"
		_check_price_fits(alone, "%s seven-digit gold" % room)
		# Every rank of every upgrade: held, one short of each, and covered by a swap.
		for id: StringName in Content.upgrade_ids():
			var row: ShopRow = Shelves.row_of(shop, id)
			var def: UpgradeDef = Content.upgrade(id)
			for rank: int in def.max_rank:
				sim.upgrades.set_rank(id, rank)
				var asked: int = def.resource_cost_at(rank)
				for less: int in [0, 1]:
					var short: int = maxi(asked - less, 0)
					for embers: int in [short, asked * 100]:
						_hold_in_order(sim, [short, short, short, embers])
						row.refresh(sim.upgrades, sim.party, 0.0)
						var what: String = "%s %s rank %d less %d" % [room, id, rank, less]
						_check_price_fits(row.buy_button, what)
						assert_true(
							Rect2(Vector2.ZERO, row.size).encloses(row.buy_button.get_rect()),
							"%s: the button in its row" % what
						)


# --- R7 ------------------------------------------------------------------------


func test_r7_a_long_price_folds_and_rounds_against_the_purse() -> void:
	assert_eq(PricePart.short(1250, true), "1.3k", "asked goes up")
	assert_eq(PricePart.short(1250, false), "1.2k", "held goes down")
	assert_eq(PricePart.short(999, true), "999", "whole below a thousand")
	var near := PricePart.new(CLAY, PricePart.State.LACKING, 9_999, 10_000)
	assert_eq(near.words, "9.9k/10k", "one short never reads as enough")
	for asked: int in [1000, 1001, 1250, 9_950, 9_999, 10_000, 10_001, 42_568]:
		for held: int in [0, 999, 1000, 1099, asked / 2, asked - 1]:
			if held >= asked:
				continue
			var told: PackedStringArray = (
				PricePart.new(CLAY, PricePart.State.LACKING, held, asked).words.split("/")
			)
			assert_lte(_count_told(told[0]), held, "%s of %d held" % [told[0], held])
			assert_gte(_count_told(told[1]), asked, "%s of %d asked" % [told[1], asked])
	for room: Vector2i in ROOMS:
		var main: Main = _camp_asking_twelve(room, [3, 3, 3, 3])
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
		var row: ShopRow = Shelves.row_of(shop, PROVISIONS)
		var button: PriceButton = row.buy_button
		var places: Array[Rect2] = button.places
		assert_eq(button.size, Vector2(ShopRow.EACH_BUTTON_WIDE, 46), "taller, never wider")
		assert_true(Rect2(Vector2.ZERO, row.size).encloses(button.get_rect()), "inside its row")
		assert_eq(places[0].position.y, places[1].position.y, "two")
		assert_eq(places[2].position.y, places[3].position.y, "and two")
		assert_gt(places[2].position.y, places[0].position.y, "on a third line")
		assert_eq(places[0].position.x, places[2].position.x, "in columns")
		assert_eq(places[1].position.x, places[3].position.x, "both")


## The count a part's number [param told] stands for: 1,200 for "1.2k".
static func _count_told(told: String) -> int:
	if told.ends_with("k"):
		return roundi(told.trim_suffix("k").to_float() * 1000.0)
	return told.to_int()


# --- R6 ------------------------------------------------------------------------


func test_r6_still_frames_cost_nothing_and_buying_is_as_it_was() -> void:
	var main: Main = _camp_asking_twelve(ROOM_LARGE, [12, 40, 12, 12])
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
	var row: ShopRow = Shelves.row_of(shop, PROVISIONS)
	var drawn: Array[int] = [0]
	for each: ShopRow in shop.rows:
		each.buy_button.draw.connect(func() -> void: drawn[0] += 1)
	await _drawn_still(main)
	var draws: int = row.draws
	var measured: int = UiButton.measures
	var worded: int = WindowText.changes
	var parts: Array[PricePart] = row.buy_button.parts
	drawn[0] = 0
	for i: int in 30:
		shop.advance(STEP)
	# More of what is already held changes nothing shown.
	sim.party.set_resource(CLAY, 41)
	shop.advance(STEP)
	await _frames()
	assert_eq(drawn[0], 0, "no button drawn")
	assert_eq(row.draws, draws, "no row drawn")
	assert_eq(UiButton.measures, measured, "nothing measured")
	assert_eq(WindowText.changes, worded, "nothing worded")
	assert_same(row.buy_button.parts, parts, "no price made again")
	# Gold that fills the bar draws its button and makes no price again.
	sim.party.gold = floori(sim.upgrades.cost(PROVISIONS) * 0.3)
	shop.advance(STEP)
	parts = row.buy_button.parts
	sim.party.gold *= 2
	shop.advance(STEP)
	assert_gt(row.buy_button.saved, 60, "setup: the bar filled on")
	assert_same(row.buy_button.parts, parts, "no price made again for gold")
	# A lacking amount that reads the same, and any amount on a row that waits for its guardian.
	var banner: ShopRow = Shelves.row_of(shop, &"colony_banner")
	sim.upgrades.set_rank(&"colony_banner", 45)
	sim.expedition.travel.guardians_beaten.erase(Content.upgrade(&"deep_lore").opened_by)
	var lore: ShopRow = Shelves.row_of(shop, &"deep_lore")
	_hold_in_order(sim, [1210, 0, 0, 0])
	shop.advance(STEP)
	await _frames()
	assert_eq(banner.buy_button.parts[0].words.get_slice("/", 0), "1.2k", "setup: lacking")
	assert_false(lore.buy_button.visible, "setup: Deep Lore waits")
	var banner_parts: Array[PricePart] = banner.buy_button.parts
	var lore_parts: Array[PricePart] = lore.buy_button.parts
	drawn[0] = 0
	_hold_in_order(sim, [1290, 0, 0, 0])
	shop.advance(STEP)
	await _frames()
	assert_same(banner.buy_button.parts, banner_parts, "1.2k still: nothing made")
	assert_same(lore.buy_button.parts, lore_parts, "a closed row reads no purse")
	assert_eq(drawn[0], 0, "nor drawn")
	_hold_in_order(sim, [1300, 0, 0, 0])
	shop.advance(STEP)
	assert_eq(banner.buy_button.parts[0].words.get_slice("/", 0), "1.3k", "told once it reads so")
	sim.expedition.travel.guardians_beaten[Content.upgrade(&"deep_lore").opened_by] = true
	sim.party.gold = RICH
	# A click, then the row's key: each a rank, for its price.
	for how: String in ["click", "key"]:
		var rank: int = sim.upgrades.rank(PROVISIONS)
		var gold: int = sim.party.gold
		var asked: int = sim.upgrades.resource_cost(PROVISIONS)
		var price: int = sim.upgrades.cost(PROVISIONS)
		_hold_in_order(sim, [asked, asked, asked, asked])
		await _drawn_still(main)
		if how == "click":
			_click_on(main, row.buy_button)
		else:
			press((KEY_0 + int(row.key_label.text)) as Key)
		_frame(main)
		assert_eq(sim.upgrades.rank(PROVISIONS), rank + 1, "%s: a rank bought" % how)
		assert_eq(sim.party.gold, gold - price, "%s: for its gold" % how)
		assert_eq(sim.party.resource(GLOWCAPS), 0, "%s: and its resources" % how)
		assert_true(row.stepping(), "%s: the rank rolls" % how)
		assert_gt(row.flash(), 0.0, "%s: and the pips glint" % how)
		_frame(main, 0, 1.0)
	# Auto-buy, through a swap.
	var before: int = sim.upgrades.rank(PROVISIONS)
	for id: StringName in Content.upgrade_ids():
		if id != PROVISIONS:
			sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	_hold_in_order(sim, [0, 0, 0, 200])
	sim.camp.set_auto_buy(true)
	step_until(sim, func() -> bool: return sim.upgrades.rank(PROVISIONS) > before, 200)
	assert_eq(sim.upgrades.rank(PROVISIONS), before + 1, "auto-buy buys it with a swap")
	assert_lt(sim.party.resource(EMBERS), 200, "for embers")
