extends HudFixture
## Spec 226, the bench at work: two upgrades on the Colony's shelf that gather more of every
## resource for each benched hero (Foragers) and keep more of the time away (Provisions). Its third
## went with spec 398: a benched hero keeps up with the four of itself.

const SEED: int = 7
const FORAGERS: StringName = &"foragers"
const PROVISIONS: StringName = &"provisions"
const BANNER: StringName = &"colony_banner"
const LORE: StringName = &"deep_lore"
const BLADES: StringName = &"sharp_blades"
const HOUR: float = 3600.0

## Deleted with its backup after each test and after the last one (ColonyTest).
var _path: String = save_path()

# --- Helpers -------------------------------------------------------------------


## Every guardian beaten, every Camp and 225's Colony ranks at the top, and plenty to spend.
static func _rich(sim: Simulation) -> void:
	for area: StringName in Content.area_ids():
		sim.expedition.travel.guardians_beaten[area] = true
	for id: StringName in Content.upgrade_ids():
		if not [FORAGERS, PROVISIONS].has(id):
			sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	sim.party.gold = 100_000_000
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 100_000)


## A Main loading a save of [param sim], stamped now, after [param away] seconds away.
func _main_after(sim: Simulation, away: float) -> Main:
	var data: Dictionary = sim.to_save()
	data[Main.SAVED_AT_KEY] = Time.get_unix_time_from_system()
	assert_true(SaveStore.new(_path).write(data), "the test's save was written")
	var main: Main = make_main()
	main.save_store = SaveStore.new(_path)
	main.away_seconds_override = away
	add_child_autofree(main)
	return main


# --- R1 ------------------------------------------------------------------------


func test_r1_two_more_stats() -> void:
	for named: String in ["FORAGE", "AWAY"]:
		assert_has(UpgradeDef.Stat.keys(), named, "an upgrade can raise %s" % named)
	var sim := Simulation.new(SEED)
	assert_eq(sim.upgrades.forage_bonus(4), 0.0, "no rank: no more resources")
	assert_eq(sim.upgrades.away_hours(), 8.0, "no rank: eight hours away")
	sim.upgrades.set_rank(FORAGERS, 5)
	sim.upgrades.set_rank(PROVISIONS, 4)
	assert_almost_eq(sim.upgrades.forage_bonus(4), 0.4, 0.000001, "Foragers 5, four benched")
	assert_eq(sim.upgrades.forage_bonus(0), 0.0, "and nobody benched")
	assert_almost_eq(sim.upgrades.away_hours(), 16.0, 0.000001, "Provisions 4")
	assert_almost_eq(sim.away_cap_seconds(), 16.0 * HOUR, 0.001, "the simulation's cap")
	var stats: Dictionary[StringName, UpgradeDef.Stat] = {
		FORAGERS: UpgradeDef.Stat.FORAGE,
		PROVISIONS: UpgradeDef.Stat.AWAY,
	}
	for id: StringName in stats:
		var def: UpgradeDef = Content.upgrade(id)
		assert_not_null(def, "%s is content" % id)
		if def != null:
			assert_eq(def.stat, stats[id], "%s raises its stat" % id)
			var factor: float = 1.0 + def.per_rank * sim.upgrades.rank(id)
			assert_almost_eq(sim.upgrades.multiplier(def.stat), factor, 0.000001, "read as any")


# --- R3 ------------------------------------------------------------------------


func test_r3_foragers() -> void:
	var def: UpgradeDef = Content.upgrade(FORAGERS)
	assert_not_null(def, "Foragers is content")
	if def == null:
		return
	assert_eq(def.shelf, UpgradeDef.Shelf.COLONY, "on the Colony's shelf")
	assert_eq(def.opened_by, &"mossy_hollow", "opened by the Slime King")
	assert_eq(def.max_rank, 10, "ten ranks")
	assert_almost_eq(def.per_rank, 0.02, 0.000001, "2% a rank")
	var drop: int = ResourceDrops.amount_at(MonsterDef.Size.LARGE, 1)
	for benched: int in [0, 1, 3]:
		for rank: int in [0, 5, 10]:
			var sim := Simulation.new(SEED)
			bench_others(sim, benched)
			sim.upgrades.set_rank(FORAGERS, rank)
			var resource: StringName = Content.area(sim.expedition.place).resource
			var percent: int = rank * 2 * benched
			var what: String = "%d benched, rank %d" % [benched, rank]
			var wrong: String = ""
			for n: int in range(1, 51):
				ResourceDrops.on_quest(sim.expedition, -1, 1)
				var expected: int = n * drop * (100 + percent) / 100
				if wrong.is_empty() and sim.party.resource(resource) != expected:
					wrong = "drop %d: %d, not %d" % [n, sim.party.resource(resource), expected]
			assert_eq(wrong, "", "%s: the fraction is kept to the next" % what)
			var held: int = sim.party.resource(resource)
			assert_eq(held, 50 * drop * (100 + percent) / 100, "%s: the total exact" % what)
			var told: int = 0
			for event: SimEvent in sim.expedition.drain_events():
				if event.kind == SimEvent.Kind.RESOURCE_GAINED:
					told += event.amount
			assert_eq(told, held, "%s: the events tell it" % what)
	# The kept fraction is saved and loaded: four drops of 2.2 are 8 with 0.8 kept, so a fifth
	# makes 11, where 0.8 lost would make 10.
	var saving := Simulation.new(SEED)
	bench_others(saving, 1)
	saving.upgrades.set_rank(FORAGERS, 5)
	var gathered: StringName = Content.area(saving.expedition.place).resource
	for n: int in 4:
		ResourceDrops.on_quest(saving.expedition, -1, 1)
	assert_eq(saving.party.resource(gathered), 8, "four drops")
	var saved: Dictionary = _through_json(saving.to_save())
	var loaded: Simulation = Simulation.from_save(saved)
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	ResourceDrops.on_quest(loaded.expedition, -1, 1)
	assert_eq(loaded.party.resource(gathered), 11, "the fraction came through the save")
	# In the hash: the same save without its fraction hashes otherwise.
	var without: Dictionary = saved.duplicate(true)
	without.erase("forage_kept")
	var kept: Simulation = Simulation.from_save(saved)
	var lost: Simulation = Simulation.from_save(without)
	assert_ne(kept.state_hash(), lost.state_hash(), "a kept fraction is in the hash")
	assert_true(saved.has("forage_kept"), "saved under its key")


# --- R4 ------------------------------------------------------------------------


func test_r4_provisions() -> void:
	var def: UpgradeDef = Content.upgrade(PROVISIONS)
	assert_not_null(def, "Provisions is content")
	if def == null:
		return
	assert_eq(def.shelf, UpgradeDef.Shelf.COLONY, "on the Colony's shelf")
	assert_eq(def.opened_by, &"old_crypt", "opened by the Bone Lord")
	assert_eq(def.max_rank, 8, "eight ranks")
	assert_almost_eq(def.per_rank, 2.0, 0.000001, "two hours a rank")
	var hours: Dictionary[int, int] = {0: 8, 4: 16, 8: 24}
	for rank: int in hours:
		var sim := Simulation.new(Main.SIMULATION_SEED)
		sim.upgrades.set_rank(PROVISIONS, rank)
		var cap: float = hours[rank] * HOUR
		assert_eq(sim.away_cap_seconds(), cap, "rank %d: %d hours" % [rank, hours[rank]])
		var stamp: Dictionary = {Main.SAVED_AT_KEY: 1000.0}
		var clamped: float = Main.time_away(stamp, 1000.0 + 100.0 * HOUR, sim.away_cap_seconds())
		assert_eq(clamped, cap, "rank %d: Main's clamp" % rank)
		var main: Main = _main_after(sim, 100.0 * HOUR)
		assert_not_null(main.replay, "rank %d: a long absence is played back" % rank)
		if main.replay == null:
			continue
		assert_eq(main.replay.total_ticks, GamePace.ticks_in(cap), "rank %d: its ticks" % rank)
		var rows: Array[AwayStory.Row] = AwayStory.rows(main.replay.report, main.simulation.party)
		assert_eq(rows[0].text(), "Away %dh 0m" % hours[rank], "rank %d: the report says" % rank)
		main.replay = null  # not played here: its length is what is asked
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_their_prices() -> void:
	# id: name, gold base and growth, resource base and growth.
	var table: Dictionary[StringName, Array] = {
		FORAGERS: ["Foragers", 8000, 1.45, 3, 1.3],
		PROVISIONS: ["Provisions", 25000, 1.7, 6, 1.4],
	}
	for id: StringName in table:
		var row: Array = table[id]
		var def: UpgradeDef = Content.upgrade(id)
		assert_not_null(def, "%s is content" % id)
		if def == null:
			continue
		assert_eq(def.display_name, row[0] as String, "%s: named" % id)
		assert_true(def.every_resource, "%s: every resource" % id)
		assert_eq(def.resource_from_rank, 0, "%s: from the first rank" % id)
		assert_eq(def.base_cost, row[1] as int, "%s: gold base" % id)
		assert_almost_eq(def.cost_growth, row[2] as float, 0.000001, "%s: gold growth" % id)
		assert_eq(def.resource_base, row[3] as int, "%s: resource base" % id)
		assert_almost_eq(def.resource_growth, row[4] as float, 0.000001, "%s: its growth" % id)
		assert_eq(def.cost_at(1), roundi(def.base_cost * def.cost_growth), "%s: rank 2" % id)
		assert_false(def.opened_line.is_empty(), "%s: a line as it opens" % id)
		assert_true(UiIcon.has_picture(id), "%s: a picture" % id)
		assert_eq(def.validate(), PackedStringArray(), "%s: valid" % id)
	# After 225's four, in the table's order.
	var colony: Array[StringName] = []
	for id: StringName in Content.upgrade_ids():
		if Content.upgrade(id).shelf == UpgradeDef.Shelf.COLONY:
			colony.append(id)
	var expected: Array[StringName] = [
		BANNER, &"colony_rampart", &"trade_post", LORE, FORAGERS, PROVISIONS
	]
	assert_eq(colony, expected, "the Colony's shelf in order")
	# On the Colony tab, six rows, each with its number key.
	var sim := Simulation.new(SEED)
	_make_hud(sim, true, Vector2i(960, 540))
	_ui.windows.open_window(ShopWindow.ID)
	_hud.shop.set_page(ShopWindow.Page.COLONY)
	_hud.shop.advance(0.0)
	await _frames()
	for i: int in expected.size():
		var row: ShopRow = Shelves.row_of(_hud.shop, expected[i])
		assert_not_null(row, "a row for %s" % expected[i])
		if row == null:
			return
		assert_true(row.is_visible_in_tree(), "%s on the Colony tab" % expected[i])
		assert_eq(row.key_label.text, str(i + 1), "%s: its key" % expected[i])


func test_r5_the_colony_tab_clear_of_the_bar_at_960x540() -> void:
	await _check_camp_clear(Vector2i(960, 540))


func test_r5_the_colony_tab_clear_of_the_bar_at_1280x720() -> void:
	await _check_camp_clear(Vector2i(1280, 720))


## The Camp window at [param room] on its Colony tab is the size it is on its Upgrades tab, clear
## of the button bar; its last row can be seen whole, and keys 5 and 6 buy the fifth and sixth.
func _check_camp_clear(room: Vector2i) -> void:
	var sim := Simulation.new(SEED)
	_rich(sim)
	_make_hud(sim, true, room)
	_ui.windows.open_window(ShopWindow.ID)
	var shop: ShopWindow = _hud.shop
	var holder: UiWindow = shop.window()
	var what: String = "%dx%d" % [room.x, room.y]
	await _frames()
	var upgrades: Rect2 = holder.get_global_rect()
	shop.set_page(ShopWindow.Page.COLONY)
	await _frames()
	var colony: Rect2 = holder.get_global_rect()
	var bar: Rect2 = _ui.bar.rect_in(_ui.room())
	assert_lte(colony.end.y, bar.position.y - HudFrame.FRAME_GAP, "%s: clear of the bar" % what)
	assert_eq(colony.size.y, upgrades.size.y, "%s: as tall as on the Upgrades tab" % what)
	var wide: float = upgrades.size.x + ShopWindow.SCROLL_ROOM
	assert_between(colony.size.x, upgrades.size.x, wide, "%s: its scroll bar beside" % what)
	var scroll: ScrollContainer = shop.find_child("ColonyScroll", true, false) as ScrollContainer
	assert_not_null(scroll, "%s: the Colony tab scrolls" % what)
	if scroll == null:
		return
	var last: ShopRow = Shelves.row_of(shop, PROVISIONS)
	scroll.ensure_control_visible(last)
	await _frames()
	var seen: Rect2 = scroll.get_global_rect()
	assert_true(seen.encloses(last.get_global_rect()), "%s: the sixth in sight" % what)
	for key: Key in [KEY_5, KEY_6]:
		var id: StringName = FORAGERS if key == KEY_5 else PROVISIONS
		press(key)
		sim.step()
		assert_eq(sim.upgrades.rank(id), 1, "%s: key %s buys %s" % [what, key - KEY_0, id])


# --- R6 ------------------------------------------------------------------------


func test_r6_said_on_screen() -> void:
	var sim := Simulation.new(SEED)
	_rich(sim)
	sim.upgrades.set_rank(FORAGERS, 4)
	sim.upgrades.set_rank(PROVISIONS, 3)
	_make_hud(sim, true, Vector2i(1280, 720))
	_ui.windows.open_window(ShopWindow.ID)
	_hud.shop.set_page(ShopWindow.Page.COLONY)
	_hud.shop.advance(0.0)
	var foragers: ShopRow = Shelves.row_of(_hud.shop, FORAGERS)
	var provisions: ShopRow = Shelves.row_of(_hud.shop, PROVISIONS)
	assert_true(foragers != null and provisions != null, "their rows")
	if foragers == null or provisions == null:
		return
	assert_eq(foragers.gives_label.text, "Nobody benched", "Foragers' with nobody benched")
	assert_eq(provisions.gives_label.text, "Away time kept", "Provisions'")
	assert_eq(provisions.now_label.text, "14 h", "and its hours")
	for row: ShopRow in [foragers, provisions]:
		assert_true(row.gives_label.is_visible_in_tree(), "%s's line shows" % row.id)
		assert_eq(row.now_label.visible, row != foragers, "%s: its number" % row.id)
		assert_eq(row.next_label.visible, row != foragers, "%s: and the next" % row.id)
	var benched: Array[Hero] = bench_others(sim, 1)
	_hud.shop.advance(0.0)
	assert_eq(foragers.gives_label.text, "1 benched: resources", "one benched")
	assert_eq(foragers.now_label.text, "+8%", "and what it gathers")
	benched.append_array(bench_others(sim, 2))
	_hud.shop.advance(0.0)
	assert_eq(foragers.gives_label.text, "3 benched: resources", "three benched")
	assert_eq(foragers.now_label.text, "+24%", "and what they gather")
	sim.upgrades.set_rank(PROVISIONS, 4)
	_hud.shop.advance(0.0)
	assert_eq(provisions.now_label.text, "16 h", "a rank rewords it")
	# The Heroes tab shows a benched hero's level rising.
	_hud.shop.set_page(ShopWindow.Page.HEROES)
	_hud.shop.advance(0.0)
	var card: RosterCard = null
	for each: RosterCard in _hud.shop.heroes.bench_cards:
		if each.hero_id == benched[0].id:
			card = each
	assert_not_null(card, "the benched hero's card")
	if card != null:
		assert_eq(card.level_label.text, "Level 1", "at first")
		benched[0].gain_xp(Hero.xp_for_level(4))
		_hud.shop.advance(0.0)
		assert_eq(card.level_label.text, "Level 4", "risen")


func test_r6_what_is_short_is_told() -> void:
	var ids: Array[StringName] = Content.resource_ids()
	# The price says what is held of each, the tip what is short of each.
	var sim := Simulation.new(SEED)
	_rich(sim)
	sim.party.gold = 0
	var held: Array[int] = [2, 1, 0, 0]
	for i: int in ids.size():
		sim.party.set_resource(ids[i], held[i])
	_make_hud(sim, true, Vector2i(960, 540))
	_ui.windows.open_window(ShopWindow.ID)
	_hud.shop.set_page(ShopWindow.Page.COLONY)
	_hud.shop.advance(0.0)
	var row: ShopRow = Shelves.row_of(_hud.shop, FORAGERS)
	var cost: int = sim.upgrades.resource_cost(FORAGERS)
	for i: int in ids.size():
		var words: String = "%d/%d" % [held[i], cost]
		assert_eq(row.buy_button.parts[i].words, words, "%s: held of asked" % ids[i])
	var tip: String = row.tip_text(sim)
	for i: int in ids.size():
		var short: int = cost - held[i]
		var named: String = "%d more %s" % [short, ResourceIcon.named(ids[i], short)]
		assert_string_contains(tip, named, "the tip names each")
	sim.party.set_resource(ids[0], cost)
	sim.party.set_resource(ids[1], cost)
	sim.party.set_resource(ids[2], cost)
	_hud.shop.advance(0.0)
	var one: String = "Needs %d more %s and" % [cost, ResourceIcon.plural(ids[3])]
	assert_string_contains(row.tip_text(sim), one, "one short is named")


# --- R7 ------------------------------------------------------------------------


func test_r7_auto_buy_and_old_saves() -> void:
	var sim := Simulation.new(SEED)
	_rich(sim)
	assert_eq(sim.upgrades.cheapest_affordable(sim.party), FORAGERS, "Foragers the cheapest")
	sim.camp.set_auto_buy(true)
	var both: Callable = func() -> bool:
		return sim.upgrades.rank(FORAGERS) > 0 and sim.upgrades.rank(PROVISIONS) > 0
	assert_true(step_until(sim, both, ticks_in(120.0)), "auto-buy buys both")
	# A save from before: neither of the two, no kept fractions.
	var old := Simulation.new(SEED)
	old.upgrades.set_rank(BLADES, 4)
	old.upgrades.set_rank(BANNER, 1)
	var saved: Dictionary = old.to_save()
	assert_eq(saved["version"] as int, Simulation.SAVE_VERSION, "the save's version")
	var ranks: Dictionary = saved["upgrades"]
	for id: StringName in [FORAGERS, PROVISIONS]:
		ranks.erase(String(id))
	var with_key: Dictionary = _through_json(saved)
	saved.erase("forage_kept")
	var loaded: Simulation = Simulation.from_save(_through_json(saved))
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	for id: StringName in [FORAGERS, PROVISIONS]:
		assert_eq(loaded.upgrades.rank(id), 0, "%s at rank 0" % id)
	assert_eq(Simulation.from_save(with_key).state_hash(), loaded.state_hash(), "no fraction kept")
	var fresh := Simulation.new(SEED)
	assert_eq(fresh.expedition.bench.hash_parts(), [], "the bench hashes nothing at rank 0")
	# The hash as 225 made it while the two are at rank 0: the Camp's five, then the Colony's four.
	var parts: Array = loaded.upgrades.hash_parts()
	assert_eq(parts.size(), 6, "the Camp's five and the Colony's part")
	if parts.size() == 6:
		assert_eq(parts[5] as Array, ["colony", [1, 0, 0, 0]], "the Colony's four, as before")
	loaded.upgrades.set_rank(FORAGERS, 1)
	assert_ne(loaded.upgrades.hash_parts(), parts, "a rank of the two counts")
