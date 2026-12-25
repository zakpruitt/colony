extends CampFixture
## Acceptance tests for specs/354-a-price-shows-what-will-be-paid/spec.md, one per requirement.

const ROOMS: Array[Vector2i] = [ROOM_LARGE, ROOM_SMALL]
const BLADES: StringName = &"sharp_blades"
const RAMPART: StringName = &"colony_rampart"
const GLOWCAPS: StringName = &"glowcaps"
const CLAY: StringName = &"clay"
const BONES: StringName = &"old_bones"
## Sharp Blades' rank whose next asks 5 old bones.
const FIVE_BONES_RANK: int = 4
const RICH: int = 100_000_000


## A camp with every guardian beaten, all the gold it could want, Sharp Blades' next rank asking
## 5 old bones and Rampart's one of each, and [param held] of each resource in the purse's order.
func _priced_camp(room: Vector2i, held: Array[int]) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true
	sim.upgrades.set_rank(BLADES, FIVE_BONES_RANK)
	assert_eq(sim.upgrades.resource_cost(BLADES), 5, "setup: 5 old bones")
	assert_eq(sim.upgrades.resource_cost(RAMPART), 1, "setup: one of each")
	assert_eq(sim.upgrades.swap_rate(), 4, "setup: four for one")
	sim.party.gold = RICH
	_fill_purse(sim, held)
	return main


## Glowcaps, clay, old bones and embers, in the purse's order.
static func _fill_purse(sim: Simulation, held: Array[int]) -> void:
	var ids: Array[StringName] = Content.resource_ids()
	for i: int in ids.size():
		sim.party.set_resource(ids[i], held[i])


func _button_on(main: Main, page: ShopWindow.Page, id: StringName) -> PriceButton:
	var shop: ShopWindow = await _camp_on(main, page)
	return Shelves.row_of(shop, id).buy_button


## What [param button] tells of each part: "clay 13".
static func _parts_told(button: PriceButton) -> Array[String]:
	var told: Array[String] = []
	for part: PricePart in button.parts:
		told.append("%s %s" % [part.id, part.words])
	return told


## Every part of [param button] was drawn as one that is held, with nothing after its number.
func _check_held(button: PriceButton, what: String) -> void:
	assert_eq(button.inks_drawn.size(), button.parts.size(), "%s: every part drawn" % what)
	for i: int in button.parts.size():
		var part: PricePart = button.parts[i]
		assert_eq(part.state, PricePart.State.HELD, "%s: %s held" % [what, part.id])
		assert_eq(button.inks_drawn[i], button.text_drawn, "%s: in the button's colour" % what)
		assert_eq(button.places[i].size.x, part.wide, "%s: no room for arrows" % what)


## Each number of [param button] inks inside its border and clear of the others.
func _check_inside(button: PriceButton, what: String) -> void:
	var inside := Rect2(Vector2.ONE, button.size - Vector2(2, 2))
	var inked: Array[Rect2] = []
	for place: Rect2 in button.places:
		var box := Rect2(place.position + Vector2.DOWN, Vector2(place.size.x, UiText.CAP_HEIGHT))
		assert_true(inside.encloses(box), "%s: %s in %s" % [what, box, inside])
		for other: Rect2 in inked:
			assert_false(box.intersects(other), "%s: %s clear of %s" % [what, box, other])
		inked.append(box)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_covered_price_is_what_will_be_paid() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _priced_camp(room, [60, 0, 0, 0])
		var sim: Simulation = main.simulation
		var blades: PriceButton = await _button_on(main, ShopWindow.Page.UPGRADES, BLADES)
		assert_eq(_parts_told(blades), ["glowcaps 20"] as Array[String], "%s: not the bones" % room)
		assert_true(blades.offers, "it can be pressed")
		_check_held(blades, "%s blades" % room)
		# Some bones held: they go too, in the purse's order.
		_fill_purse(sim, [60, 0, 2, 0])
		await _play_still(main)
		assert_eq(_parts_told(blades), ["glowcaps 12", "old_bones 2"] as Array[String], "both paid")
		_check_held(blades, "%s two" % room)
		_fill_purse(sim, [0, 14, 0, 0])
		var rampart: PriceButton = await _button_on(main, ShopWindow.Page.COLONY, RAMPART)
		assert_eq(_parts_told(rampart), ["clay 13"] as Array[String], "%s: clay alone" % room)
		_check_held(rampart, "%s rampart" % room)
		# Short of gold as well, the payment is told all the same, quietly.
		sim.party.gold = 0
		await _play_still(main)
		assert_eq(_parts_told(rampart), ["clay 13"] as Array[String], "without the gold")
		assert_eq(rampart.tints_drawn[0], UiButton.ICON_OFF, "quiet on a button that is off")
		_check_held(rampart, "%s no gold" % room)
		sim.party.gold = RICH
		await _play_still(main)
		sim.camp.buy_upgrade(RAMPART)
		sim.step()
		assert_eq(sim.upgrades.rank(RAMPART), 1, "bought")
		assert_eq(sim.party.resource(CLAY), 1, "and 13 clay is what it took")


func test_r1_any_payment_fits_its_button() -> void:
	var main: Main = _priced_camp(ROOM_SMALL, [0, 0, 0, 0])
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.COLONY)
	var most: int = 0
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		var row: ShopRow = Shelves.row_of(shop, id)
		for rank: int in def.max_rank:
			sim.upgrades.set_rank(id, rank)
			var asked: int = def.resource_cost_at(rank)
			if asked == 0:
				continue
			# What is short is spread over the others, so that as many as can be are paid.
			for own: int in [0, asked - 1]:
				for spare: int in [asked * 2 + 1, asked * 9 + 1]:
					_fill_purse(sim, [spare, spare, spare, spare])
					sim.party.set_resource(BONES if def.every_resource else def.resource, own)
					row.refresh(sim.upgrades, sim.party, 0.0)
					if sim.upgrades.has_resource_for(id, sim.party):
						most = maxi(most, row.buy_button.parts.size())
						_check_inside(row.buy_button, "%s rank %d" % [id, rank])
	assert_eq(most, 4, "setup: all four paid at once somewhere")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_price_that_cannot_be_paid_says_what_is_held() -> void:
	var main: Main = _priced_camp(ROOM_LARGE, [20, 0, 0, 0])
	var sim: Simulation = main.simulation
	var blades: PriceButton = await _button_on(main, ShopWindow.Page.UPGRADES, BLADES)
	assert_eq(_parts_told(blades), ["old_bones 0/5"] as Array[String], "one glowcap too few")
	assert_true(blades.disabled, "off")
	assert_eq(blades.inks_drawn[0], UiColours.colour(UiColours.BONE), "bright")
	# One more glowcap and the swap pays; the bones themselves, and nothing is swapped.
	_fill_purse(sim, [21, 0, 0, 0])
	await _play_still(main)
	assert_eq(_parts_told(blades), ["glowcaps 20"] as Array[String], "covered")
	_fill_purse(sim, [21, 0, 5, 0])
	await _play_still(main)
	assert_eq(_parts_told(blades), ["old_bones 5"] as Array[String], "held outright")
	_check_held(blades, "outright")
	_fill_purse(sim, [1, 13, 0, 1])
	var rampart: PriceButton = await _button_on(main, ShopWindow.Page.COLONY, RAMPART)
	assert_eq(
		_parts_told(rampart),
		["glowcaps 1", "clay 5", "embers 1"] as Array[String],
		"one swapped for"
	)
	_fill_purse(sim, [1, 5, 0, 1])
	await _play_still(main)
	assert_eq(
		_parts_told(rampart),
		["glowcaps 1", "clay 1", "old_bones 0/1", "embers 1"] as Array[String],
		"short even with the swap: all that is asked"
	)
	_fill_purse(sim, [1, 1, 1, 1])
	await _play_still(main)
	assert_eq(
		_parts_told(rampart),
		["glowcaps 1", "clay 1", "old_bones 1", "embers 1"] as Array[String],
		"held outright"
	)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_tooltip_keeps_the_reason() -> void:
	var main: Main = _priced_camp(ROOM_LARGE, [60, 0, 0, 0])
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
	var blades: ShopRow = Shelves.row_of(shop, BLADES)
	assert_eq(
		_parts_told(blades.buy_button), ["glowcaps 20"] as Array[String], "the button: what goes"
	)
	var said: String = blades.card(sim).body
	assert_string_contains(said, "gold and 5 old bones.")
	assert_string_contains(said, "Trades 20 glowcaps for 5 old bones.")
	_fill_purse(sim, [0, 14, 0, 0])
	assert_string_contains(
		Shelves.row_of(shop, RAMPART).card(sim).body,
		"Trades 12 clay for 1 glowcap, 1 old bone and 1 ember."
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_missing_is_bright_and_held_is_quiet() -> void:
	var bone: Color = UiColours.colour(UiColours.BONE)
	var faint: Color = UiColours.colour(UiColours.FAINT)
	var main: Main = _priced_camp(ROOM_LARGE, [0, 0, 5, 0])
	var sim: Simulation = main.simulation
	var blades: PriceButton = await _button_on(main, ShopWindow.Page.UPGRADES, BLADES)
	assert_ne(blades.gold_ink_drawn, bone, "the gold held: the button's own colour")
	sim.party.gold = floori(sim.upgrades.cost(BLADES) / 2.0)
	await _play_still(main)
	assert_eq(blades.gold_ink_drawn, bone, "gold alone short: bright")
	assert_eq(blades.coin_tint_drawn, Color.WHITE, "its coin whole")
	assert_gt(blades.saved, 0, "the bar of what is saved stays")
	assert_eq(blades.inks_drawn[0], faint, "the bones held are quiet")
	assert_eq(blades.tints_drawn[0], UiButton.ICON_OFF, "and their picture")
	# Paid for by a swap, the resources are not the problem.
	_fill_purse(sim, [60, 0, 0, 0])
	await _play_still(main)
	assert_eq(blades.gold_ink_drawn, bone, "bright beside a swap")
	assert_gt(blades.saved, 0, "with its bar")
	assert_eq(blades.inks_drawn[0], faint, "what the swap takes is quiet")
	_fill_purse(sim, [0, 0, 1, 0])
	await _play_still(main)
	assert_eq(blades.gold_ink_drawn, bone, "both short: bright")
	assert_eq(blades.inks_drawn[0], bone, "both")
	assert_eq(blades.saved, -1, "and no bar")
	sim.party.gold = RICH
	await _play_still(main)
	assert_eq(blades.gold_ink_drawn, faint, "the gold held on a button that is off: quiet")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_parts_are_made_when_the_payment_reads_differently() -> void:
	var main: Main = _priced_camp(ROOM_LARGE, [60, 0, 0, 0])
	var sim: Simulation = main.simulation
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
	var blades: PriceButton = Shelves.row_of(shop, BLADES).buy_button
	var parts: Array[PricePart] = blades.parts
	assert_eq(_parts_told(blades), ["glowcaps 20"] as Array[String], "setup: swapped for")
	# More to pay with, and gold, change nothing paid.
	_fill_purse(sim, [75, 3, 0, 2])
	sim.party.gold -= 1
	shop.advance(STEP)
	assert_same(blades.parts, parts, "the same payment: nothing made")
	# Clay is now the most spare.
	_fill_purse(sim, [75, 90, 0, 2])
	shop.advance(STEP)
	assert_eq(_parts_told(blades), ["clay 20"] as Array[String], "paid in clay")
	parts = blades.parts
	# The swap's rate is part of the payment, though nothing held has moved.
	sim.upgrades.set_rank(&"trade_post", 2)
	shop.advance(STEP)
	assert_eq(_parts_told(blades), ["clay 10"] as Array[String], "two for one")
	assert_not_same(blades.parts, parts, "made again")
	# A long price: one short of thousands reads as the price held outright does.
	var banner: ShopRow = Shelves.row_of(shop, &"colony_banner")
	sim.upgrades.set_rank(&"colony_banner", 49)
	var asked: int = sim.upgrades.resource_cost(&"colony_banner")
	assert_gt(asked, 10_000, "setup: told in thousands")
	_fill_purse(sim, [asked, asked, asked, asked + 50])
	banner.refresh(sim.upgrades, sim.party, 0.0)
	parts = banner.buy_button.parts
	var told: Array[String] = _parts_told(banner.buy_button)
	_fill_purse(sim, [asked, asked - 1, asked, asked + 50])
	banner.refresh(sim.upgrades, sim.party, 0.0)
	assert_eq(_parts_told(banner.buy_button), told, "it reads the same")
	assert_same(banner.buy_button.parts, parts, "so nothing is made")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_button_is_as_tall_as_its_parts() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _priced_camp(room, [0, 0, 5, 0])
		var sim: Simulation = main.simulation
		var blades: PriceButton = await _button_on(main, ShopWindow.Page.UPGRADES, BLADES)
		var one_line: float = blades.size.y
		_fill_purse(sim, [0, 14, 0, 0])
		var rampart: PriceButton = await _button_on(main, ShopWindow.Page.COLONY, RAMPART)
		assert_eq(rampart.parts.size(), 1, "%s: clay alone" % room)
		assert_eq(rampart.size.y, one_line, "as tall as a price of one resource")
		assert_eq(rampart.size.y, float(PriceButton.TALL[1]), "one line of parts")
		var middle: float = rampart.places[0].get_center().x
		assert_almost_eq(middle, rampart.size.x / 2.0, 1.0, "in the button's middle")


func test_r6_a_third_part_stands_in_the_middle() -> void:
	var main: Main = _priced_camp(ROOM_SMALL, [319, 319, 159, 319])
	main.simulation.upgrades.set_rank(BLADES, 27)
	var blades: PriceButton = await _button_on(main, ShopWindow.Page.UPGRADES, BLADES)
	assert_eq(
		_parts_told(blades),
		["glowcaps 318", "clay 318", "old_bones 159"] as Array[String],
		"three long amounts"
	)
	assert_eq(blades.places[0].position.y, blades.places[1].position.y, "two")
	assert_gt(blades.places[2].position.y, blades.places[0].position.y, "over one")
	var middle: float = blades.size.x / 2.0
	assert_almost_eq(blades.places[2].get_center().x, middle, 1.0, "in the middle")
	var both: Rect2 = blades.places[0].merge(blades.places[1])
	assert_almost_eq(both.get_center().x, middle, 1.0, "as the two over it are")
