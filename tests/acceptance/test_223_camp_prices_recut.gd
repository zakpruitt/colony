extends MainFixture
## Spec 223, the Camp's prices re-cut: a resource price that grows at its own rate, thirty ranks
## for the three long upgrades, a short resource paid four to one in another, the row that says
## so, and old saves that load as they were.

const SEED: int = 7
const BLADES: StringName = &"sharp_blades"
const ARMOR: StringName = &"stout_armor"
const MEDICINE: StringName = &"field_medicine"
const MARCH: StringName = &"quick_march"
const PURSE: StringName = &"fat_purse"
const BONES: StringName = &"old_bones"
const EMBERS: StringName = &"embers"
const CLAY: StringName = &"clay"
const GLOWCAPS: StringName = &"glowcaps"
## Sharp Blades' rank whose next costs 8 old bones (round(4 * 1.2 ^ 4)).
const EIGHT_BONES_RANK: int = 7

# --- Helpers -------------------------------------------------------------------


## A simulation with Sharp Blades at [constant EIGHT_BONES_RANK], its gold in hand, 1 old bone
## and [param others] of the other resources, nothing else held.
func _short_seven(others: Dictionary[StringName, int]) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
	sim.party.gold = sim.upgrades.cost(BLADES)
	for id: StringName in Content.resource_ids():
		var count: int = others.get(id, 0)
		sim.party.set_resource(id, count)
	sim.party.set_resource(BONES, 1)
	return sim


func _shop_row(main: Main, id: StringName) -> ShopRow:
	var row: ShopRow = main.hud.shop.rows[Content.upgrade_ids().find(id)]
	assert_eq(row.id, id, "(the rows are in shop order)")
	return row


# --- R1 ------------------------------------------------------------------------


func test_r1_a_resource_price_of_its_own() -> void:
	var blades: UpgradeDef = Content.upgrade(BLADES)
	assert_eq(blades.resource_growth, 1.2, "the long upgrades' resource grows 1.2 a rank")
	assert_eq(blades.resource_cost_at(2), 0, "gold alone before rank 3")
	assert_eq(blades.resource_cost_at(3), 4, "rank 3: the base")
	assert_eq(blades.resource_cost_at(10), roundi(4 * pow(1.2, 7)), "rank 10: 4 * 1.2 ^ 7")
	assert_eq(blades.resource_cost_at(10), 14, "which is 14")
	assert_eq(blades.resource_cost_at(29), 458, "rank 29: round(4 * 1.2 ^ 26)")
	assert_eq(blades.cost_at(10), roundi(30 * pow(1.378, 10)), "the gold is cost_growth's alone")
	var medicine: UpgradeDef = Content.upgrade(MEDICINE)
	assert_eq(medicine.resource_growth, 1.5, "the short upgrades' resource grows 1.5 a rank")
	var today: Array[int] = [0, 0, 0, 5, 8, 11, 17, 25, 38, 57]
	for rank: int in today.size():
		assert_eq(medicine.resource_cost_at(rank), today[rank], "Field Medicine rank %d" % rank)


# --- R2 ------------------------------------------------------------------------


func test_r2_thirty_ranks() -> void:
	for id: StringName in [BLADES, ARMOR, PURSE]:
		var def: UpgradeDef = Content.upgrade(id)
		assert_eq(def.max_rank, 30, "%s has 30 ranks" % id)
		assert_eq(def.cost_growth, 1.378, "%s's gold grows 1.378 a rank" % id)
		assert_eq(def.resource_base, 4, "%s's resource starts at 4" % id)
		assert_eq(def.cost_at(30), -1, "%s: nothing past 30" % id)
	assert_eq(Content.upgrade(BLADES).cost_at(29), 327604, "rank 30 of Sharp Blades: gold")
	assert_eq(Content.upgrade(BLADES).resource_cost_at(29), 458, "and old bones")
	assert_eq(Content.upgrade(ARMOR).cost_at(29), 327604, "Stout Armor's base is Sharp Blades'")
	assert_eq(Content.upgrade(PURSE).cost_at(29), 436805, "Fat Purse's: round(40 * 1.378 ^ 29)")
	assert_eq(Content.upgrade(BLADES).per_rank, 0.05, "what a rank gives stays")
	var gold_today: Array[int] = [25, 38, 56, 84, 127, 190, 285, 427, 641, 961]
	for id: StringName in [MEDICINE, MARCH]:
		var def: UpgradeDef = Content.upgrade(id)
		assert_eq(def.max_rank, 10, "%s keeps 10 ranks" % id)
		for rank: int in gold_today.size():
			assert_eq(def.cost_at(rank), gold_today[rank], "%s rank %d's gold" % [id, rank])


# --- R3 ------------------------------------------------------------------------


func test_r3_a_swap_pays() -> void:
	assert_eq(Upgrades.SWAP_RATE, 4, "four of another for one")
	# Short 7 with 100 embers: bought, the bone first, 28 embers for the rest.
	var sim: Simulation = _short_seven({EMBERS: 100})
	assert_eq(sim.upgrades.resource_cost(BLADES), 8, "(setup: the rank costs 8 old bones)")
	assert_true(sim.upgrades.can_pay(BLADES, sim.party), "can_pay answers for the swap")
	assert_true(sim.upgrades.has_resource_for(BLADES, sim.party), "and so does the goals' ask")
	var expected: Dictionary[StringName, int] = {BONES: 1, EMBERS: 28}
	assert_eq(sim.upgrades.payment(BLADES, sim.party), expected, "the bone, then 28 embers")
	assert_true(Shelves.bought(sim, BLADES), "bought")
	assert_eq(sim.party.resource(EMBERS), 72, "28 embers taken")
	assert_eq(sim.party.resource(BONES), 0, "the old bones at 0")
	assert_eq(sim.party.gold, 0, "and the gold")
	assert_true(sim.camp.has_gathered(BONES), "old bones still count as gathered")
	assert_true(sim.camp.has_gathered(EMBERS), "and embers")
	# The most held first, a tie by order (glowcaps before clay), never a last one.
	var order: Array[StringName] = Content.resource_ids()
	assert_lt(order.find(GLOWCAPS), order.find(CLAY), "(glowcaps come first in the order)")
	sim = _short_seven({EMBERS: 10, CLAY: 20, GLOWCAPS: 20})
	expected = {BONES: 1, GLOWCAPS: 19, CLAY: 9}
	assert_eq(sim.upgrades.payment(BLADES, sim.party), expected, "glowcaps to the last, then clay")
	assert_true(Shelves.bought(sim, BLADES), "bought from two")
	assert_eq(sim.party.resource(GLOWCAPS), 1, "the glowcaps' last one kept")
	assert_eq(sim.party.resource(CLAY), 11, "9 clay taken")
	assert_eq(sim.party.resource(EMBERS), 10, "embers untouched")
	# The most held first, however late in the order.
	sim = _short_seven({EMBERS: 30, CLAY: 20, GLOWCAPS: 20})
	expected = {BONES: 1, EMBERS: 28}
	assert_eq(sim.upgrades.payment(BLADES, sim.party), expected, "embers, held most")
	# 28 embers are 27 to spare: not enough, and nothing is taken.
	sim = _short_seven({EMBERS: 28})
	assert_false(sim.upgrades.can_pay(BLADES, sim.party), "27 to spare cannot cover 28")
	assert_false(sim.upgrades.has_resource_for(BLADES, sim.party), "nor for the goals")
	assert_eq(sim.upgrades.payment(BLADES, sim.party), {} as Dictionary[StringName, int], "none")
	assert_false(Shelves.bought(sim, BLADES), "not bought")
	assert_eq(sim.party.resource(EMBERS), 28, "the embers kept")
	assert_eq(sim.party.resource(BONES), 1, "the bone kept")
	# The gold is still wanted.
	sim = _short_seven({EMBERS: 100})
	sim.party.gold -= 1
	assert_false(sim.upgrades.can_pay(BLADES, sim.party), "a gold short is not swapped")
	# Auto-buy buys it too.
	sim = _short_seven({EMBERS: 100})
	for id: StringName in Shelves.camp_ids():
		if id != BLADES:
			sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	sim.camp.set_auto_buy(true)
	var bought: bool = step_until(
		sim, func() -> bool: return sim.upgrades.rank(BLADES) > EIGHT_BONES_RANK, ticks_in(3.0)
	)
	assert_true(bought, "auto-buy pays with the swap")
	assert_eq(sim.party.resource(EMBERS), 72, "the same 28 embers")
	_check_gathered()


## A rank paid wholly by a swap leaves its resource not gathered, through a save and a load; a
## save without the list answers as before; a bad list is refused by name.
func _check_gathered() -> void:
	var sim := Simulation.new(SEED)
	sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
	sim.party.gold = sim.upgrades.cost(BLADES)
	sim.party.set_resource(EMBERS, 100)
	assert_false(sim.camp.has_gathered(BONES), "(no old bone yet)")
	assert_true(Shelves.bought(sim, BLADES), "a rank paid wholly by a swap")
	assert_eq(sim.party.resource(EMBERS), 68, "32 embers for 8 old bones")
	assert_false(sim.camp.has_gathered(BONES), "old bones are still not gathered")
	assert_true(sim.camp.has_gathered(EMBERS), "embers are")
	var saved: Dictionary = sim.to_save()
	assert_eq(saved.get("gathered") as Array, ["embers"], "the save lists what was gathered")
	var loaded: Simulation = Simulation.from_save(_through_json(saved))
	assert_not_null(loaded, "it loads")
	assert_false(loaded.camp.has_gathered(BONES), "loaded: old bones not gathered")
	assert_true(loaded.camp.has_gathered(EMBERS), "loaded: embers gathered")
	# Embers spent to none on Fat Purse stay gathered.
	loaded.upgrades.set_rank(PURSE, 3)
	loaded.party.gold = loaded.upgrades.cost(PURSE)
	loaded.party.set_resource(EMBERS, loaded.upgrades.resource_cost(PURSE))
	assert_true(Shelves.bought(loaded, PURSE), "(Fat Purse bought with every ember)")
	assert_eq(loaded.party.resource(EMBERS), 0, "(no embers left)")
	assert_true(loaded.camp.has_gathered(EMBERS), "embers, once held, stay gathered")
	# A save from before: no list, and today's rule (a rank past 3 that names it).
	var old: Dictionary = saved.duplicate(true)
	old.erase("gathered")
	var from_old: Simulation = Simulation.from_save(_through_json(old))
	assert_not_null(from_old, "a save without the list loads")
	assert_true(from_old.camp.has_gathered(BONES), "old: a rank past 3 counts as gathered")
	assert_false(from_old.camp.has_gathered(GLOWCAPS), "old: glowcaps never held")
	for bad: Array in [["clay", "clay"], ["no_such_resource"], [3]]:
		var wrong: Dictionary = saved.duplicate(true)
		wrong["gathered"] = bad
		var problems: PackedStringArray = Simulation.save_problems(wrong)
		assert_eq(problems.size(), 1, "%s refused: %s" % [bad, problems])
		assert_true(problems.size() == 1 and problems[0].begins_with("gathered"), "by name")
	var not_list: Dictionary = saved.duplicate(true)
	not_list["gathered"] = "clay"
	assert_eq(Simulation.save_problems(not_list).size(), 1, "a list or nothing")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_row_says_so() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for id: StringName in Shelves.camp_ids():
		sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
	var price: int = sim.upgrades.cost(BLADES)
	sim.party.gold = price
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 0)
	sim.party.set_resource(BONES, 1)
	sim.party.set_resource(EMBERS, 100)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var blades: ShopRow = _shop_row(main, BLADES)
	assert_true(blades.needs_label.is_visible_in_tree(), "the line shows")
	# The longer words when the row has room for them (ShopRow.swap_for).
	assert_string_starts_with(blades.needs_label.text, "Trades 28 embers for ", "one resource")
	assert_string_contains(blades.needs_label.text, "7 old bones", "for what it lacks")
	assert_false(blades.needs_label.text.ends_with(ShopRow.CUT), "one resource: whole")
	assert_eq(_colour(blades.needs_label), UiColours.colour(&"soft"), "in the Needs voice")
	assert_false(blades.now_label.is_visible_in_tree(), "in the Needs place")
	assert_true(blades.buy_button.offers and not blades.buy_button.disabled, "it offers")
	assert_eq(blades.buy_button.look(), &"offers", "drawn offering")
	assert_eq(blades.buy_button.text, ShopRow.price_text(price, 8), "the named resource's price")
	assert_eq(blades.buy_button.icon, ResourceIcon.texture(BONES), "and its icon")
	assert_eq(main.hud.shop.affordable_count(), 1, "the shop counts it as one to buy")
	# Two resources.
	sim.party.set_resource(EMBERS, 21)
	sim.party.set_resource(CLAY, 9)
	_frame(main, 0)
	await _frames()
	# Both named when the row has room, else what they pay as one (the card names each).
	assert_has(
		[
			"Trades 20 embers and 8 clay for 7 old bones",
			"Trades 28 others for 7 old bones",
		],
		blades.needs_label.text,
		"two resources"
	)
	assert_false(blades.needs_label.text.ends_with(ShopRow.CUT), "whole, not cut")
	assert_true(blades.buy_button.offers, "still offering")
	# Uncoverable: what it needs and where from, as before.
	sim.party.set_resource(EMBERS, 10)
	sim.party.set_resource(CLAY, 0)
	_frame(main, 0)
	await _frames()
	var crypt: String = PlaceText.area_name(Content.area_of_resource(BONES))
	assert_eq(
		blades.needs_label.text, "Needs 7 more old bones, from %s" % crypt, "uncoverable: today's"
	)
	assert_true(blades.buy_button.disabled and not blades.buy_button.offers, "and off")


# --- R5 ------------------------------------------------------------------------


func test_r5_old_saves_load() -> void:
	var old_max: Dictionary[StringName, int] = {
		BLADES: 20, ARMOR: 20, MEDICINE: 10, MARCH: 10, PURSE: 20
	}
	var sim := Simulation.new(SEED)
	for id: StringName in old_max:
		sim.upgrades.set_rank(id, old_max[id])
	sim.party.gold = 123_456
	var saved: Dictionary = sim.to_save()
	assert_eq(saved["version"] as int, 13, "the version stays 13")
	var loaded: Simulation = Simulation.from_save(_through_json(saved))
	assert_not_null(loaded, "it loads")
	for id: StringName in old_max:
		assert_eq(loaded.upgrades.rank(id), old_max[id], "%s at its old maximum" % id)
	assert_eq(loaded.party.gold, 123_456, "its gold, nothing given back")
	assert_eq(loaded.upgrades.cost(BLADES), roundi(30 * pow(1.378, 20)), "rank 21 is for sale")
	assert_eq(loaded.upgrades.cost(MEDICINE), -1, "Field Medicine stays done")
