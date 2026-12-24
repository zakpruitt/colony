extends SidePathFixture
## Spec 226, the bench at work: three upgrades on the Colony's shelf that give the benched heroes
## a share of the XP (Drill Yard), gather more of every resource for each benched hero (Foragers)
## and keep more of the time away (Provisions).

const SEED: int = 7
const DRILL: StringName = &"drill_yard"
const FORAGERS: StringName = &"foragers"
const PROVISIONS: StringName = &"provisions"
const BANNER: StringName = &"colony_banner"
const LORE: StringName = &"deep_lore"
const BLADES: StringName = &"sharp_blades"
## Deep Lore's rank under every Drill Yard test, so the share is seen to come after it.
const LORE_RANK: int = 5
const DRILL_RANKS: Array[int] = [0, 3, 5]
const HOUR: float = 3600.0
## A fresh game's state hash on seed [constant SEED], and after two minutes of play, measured
## with dev.py sim on the code before the three upgrades.
const FRESH_HASH: int = 908131921
## Re-recorded by spec 227, whose kills by area are in the hash once there is one.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
const PLAYED_HASH: int = 1199626683

## Deleted with its backup after each test and after the last one (ColonyTest).
var _path: String = save_path()

# --- Helpers -------------------------------------------------------------------


## Puts [param count] heroes on [param sim]'s bench at level 1, full, of the classes not going
## down, in class order, their artifacts found; returns them.
static func _bench(sim: Simulation, count: int) -> Array[Hero]:
	var made: Array[Hero] = []
	var newest: int = 0
	for hero: Hero in sim.party.roster():
		newest = maxi(newest, hero.id)
	for class_id: StringName in Content.hero_class_ids():
		if made.size() >= count:
			break
		if sim.party.has_class(class_id):
			continue
		newest += 1
		var hero := Hero.new(newest, Content.hero_class(class_id))
		hero.upgrades = sim.upgrades
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		if not sim.party.artifacts.has(class_id):
			sim.party.artifacts.append(class_id)
		made.append(hero)
	return made


## The first event of [param kind] in [param events], or null.
static func _first_of(events: Array[SimEvent], kind: SimEvent.Kind) -> SimEvent:
	for event: SimEvent in events:
		if event.kind == kind:
			return event
	return null


## The amounts of XP given to hero [param hero_id] in [param events] from the first event of
## [param kind] on.
static func _xp_from(events: Array[SimEvent], kind: SimEvent.Kind, hero_id: int) -> Array[int]:
	var given: Array[int] = []
	var seen: bool = false
	for event: SimEvent in events:
		seen = seen or event.kind == kind
		if seen and event.kind == SimEvent.Kind.XP_GAINED and event.target_id == hero_id:
			given.append(event.amount)
	return given


## The amount of the first XP given after the first event of [param kind] in [param events].
static func _first_xp_from(events: Array[SimEvent], kind: SimEvent.Kind) -> int:
	var seen: bool = false
	for event: SimEvent in events:
		seen = seen or event.kind == kind
		if seen and event.kind == SimEvent.Kind.XP_GAINED:
			return event.amount
	return -1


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


## Checks what [param events] gave [param benched] from the first event of [param kind] on, the
## heroes going down having been given [param given] each at Drill Yard rank [param rank]: the
## first its share, rounded, the second (at the cap) none.
func _check_bench(
	events: Array[SimEvent],
	kind: SimEvent.Kind,
	benched: Array[Hero],
	given: int,
	rank: int,
	what: String
) -> void:
	var share: int = roundi(given * rank * 0.09)
	var expected: Array[int] = []
	if share > 0:
		expected.append(share)
	assert_eq(_xp_from(events, kind, benched[0].id), expected, "%s at rank %d" % [what, rank])
	assert_eq(benched[0].xp, share, "%s at rank %d: the benched hero's XP" % [what, rank])
	var none: Array[int] = []
	assert_eq(_xp_from(events, kind, benched[1].id), none, "%s: none at the cap" % what)
	assert_eq(benched[1].xp, Hero.xp_for_level(Hero.LEVEL_CAP), "%s: kept at the cap" % what)


## Checks that a cache's pay, as [CacheReader] reads it from [param events], counts the XP of
## the four going down alone: each was given [param given], the bench its share at Drill Yard
## rank [param rank].
func _check_cache_pay(sim: Simulation, events: Array[SimEvent], given: int, rank: int) -> void:
	var reader := CacheReader.new()
	var pay: CacheReader.Pay = null
	for event: SimEvent in events:
		pay = reader.heard(event) if pay == null else pay
	var four: int = 0
	for hero: Hero in sim.party.heroes:
		for amount: int in _xp_from(events, SimEvent.Kind.CACHE_OPENED, hero.id):
			four += amount
	assert_not_null(pay, "the cache's pay at rank %d" % rank)
	if pay != null:
		assert_eq(pay.xp, four, "a cache's XP counts the four going down at rank %d" % rank)
		assert_eq(pay.xp_each, given, "and its XP each at rank %d" % rank)
	assert_gt(four, given, "(the four were given XP: %d)" % sim.party.heroes.size())


## A simulation with Drill Yard at [param rank], Deep Lore under it, and two benched heroes, the
## second at the cap.
static func _drilled(sim: Simulation, rank: int) -> Array[Hero]:
	sim.upgrades.set_rank(LORE, LORE_RANK)
	sim.upgrades.set_rank(DRILL, rank)
	var benched: Array[Hero] = _bench(sim, 2)
	benched[1].level = Hero.LEVEL_CAP
	benched[1].xp = Hero.xp_for_level(Hero.LEVEL_CAP)
	return benched


## Every guardian beaten, every Camp and 225's Colony ranks at the top, and plenty to spend.
static func _rich(sim: Simulation) -> void:
	for area: StringName in Content.area_ids():
		sim.expedition.travel.guardians_beaten[area] = true
	for id: StringName in Content.upgrade_ids():
		if not [DRILL, FORAGERS, PROVISIONS].has(id):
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


func test_r1_three_more_stats() -> void:
	for named: String in ["BENCH_XP", "FORAGE", "AWAY"]:
		assert_has(UpgradeDef.Stat.keys(), named, "an upgrade can raise %s" % named)
	var sim := Simulation.new(SEED)
	assert_eq(sim.upgrades.bench_share(), 0.0, "no rank: the bench earns nothing")
	assert_eq(sim.upgrades.forage_bonus(4), 0.0, "no rank: no more resources")
	assert_eq(sim.upgrades.away_hours(), 8.0, "no rank: eight hours away")
	sim.upgrades.set_rank(DRILL, 3)
	sim.upgrades.set_rank(FORAGERS, 5)
	sim.upgrades.set_rank(PROVISIONS, 4)
	assert_almost_eq(sim.upgrades.bench_share(), 0.27, 0.000001, "Drill Yard 3")
	assert_almost_eq(sim.upgrades.forage_bonus(4), 0.4, 0.000001, "Foragers 5, four benched")
	assert_eq(sim.upgrades.forage_bonus(0), 0.0, "and nobody benched")
	assert_almost_eq(sim.upgrades.away_hours(), 16.0, 0.000001, "Provisions 4")
	assert_almost_eq(sim.away_cap_seconds(), 16.0 * HOUR, 0.001, "the simulation's cap")
	var stats: Dictionary[StringName, UpgradeDef.Stat] = {
		DRILL: UpgradeDef.Stat.BENCH_XP,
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


# --- R2 ------------------------------------------------------------------------


func test_r2_drill_yard() -> void:
	var def: UpgradeDef = Content.upgrade(DRILL)
	assert_not_null(def, "Drill Yard is content")
	if def == null:
		return
	assert_eq(def.shelf, UpgradeDef.Shelf.COLONY, "on the Colony's shelf")
	assert_eq(def.opened_by, &"claypits", "opened by the Clay Colossus")
	assert_eq(def.max_rank, 5, "five ranks")
	assert_almost_eq(def.per_rank, 0.09, 0.000001, "9% a rank")
	# A kill's XP.
	for rank: int in DRILL_RANKS:
		var sim := Simulation.new(SEED)
		var benched: Array[Hero] = _drilled(sim, rank)
		var events: Array[SimEvent] = _until_kind(sim, SimEvent.Kind.XP_GAINED, ticks_in(120.0))
		var given: int = _first_of(events, SimEvent.Kind.XP_GAINED).amount
		assert_ne(roundi(given * 0.27), roundi(given * 0.45), "(the kill's XP is large enough)")
		_check_bench(events, SimEvent.Kind.XP_GAINED, benched, given, rank, "a kill's")
	# A quest's.
	for rank: int in DRILL_RANKS:
		var sim: Simulation = _party_short_of(&"rune_stone")
		if sim == null:
			return
		var benched: Array[Hero] = _drilled(sim, rank)
		var events: Array[SimEvent] = _until_kind(sim, SimEvent.Kind.QUEST_DONE, ticks_in(120.0))
		var given: int = _first_of(events, SimEvent.Kind.QUEST_DONE).amount
		_check_bench(events, SimEvent.Kind.QUEST_DONE, benched, given, rank, "a quest's")
	# A cache's.
	var found: Vector2i = _find(1, false)
	for rank: int in DRILL_RANKS:
		var sim: Simulation = winding_simulation(found.x)
		raise_party(sim, QUEST_LEVEL)
		_stand_before(sim, 1, found.y, 1)
		var benched: Array[Hero] = _drilled(sim, rank)
		var events: Array[SimEvent] = _until_kind(sim, SimEvent.Kind.CACHE_OPENED, ticks_in(240.0))
		var given: int = _first_xp_from(events, SimEvent.Kind.CACHE_OPENED)
		_check_bench(events, SimEvent.Kind.CACHE_OPENED, benched, given, rank, "a cache's")
		_check_cache_pay(sim, events, given, rank)
	# A level gained on the bench pays as any: its events, its talent point.
	var learner := Simulation.new(SEED)
	learner.upgrades.set_rank(DRILL, 5)
	var hero: Hero = _bench(learner, 1)[0]
	var paying: int = 2
	while (
		not TalentRules.level_pays(hero.def(), paying) or hero.def().microskill_levels.has(paying)
	):
		paying += 1
	hero.level = paying - 1
	hero.xp = Hero.xp_for_level(paying) - 1
	var points: int = hero.talent_points()
	var learned: Array[SimEvent] = _until_kind(learner, SimEvent.Kind.XP_GAINED, ticks_in(120.0))
	var told: Array[String] = []
	var kinds: Array[SimEvent.Kind] = [
		SimEvent.Kind.XP_GAINED,
		SimEvent.Kind.LEVEL_UP,
		SimEvent.Kind.TALENT_POINT_GAINED,
		SimEvent.Kind.MICROSKILL_LEARNED,
	]
	for event: SimEvent in learned:
		var about: bool = event.target_id == hero.id or event.source_id == hero.id
		if about and kinds.has(event.kind):
			told.append("%s %d" % [SimEvent.Kind.keys()[event.kind], event.amount])
	assert_eq(hero.level, paying, "it reached level %d" % paying)
	assert_eq(told.size(), 3, "three events: %s" % [told])
	if told.size() == 3:
		assert_true(told[0].begins_with("XP_GAINED"), "the XP: %s" % [told])
		assert_eq(told[1], "LEVEL_UP %d" % paying, "the level")
		assert_eq(told[2], "TALENT_POINT_GAINED %d" % paying, "the talent point")
	assert_eq(hero.talent_points(), points + 1, "a point to spend")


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
	for benched: int in [0, 1, 4]:
		for rank: int in [0, 5, 10]:
			var sim := Simulation.new(SEED)
			_bench(sim, benched)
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
	_bench(saving, 1)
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
		DRILL: ["Drill Yard", 15000, 1.9, 5, 1.5],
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
		BANNER, &"colony_rampart", &"trade_post", LORE, FORAGERS, DRILL, PROVISIONS
	]
	assert_eq(colony, expected, "the Colony's shelf in order")
	# On the Colony tab, seven rows, each with its number key.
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
## of the button bar; it scrolls to its seventh row, and keys 6 and 7 buy the sixth and seventh.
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
	assert_true(seen.encloses(last.get_global_rect()), "%s: scrolled to the seventh" % what)
	for key: Key in [KEY_6, KEY_7]:
		var id: StringName = DRILL if key == KEY_6 else PROVISIONS
		press(key)
		sim.step()
		assert_eq(sim.upgrades.rank(id), 1, "%s: key %s buys %s" % [what, key - KEY_0, id])


# --- R6 ------------------------------------------------------------------------


func test_r6_said_on_screen() -> void:
	var sim := Simulation.new(SEED)
	_rich(sim)
	sim.upgrades.set_rank(DRILL, 3)
	sim.upgrades.set_rank(FORAGERS, 4)
	sim.upgrades.set_rank(PROVISIONS, 3)
	_make_hud(sim, true, Vector2i(1280, 720))
	_ui.windows.open_window(ShopWindow.ID)
	_hud.shop.set_page(ShopWindow.Page.COLONY)
	_hud.shop.advance(0.0)
	var drill: ShopRow = Shelves.row_of(_hud.shop, DRILL)
	var foragers: ShopRow = Shelves.row_of(_hud.shop, FORAGERS)
	var provisions: ShopRow = Shelves.row_of(_hud.shop, PROVISIONS)
	assert_true(drill != null and foragers != null and provisions != null, "their rows")
	if drill == null or foragers == null or provisions == null:
		return
	assert_eq(drill.gives_label.text, "Benched heroes earn 27% of XP", "Drill Yard's line")
	assert_eq(foragers.gives_label.text, "Nobody benched", "Foragers' with nobody benched")
	assert_eq(provisions.gives_label.text, "Away time kept: 14 hours", "Provisions'")
	for row: ShopRow in [drill, foragers, provisions]:
		assert_true(row.gives_label.is_visible_in_tree(), "%s's line shows" % row.id)
		assert_false(row.now_label.visible, "%s: the line alone" % row.id)
		assert_false(row.next_label.visible, "%s: no next" % row.id)
	var benched: Array[Hero] = _bench(sim, 1)
	_hud.shop.advance(0.0)
	assert_eq(foragers.gives_label.text, "1 benched hero: +8% resources", "one benched")
	benched.append_array(_bench(sim, 3))
	_hud.shop.advance(0.0)
	assert_eq(foragers.gives_label.text, "4 benched heroes: +32% resources", "four benched")
	sim.upgrades.set_rank(DRILL, 5)
	_hud.shop.advance(0.0)
	assert_eq(drill.gives_label.text, "Benched heroes earn 45% of XP", "a rank rewords it")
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
	# The journal: a line a level for a benched hero, never two a real minute.
	var journal: Journal = _hud.journal
	var called: String = benched[0].def().display_name
	var fielded: Hero = sim.party.heroes[0]
	var minute: int = GamePace.ticks_in(60.0)
	var at: int = sim.tick + 10
	var told: Array[Array] = [
		[at, benched[0].id, 5],
		[at, benched[0].id, 6],
		[at + minute - 1, benched[0].id, 7],
		[at, fielded.id, 30],
		[at, fielded.id, 31],
		[at + minute, benched[0].id, 8],
		[at + minute, benched[1].id, 2],
	]
	var before: int = journal.count()
	for each: Array in told:
		var level_up := SimEvent.new(
			SimEvent.Kind.LEVEL_UP, each[0] as int, -1, each[1] as int, each[2] as int
		)
		_world.sim_event.emit(level_up)
	var point := SimEvent.new(SimEvent.Kind.TALENT_POINT_GAINED, at + minute, benched[0].id, -1, 8)
	_world.sim_event.emit(point)
	var lines: Array[String] = []
	for i: int in range(journal.count() - before - 1, -1, -1):
		lines.append(journal.sentence_of(i))
	var expected: Array[String] = [
		"%s reached level 5" % called,
		"%s reached level 30" % fielded.def().display_name,
		"%s reached level 31" % fielded.def().display_name,
		"%s reached level 8" % called,
		"%s reached level 2" % benched[1].def().display_name,
	]
	assert_eq(lines, expected, "one line a benched hero a real minute; the four as ever")


func test_r6_a_short_line_that_fits() -> void:
	var room: float = ShopRow.text_column(ShopRow.EACH_BUTTON_WIDE).size.x
	# The dearest rank of the Colony's shelf: its gold and each resource, all short.
	var each: int = 0
	var gold: int = 0
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		if def.every_resource:
			each = maxi(each, def.resource_cost_at(def.max_rank - 1))
			gold = maxi(gold, def.cost_at(def.max_rank - 1))
	var ids: Array[StringName] = Content.resource_ids()
	# Every choice of resources short, alike or not, the rest paying for them at three for one.
	for chosen: int in range(1, 1 << ids.size()):
		for alike: bool in [true, false]:
			var party := Party.new()
			var paid: Dictionary[StringName, int] = {}
			var short: int = 0
			for i: int in ids.size():
				if chosen & (1 << i):
					party.set_resource(ids[i], 0 if alike or short == 0 else 1)
					short += 1
				else:
					party.set_resource(ids[i], each * 10)
			for i: int in ids.size():
				if not chosen & (1 << i):
					paid[ids[i]] = each + each * short * 3
			var needs: String = ShopRow.needs_of_each(party, gold, each)
			assert_eq(ShopRow.fit_needs(needs, room), needs, "'%s' fits" % needs)
			if not paid.is_empty():
				var swap: String = ShopRow.swap_of_each(party, each, paid)
				assert_eq(ShopRow.fit_needs(swap, room), swap, "'%s' fits" % swap)
	# On a row: the line counts what is short, the tip says each.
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
	assert_eq(row.needs_label.text, "Needs up to %d of four resources" % cost, "the line")
	var tip: String = row.tip_text(sim)
	for i: int in ids.size():
		var short: int = cost - held[i]
		var named: String = "%d more %s" % [short, ResourceIcon.named(ids[i], short)]
		assert_string_contains(tip, named, "the tip names each")
	for i: int in ids.size():
		sim.party.set_resource(ids[i], 1)
	_hud.shop.advance(0.0)
	assert_eq(row.needs_label.text, "Needs %d more of four resources" % (cost - 1), "all alike")
	sim.party.set_resource(ids[0], cost)
	sim.party.set_resource(ids[1], cost)
	sim.party.set_resource(ids[2], cost)
	_hud.shop.advance(0.0)
	var one: String = "Needs %d more %s" % [cost - 1, ResourceIcon.plural(ids[3])]
	assert_eq(row.needs_label.text, one, "one short is named")


func test_r6_a_rise_told_at_its_top_and_heard_by_none() -> void:
	var sim := Simulation.new(SEED)
	sim.upgrades.set_rank(DRILL, 5)
	_make_hud(sim, true, Vector2i(1280, 720))
	var sound := SoundPlayer.new()
	add_child_autofree(sound)
	sound.set_process(false)
	sound.setup(_world, _fx, sim, null)
	var hero: Hero = _bench(sim, 1)[0]
	sim.expedition.drain_events()
	var journal: Journal = _hud.journal
	var before: int = journal.count()
	sim.expedition.bench.teach(Hero.xp_for_level(6))
	assert_gt(hero.level, 3, "(one reward raised it several levels)")
	for event: SimEvent in sim.expedition.drain_events():
		_world.sim_event.emit(event)
	assert_eq(journal.count() - before, 1, "one line")
	var line: String = "%s reached level %d" % [hero.def().display_name, hero.level]
	assert_eq(journal.sentence_of(0), line, "at the level reached")
	assert_false(sound.drain_started().has(&"level_up"), "a benched hero's level is not heard")
	sound._process(0.2)
	var fielded: Hero = sim.party.heroes[0]
	var level_up := SimEvent.new(SimEvent.Kind.LEVEL_UP, sim.tick, -1, fielded.id, 2)
	_world.sim_event.emit(level_up)
	assert_true(sound.drain_started().has(&"level_up"), "one going down is heard")


# --- R7 ------------------------------------------------------------------------


func test_r7_auto_buy_and_old_saves() -> void:
	var sim := Simulation.new(SEED)
	_rich(sim)
	assert_eq(sim.upgrades.cheapest_affordable(sim.party), FORAGERS, "Foragers the cheapest")
	sim.camp.set_auto_buy(true)
	var all_three: Callable = func() -> bool:
		return (
			sim.upgrades.rank(FORAGERS) > 0
			and sim.upgrades.rank(DRILL) > 0
			and sim.upgrades.rank(PROVISIONS) > 0
		)
	assert_true(step_until(sim, all_three, ticks_in(120.0)), "auto-buy buys all three")
	# A save from before: none of the three, no kept fractions.
	var old := Simulation.new(SEED)
	old.upgrades.set_rank(BLADES, 4)
	old.upgrades.set_rank(BANNER, 1)
	var saved: Dictionary = old.to_save()
	assert_eq(saved["version"] as int, 13, "the version stays 13")
	var ranks: Dictionary = saved["upgrades"]
	for id: StringName in [DRILL, FORAGERS, PROVISIONS]:
		ranks.erase(String(id))
	var with_key: Dictionary = _through_json(saved)
	saved.erase("forage_kept")
	var loaded: Simulation = Simulation.from_save(_through_json(saved))
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	for id: StringName in [DRILL, FORAGERS, PROVISIONS]:
		assert_eq(loaded.upgrades.rank(id), 0, "%s at rank 0" % id)
	assert_eq(Simulation.from_save(with_key).state_hash(), loaded.state_hash(), "no fraction kept")
	# The whole hash of a fresh game, and of one played two minutes, as before the three.
	var fresh := Simulation.new(SEED)
	assert_eq(fresh.expedition.bench.hash_parts(), [], "the bench hashes nothing at rank 0")
	assert_eq(fresh.state_hash(), FRESH_HASH, "a fresh game's hash, as before")
	for i: int in ticks_in(120.0):
		fresh.step()
	assert_eq(fresh.state_hash(), PLAYED_HASH, "two minutes on, as before")
	# The hash as 225 made it while the three are at rank 0: the Camp's five, then the Colony's
	# four.
	var parts: Array = loaded.upgrades.hash_parts()
	assert_eq(parts.size(), 6, "the Camp's five and the Colony's part")
	if parts.size() == 6:
		assert_eq(parts[5] as Array, ["colony", [1, 0, 0, 0]], "the Colony's four, as before")
	loaded.upgrades.set_rank(FORAGERS, 1)
	assert_ne(loaded.upgrades.hash_parts(), parts, "a rank of the three counts")
