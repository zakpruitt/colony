extends SidePathFixture
## Spec 225, the Colony's shelf: four upgrades above the Camp's that open as guardians fall, cost
## gold and some of every resource, and run long; a third tab at the Camp that lists them.

const SEED: int = 7
const BLADES: StringName = &"sharp_blades"
const BANNER: StringName = &"colony_banner"
const RAMPART: StringName = &"colony_rampart"
const TRADE: StringName = &"trade_post"
const LORE: StringName = &"deep_lore"
const BONES: StringName = &"old_bones"
const EMBERS: StringName = &"embers"
const CLAY: StringName = &"clay"
const GLOWCAPS: StringName = &"glowcaps"
const HOLLOW: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
## Sharp Blades' rank whose next costs 8 old bones (round(4 * 1.2 ^ 4)).
const EIGHT_BONES_RANK: int = 7
## Deep Lore's rank in R2's runs, and the factor it gives.
const LORE_RANK: int = 5
const LORE_FACTOR: float = 1.2

# --- Helpers -------------------------------------------------------------------


## A simulation whose Camp is bought out, with [param gold] gold and [param each] of every
## resource.
func _bought_out(gold: int, each: int) -> Simulation:
	var sim := Simulation.new(SEED)
	for id: StringName in Content.upgrade_ids():
		if Content.upgrade(id).shelf == UpgradeDef.Shelf.CAMP:
			sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	sim.party.gold = gold
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, each)
	return sim


## Marks area [param area]'s guardian beaten in [param sim], as a kill of it does.
static func _beat(sim: Simulation, area: StringName) -> void:
	sim.expedition.travel.guardians_beaten[area] = true


## The amount of the first XP_GAINED after the first event of [param kind] in [param events], or
## -1 when there is none.
static func _xp_after(events: Array[SimEvent], kind: SimEvent.Kind) -> int:
	var seen: bool = false
	for event: SimEvent in events:
		if event.kind == kind:
			seen = true
		elif seen and event.kind == SimEvent.Kind.XP_GAINED:
			return event.amount
	return -1


## The first event of [param kind] in [param events], or null.
static func _first_of(events: Array[SimEvent], kind: SimEvent.Kind) -> SimEvent:
	for event: SimEvent in events:
		if event.kind == kind:
			return event
	return null


## The events of [param sim] stepped until one of [param kind] is among them, at most
## [param limit] ticks.
func _until_kind(sim: Simulation, kind: SimEvent.Kind, limit: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in limit:
		sim.step()
		events.append_array(sim.drain_events())
		if _first_of(events, kind) != null:
			return events
	fail_test("no %s within %d ticks" % [SimEvent.Kind.keys()[kind], limit])
	return events


func _shop_row(id: StringName) -> ShopRow:
	for row: ShopRow in _hud.shop.rows:
		if row.id == id:
			return row
	fail_test("no row for %s" % id)
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_a_shelf_and_a_guardian() -> void:
	var blades: UpgradeDef = Content.upgrade(BLADES)
	assert_eq(blades.shelf, UpgradeDef.Shelf.CAMP, "the Camp's shelf is the default")
	assert_eq(blades.opened_by, &"", "open from the start")
	assert_false(blades.every_resource, "one resource")
	var banner: UpgradeDef = Content.upgrade(BANNER)
	assert_not_null(banner, "War Banner is content")
	if banner == null:
		return
	assert_eq(banner.validate(), PackedStringArray(), "and validates")
	var copy: UpgradeDef = banner.duplicate() as UpgradeDef
	copy.opened_by = &"no_such_area"
	var problems: PackedStringArray = copy.validate()
	assert_eq(problems.size(), 1, "an unknown opened_by: %s" % problems)
	assert_true(problems.size() == 1 and problems[0].begins_with("opened_by"), "named")
	copy = banner.duplicate() as UpgradeDef
	copy.resource = CLAY
	problems = copy.validate()
	assert_eq(problems.size(), 1, "every_resource with a resource named: %s" % problems)
	assert_true(problems.size() == 1 and problems[0].begins_with("every_resource"), "named")
	copy = blades.duplicate() as UpgradeDef
	copy.resource = &""
	problems = copy.validate()
	assert_eq(problems.size(), 1, "no resource and every_resource off: %s" % problems)
	assert_true(problems.size() == 1 and problems[0].begins_with("resource"), "named")

	# Before the Slime King falls: neither by hand nor by auto-buy.
	var sim: Simulation = _bought_out(10_000_000, 1_000)
	assert_false(sim.upgrades.is_open(BANNER), "War Banner waits for its guardian")
	assert_true(sim.upgrades.is_open(BLADES), "a Camp upgrade is open")
	assert_false(sim.upgrades.can_pay(BANNER, sim.party), "can_pay is false while closed")
	assert_false(Shelves.bought(sim, BANNER), "not bought by hand")
	sim.camp.set_auto_buy(true)
	run_ticks(sim, ticks_in(3.0))
	assert_eq(sim.upgrades.rank(BANNER), 0, "nor by auto-buy")
	assert_eq(sim.party.gold, 10_000_000, "nothing at all bought")
	# After.
	_beat(sim, HOLLOW)
	assert_true(sim.upgrades.is_open(BANNER), "open once the Slime King is beaten")
	assert_false(sim.upgrades.is_open(RAMPART), "Rampart waits for the Clay Colossus")
	assert_true(sim.upgrades.can_pay(BANNER, sim.party), "and can be paid")
	sim.camp.set_auto_buy(false)
	assert_true(Shelves.bought(sim, BANNER), "bought by hand")
	sim.camp.set_auto_buy(true)
	var bought: bool = step_until(
		sim, func() -> bool: return sim.upgrades.rank(BANNER) >= 2, ticks_in(3.0)
	)
	assert_true(bought, "and by auto-buy")
	assert_eq(sim.upgrades.rank(RAMPART), 0, "a closed one is still passed by")


# --- R2 ------------------------------------------------------------------------


func test_r2_xp_and_the_swap() -> void:
	# A kill's XP: the same run at Deep Lore 0 and 5, to the first XP given.
	var given: Array[int] = []
	for rank: int in [0, LORE_RANK]:
		var sim := Simulation.new(SEED)
		sim.upgrades.set_rank(LORE, rank)
		var events: Array[SimEvent] = _until_kind(sim, SimEvent.Kind.XP_GAINED, ticks_in(120.0))
		given.append(_first_of(events, SimEvent.Kind.XP_GAINED).amount)
	assert_ne(given[0], roundi(given[0] * LORE_FACTOR), "(the kill's XP is large enough to tell)")
	assert_eq(given[1], roundi(given[0] * LORE_FACTOR), "a kill's XP times 1.2 at Deep Lore 5")

	# A quest's XP, and the quest's event says what each hero was given (the journal's words).
	var told: Array[int] = []
	for rank: int in [0, LORE_RANK]:
		var sim: Simulation = _party_short_of(&"rune_stone")
		if sim == null:
			return
		sim.upgrades.set_rank(LORE, rank)
		var events: Array[SimEvent] = _until_kind(sim, SimEvent.Kind.QUEST_DONE, ticks_in(120.0))
		var done: SimEvent = _first_of(events, SimEvent.Kind.QUEST_DONE)
		told.append(done.amount)
		assert_eq(
			_xp_after(events, SimEvent.Kind.QUEST_DONE),
			done.amount,
			"a quest's XP at Deep Lore %d, as its event says" % rank
		)
	assert_ne(told[0], roundi(told[0] * LORE_FACTOR), "(the quest's XP is large enough to tell)")
	assert_eq(told[1], roundi(told[0] * LORE_FACTOR), "a quest's XP times 1.2 at Deep Lore 5")

	# A cache's XP.
	var found: Vector2i = _find(1, false)
	for rank: int in [0, LORE_RANK]:
		var sim: Simulation = winding_simulation(found.x)
		raise_party(sim, QUEST_LEVEL)
		_stand_before(sim, 1, found.y, 1)
		sim.upgrades.set_rank(LORE, rank)
		var events: Array[SimEvent] = _until_kind(sim, SimEvent.Kind.CACHE_OPENED, ticks_in(240.0))
		var paid: int = SidePathRules.xp_at(sim.expedition, 1)
		var factor: float = LORE_FACTOR if rank > 0 else 1.0
		assert_ne(paid, roundi(paid * LORE_FACTOR), "(the cache's XP is large enough to tell)")
		assert_eq(
			_xp_after(events, SimEvent.Kind.CACHE_OPENED),
			roundi(paid * factor),
			"a cache's XP at Deep Lore %d" % rank
		)

	# The swap at Trade Post 0, 1 and 2: Sharp Blades short 7 old bones, with 100 embers.
	var embers_for: Array[int] = [28, 21, 14]
	for rank: int in 3:
		var sim := Simulation.new(SEED)
		sim.upgrades.set_rank(TRADE, rank)
		assert_eq(sim.upgrades.swap_rate(), 4 - rank, "Trade Post %d: %d for 1" % [rank, 4 - rank])
		sim.upgrades.set_rank(BLADES, EIGHT_BONES_RANK)
		sim.party.gold = sim.upgrades.cost(BLADES)
		sim.party.set_resource(BONES, 1)
		sim.party.set_resource(EMBERS, 100)
		var expected: Dictionary[StringName, int] = {BONES: 1, EMBERS: embers_for[rank]}
		assert_eq(sim.upgrades.payment(BLADES, sim.party), expected, "the swap at %d" % rank)
		assert_true(Shelves.bought(sim, BLADES), "bought at Trade Post %d" % rank)
		assert_eq(sim.party.resource(EMBERS), 100 - embers_for[rank], "the embers it took")
	assert_eq(Upgrades.SWAP_RATE, 4, "the rate with no Trade Post")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_first_four() -> void:
	# id: stat, a rank, ranks, gold base and growth, resource base and growth, opened by; then
	# the first and last ranks' gold and each resource.
	var table: Dictionary[StringName, Array] = {
		BANNER: [UpgradeDef.Stat.DAMAGE, 0.02, 50, 4000, 1.178, 1, 1.243, HOLLOW, 12251217, 42568],
		RAMPART:
		[UpgradeDef.Stat.HEALTH, 0.02, 50, 4000, 1.178, 1, 1.243, CLAYPITS, 12251217, 42568],
		TRADE: [UpgradeDef.Stat.SWAP, 1.0, 2, 60000, 10.0, 20, 5.0, CLAYPITS, 600000, 100],
		LORE: [UpgradeDef.Stat.XP, 0.04, 25, 10000, 1.3, 3, 1.39, &"old_crypt", 5428008, 8119],
	}
	for id: StringName in table:
		var row: Array = table[id]
		var def: UpgradeDef = Content.upgrade(id)
		assert_not_null(def, "%s is content" % id)
		if def == null:
			continue
		assert_eq(def.shelf, UpgradeDef.Shelf.COLONY, "%s: the Colony's" % id)
		assert_true(def.every_resource, "%s: every resource" % id)
		assert_eq(def.resource, &"", "%s: none named" % id)
		assert_eq(def.resource_from_rank, 0, "%s: from the first rank" % id)
		assert_eq(def.stat as int, row[0] as int, "%s: what it raises" % id)
		assert_almost_eq(def.per_rank, row[1] as float, 0.000001, "%s: a rank" % id)
		assert_eq(def.max_rank, row[2] as int, "%s: ranks" % id)
		assert_eq(def.base_cost, row[3] as int, "%s: gold base" % id)
		assert_almost_eq(def.cost_growth, row[4] as float, 0.000001, "%s: gold growth" % id)
		assert_eq(def.resource_base, row[5] as int, "%s: resource base" % id)
		assert_almost_eq(def.resource_growth, row[6] as float, 0.000001, "%s: its growth" % id)
		assert_eq(def.opened_by, row[7] as StringName, "%s: opened by" % id)
		assert_eq(def.cost_at(0), row[3] as int, "%s: the first rank's gold" % id)
		assert_eq(def.resource_cost_at(0), row[5] as int, "%s: and each resource" % id)
		assert_eq(def.cost_at(def.max_rank - 1), row[8] as int, "%s: the last rank's gold" % id)
		assert_eq(
			def.resource_cost_at(def.max_rank - 1), row[9] as int, "%s: and each resource" % id
		)
	assert_eq(Content.upgrade(BANNER).display_name, "War Banner", "named")
	assert_eq(Content.upgrade(RAMPART).display_name, "Rampart", "named")
	assert_eq(Content.upgrade(TRADE).display_name, "Trade Post", "named")
	assert_eq(Content.upgrade(LORE).display_name, "Deep Lore", "named")

	# War Banner adds to Sharp Blades.
	var sim := Simulation.new(SEED)
	sim.upgrades.set_rank(BLADES, 10)
	sim.upgrades.set_rank(BANNER, 5)
	assert_almost_eq(
		sim.upgrades.multiplier(UpgradeDef.Stat.DAMAGE), 1.6, 0.000001, "1 + 0.5 + 0.1"
	)

	# A rank whose four prices are met partly by swaps: 1 of each, no clay, the 4 embers for it
	# from what is spare of the embers after their own 1, then of the old bones.
	sim = _bought_out(4000, 0)
	_beat(sim, HOLLOW)
	sim.party.set_resource(GLOWCAPS, 1)
	sim.party.set_resource(BONES, 3)
	sim.party.set_resource(EMBERS, 5)
	var expected: Dictionary[StringName, int] = {GLOWCAPS: 1, BONES: 2, EMBERS: 4}
	assert_true(sim.upgrades.can_pay(BANNER, sim.party), "short 1 clay, 4 to spare elsewhere")
	assert_eq(sim.upgrades.payment(BANNER, sim.party), expected, "the embers' 3, the bones' 1")
	assert_true(Shelves.bought(sim, BANNER), "bought")
	assert_eq(sim.party.resource(GLOWCAPS), 0, "the glowcaps' price")
	assert_eq(sim.party.resource(CLAY), 0, "no clay")
	assert_eq(sim.party.resource(BONES), 1, "the bones' last one kept")
	assert_eq(sim.party.resource(EMBERS), 1, "and the embers'")
	assert_eq(sim.party.gold, 0, "the gold")
	# One short of covering it: the spare are each resource's own price and last one apart.
	sim = _bought_out(4000, 0)
	_beat(sim, HOLLOW)
	sim.party.set_resource(GLOWCAPS, 1)
	sim.party.set_resource(BONES, 3)
	sim.party.set_resource(EMBERS, 4)
	assert_false(sim.upgrades.can_pay(BANNER, sim.party), "3 spare cannot cover 4")
	assert_eq(sim.upgrades.payment(BANNER, sim.party), {} as Dictionary[StringName, int], "none")
	assert_false(Shelves.bought(sim, BANNER), "not bought")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_third_tab_at_the_camp() -> void:
	var sim: Simulation = _bought_out(3_999, 2)
	_make_hud(sim, true, Vector2i(1280, 720))
	var shop: ShopWindow = _hud.shop
	var tabs: Array[String] = [
		"Upgrades", "Buildings", "Heroes", "Pets", "Works", "Board", "Trader"
	]
	assert_eq(CampTabs.NAMES, tabs, "the tabs")
	assert_eq(shop.tab_buttons.size(), 7, "seven buttons")
	var banner: ShopRow = _shop_row(BANNER)
	var colony_rampart: ShopRow = _shop_row(RAMPART)
	var blades: ShopRow = _shop_row(BLADES)
	if banner == null or colony_rampart == null or blades == null:
		return
	# The tag on the closed window, and the goal: nothing to buy while War Banner is closed.
	sim.party.gold = 4_000
	_hud.advance(0.0)
	shop.advance(0.0)
	assert_eq(shop.badge(), 0, "nothing to buy yet")
	assert_eq(_line("Buy an upgrade"), -1, "no goal while War Banner waits")
	sim.party.gold = 3_999
	# The journal tells of the opening once.
	_beat(sim, HOLLOW)
	var slain := SimEvent.new(SimEvent.Kind.GUARDIAN_SLAIN, sim.tick, -1, -1, 5)
	_world.sim_event.emit(slain)
	var said: String = "The colony can raise a War Banner"
	# Foragers (spec 226), opened by the same guardian, is told after it.
	assert_eq(_hud.journal.sentence_of(1), said, "the journal's line")
	_world.sim_event.emit(slain)
	var told: int = 0
	for i: int in _hud.journal.count():
		told += int(_hud.journal.sentence_of(i) == said)
	assert_eq(told, 1, "told once")
	# Each upgrade's own line, as English.
	var lines: Dictionary[StringName, String] = {
		BANNER: said,
		RAMPART: "The colony can build a Rampart",
		TRADE: "The colony can open a Trade Post",
		LORE: "Deep Lore can be studied",
	}
	for id: StringName in lines:
		assert_eq(Content.upgrade(id).opened_line, lines[id], "%s's opening line" % id)
	# One gold more and it can be bought: the tag counts it.
	sim.party.gold = 4_000
	shop.advance(0.0)
	assert_eq(shop.badge(), 1, "War Banner counted")
	_beat(sim, CLAYPITS)
	sim.party.gold = 10_000_000
	sim.party.set_resource(EMBERS, 1_000)
	shop.advance(0.0)
	# Foragers and the Drill Yard (spec 226) too.
	assert_eq(shop.badge(), 5, "Rampart and Trade Post too, once the Clay Colossus falls")
	sim.upgrades.set_rank(BLADES, 0)
	shop.advance(0.0)
	assert_eq(shop.badge(), 6, "and a Camp upgrade beside them")
	sim.upgrades.set_rank(BLADES, Content.upgrade(BLADES).max_rank)
	sim.expedition.travel.guardians_beaten.erase(CLAYPITS)
	sim.party.gold = 4_000
	sim.party.set_resource(EMBERS, 2)
	# The Buildings tab.
	_ui.windows.open_window(ShopWindow.ID)
	shop.set_page(ShopWindow.Page.COLONY)
	shop.advance(0.0)
	await _frames()
	assert_true(banner.is_visible_in_tree(), "the Buildings tab shows War Banner")
	assert_false(blades.is_visible_in_tree(), "and not the Camp's")
	assert_eq(banner.buy_button.text, "4,000 + 1", "the price's words, after the coin")
	var ids: Array[StringName] = Content.resource_ids()
	assert_eq(banner.buy_button.each, ids, "then every resource, by its icon")
	assert_eq(banner.buy_button.each_drawn.size(), ids.size(), "each one drawn")
	var words: Rect2 = banner.buy_button.name_rect()
	assert_lt(words.end.x, banner.buy_button.each_drawn[0].position.x, "after the words")
	assert_true(banner.buy_button.is_visible_in_tree(), "on its button")
	assert_true(banner.buy_button.offers, "which offers")
	assert_eq(banner.modulate.a, 1.0, "an open row is not dim")
	assert_false(colony_rampart.buy_button.is_visible_in_tree(), "a closed row shows no price")
	assert_true(colony_rampart.needs_label.is_visible_in_tree(), "and says when it opens")
	assert_eq(colony_rampart.needs_label.text, "Opens when the Clay Colossus falls", "its guardian")
	assert_lt(colony_rampart.modulate.a, 1.0, "dim")
	assert_eq(_shop_row(LORE).needs_label.text, "Opens when the Bone Lord falls", "Deep Lore's")
	# Short of gold, with a swap that covers the glowcaps: only the gold is missing.
	sim.party.gold = 3_000
	sim.party.set_resource(GLOWCAPS, 0)
	sim.party.set_resource(EMBERS, 100)
	shop.advance(0.0)
	assert_eq(banner.needs_label.text, "", "not the glowcaps")
	var held: int = banner.buy_button.saved
	assert_gt(held, 0, "the gold held, on its button")
	assert_string_contains(banner.card(sim).body, "Needs 1,000 more gold.")
	sim.party.gold = 3_500
	shop.advance(0.0)
	assert_gt(banner.buy_button.saved, held, "fills as the gold comes")
	sim.party.set_resource(EMBERS, 2)
	shop.advance(0.0)
	assert_eq(banner.needs_label.text, "Needs 1 more glowcap", "uncovered: the resource")
	await _frames()
	var price: PriceButton = banner.buy_button
	var short_at: int = ids.find(GLOWCAPS)
	assert_true(price.lacking[short_at], "the button knows the glowcaps are short")
	assert_eq(price.marks_drawn.size(), 1, "and marks that one alone")
	var marked: Rect2 = price.each_drawn[short_at]
	assert_between(price.marks_drawn[0].get_center().x, marked.position.x, marked.end.x, "under it")
	assert_gt(price.marks_drawn[0].position.y, marked.end.y, "below its icon")
	for i: int in ids.size():
		var tint: Color = Color.WHITE if i == short_at else UiButton.ICON_OFF
		assert_eq(price.each_tints[i], tint, "%s: the short one whole, the rest dim" % ids[i])
	sim.party.set_resource(GLOWCAPS, 2)
	sim.party.gold = 4_000
	shop.advance(0.0)
	# The goal names the cheapest of either shelf.
	_hud.advance(0.0)
	assert_gt(_line("Buy an upgrade"), -1, "the goal, for War Banner")


# --- R5 ------------------------------------------------------------------------


func test_r5_auto_buy_takes_either_shelf() -> void:
	# Sharp Blades' next rank costs more gold than War Banner's: War Banner goes first.
	var sim: Simulation = _bought_out(10_000_000, 1_000)
	sim.upgrades.set_rank(BLADES, 25)
	assert_gt(sim.upgrades.cost(BLADES), 4000, "(Sharp Blades costs more)")
	_beat(sim, HOLLOW)
	assert_eq(sim.upgrades.cheapest_affordable(sim.party), BANNER, "the cheapest is the Colony's")
	sim.camp.set_auto_buy(true)
	step_until(sim, func() -> bool: return sim.upgrades.rank(BANNER) > 0, ticks_in(3.0))
	assert_eq(sim.upgrades.rank(BANNER), 1, "auto-buy buys it")
	assert_eq(sim.upgrades.rank(BLADES), 25, "before Sharp Blades")


# --- R6 ------------------------------------------------------------------------


func test_r6_old_saves_load() -> void:
	var sim := Simulation.new(SEED)
	var camp_parts: Array = sim.upgrades.hash_parts()
	assert_eq(camp_parts.size(), 5, "with no Colony rank, the hash holds the Camp's five")
	_beat(sim, HOLLOW)
	_beat(sim, CLAYPITS)
	sim.expedition.travel.open[CLAYPITS] = true
	sim.expedition.travel.open[&"old_crypt"] = true
	sim.upgrades.set_rank(BLADES, 4)
	var saved: Dictionary = sim.to_save()
	assert_eq(saved["version"] as int, 13, "the version stays 13")
	var ranks: Dictionary = saved["upgrades"]
	for id: StringName in [BANNER, RAMPART, TRADE, LORE]:
		ranks.erase(String(id))  # a save from before names none
	var loaded: Simulation = Simulation.from_save(_through_json(saved))
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	assert_eq(loaded.upgrades.rank(BLADES), 4, "the Camp's ranks")
	for id: StringName in [BANNER, RAMPART, TRADE, LORE]:
		assert_eq(loaded.upgrades.rank(id), 0, "%s at rank 0" % id)
	assert_true(loaded.upgrades.is_open(BANNER), "War Banner open at once")
	assert_true(loaded.upgrades.is_open(RAMPART), "and Rampart")
	assert_true(loaded.upgrades.is_open(TRADE), "and Trade Post")
	assert_false(loaded.upgrades.is_open(LORE), "Deep Lore still waits")
	assert_eq(loaded.upgrades.hash_parts(), sim.upgrades.hash_parts(), "the same hash parts")
	assert_eq(loaded.upgrades.hash_parts().size(), 5, "the Camp's five alone")
	loaded.upgrades.set_rank(BANNER, 1)
	assert_ne(loaded.upgrades.hash_parts(), sim.upgrades.hash_parts(), "a Colony rank counts")
