extends HudFixture
## Acceptance tests for specs/386-words-that-lead-where-they-say/spec.md, R1 to R4. R5 is shown by
## the tests of specs 039, 041, 042, 095, 225, 317, 322, 342 and 367.

const SEED: int = 386
const GUARDIAN_STAGE: int = 5
const RICH: int = 1_000_000_000
const BUY: String = "Buy an upgrade"
## The Colony's shelf's first building, the cheapest thing left once the Camp's shelf is sold out.
const BUILDING: StringName = &"colony_banner"


func before_each() -> void:
	super()
	_make_hud(Simulation.new(SEED))


# --- Helpers -------------------------------------------------------------------


## A game whose cheapest upgrade is one of the Camp's shelf, or with [param sold_out] of the
## Colony's, and the gold for it.
func _one_to_buy(sold_out: bool) -> void:
	if sold_out:
		for id: StringName in Shelves.camp_ids():
			_sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
		for area: StringName in Content.area_ids():
			_sim.expedition.travel.guardians_beaten[area] = true
		for id: StringName in Content.resource_ids():
			_sim.party.set_resource(id, 100_000)
	_sim.party.gold = RICH
	_frame()


## True, or a failed test, as the Camp is open on the shelf of the cheapest upgrade with its row
## in view; the Camp is closed after.
func _opened_at_it(what: String) -> void:
	var shop: ShopWindow = _hud.shop
	var id: StringName = Goals.cheapest_upgrade(_sim)
	var on_colony: bool = Content.upgrade(id).shelf == UpgradeDef.Shelf.COLONY
	assert_true(shop.is_open(), "%s: the Camp is open" % what)
	assert_eq(
		shop.page(),
		ShopWindow.Page.COLONY if on_colony else ShopWindow.Page.UPGRADES,
		"%s: on the tab that sells %s" % [what, id]
	)
	for i: int in 3:
		_hud.advance(STEP)
		await wait_process_frames(2)
	var scroll: ScrollContainer = shop.colony_scroll if on_colony else shop.upgrades_scroll
	var row: ShopRow = Shelves.row_of(shop, id)
	assert_true(row.is_visible_in_tree(), "%s: %s shows" % [what, id])
	assert_true(
		scroll.get_global_rect().grow(1.0).encloses(row.get_global_rect()),
		"%s: %s in view, %s in %s" % [what, id, row.get_global_rect(), scroll.get_global_rect()]
	)
	shop.close()
	_hud.advance(STEP)


## Tells the tally of a cache in the party's area that paid [param gold], [param xp] to each of
## two heroes and [param clay].
func _cache_paid(gold: int, xp: int, clay: int) -> void:
	var kinds: Array[SimEvent] = [SimEvent.new(SimEvent.Kind.CACHE_OPENED, _sim.tick, 1, 0)]
	kinds.append(SimEvent.new(SimEvent.Kind.GOLD_GAINED, _sim.tick, -1, -1, gold))
	for hero: int in 2 if xp > 0 else 0:
		kinds.append(SimEvent.new(SimEvent.Kind.XP_GAINED, _sim.tick, hero, -1, xp))
	var place: int = Content.resource_ids().find(&"clay")
	kinds.append(SimEvent.new(SimEvent.Kind.RESOURCE_GAINED, _sim.tick, -1, place, clay))
	for event: SimEvent in kinds:
		_hud.tally.tally.observe(event)


## A quest done that pays [param amount], as the replay hears of it.
static func _done(quest: StringName, amount: int) -> SimEvent:
	var place: int = Content.quest_ids().find(quest)
	return SimEvent.new(SimEvent.Kind.QUEST_DONE, 0, 1, place, amount)


## The best find of a time away in which a party at level [param level], but for its first hero at
## [param first], did a Rune Stone, by its quest's id; &"" for none.
func _best_of(level: int, first: int) -> StringName:
	var away := Simulation.new(SEED)
	for hero: Hero in away.party.heroes:
		set_level_keeping_health(hero, first if hero == away.party.heroes[0] else level)
	var replay := AwayReplay.new(away, 1.0)
	replay._count_quest(_done(&"rune_stone", 900))
	assert_eq(replay.report.quests_done, 1, "it is counted all the same")
	var best: int = replay.report.best_find.x
	return Content.quest_ids()[best] if best >= 0 else &""


func _next_words() -> String:
	return _hud.countdown.next_text


# --- R1 ------------------------------------------------------------------------


func test_r1_the_goal_opens_the_camp_at_the_upgrade() -> void:
	for sold_out: bool in [false, true]:
		_one_to_buy(sold_out)
		var what: String = "the Colony's" if sold_out else "the Camp's"
		if sold_out:
			assert_eq(Goals.cheapest_upgrade(_sim), BUILDING, "setup: %s" % what)
		var line: int = _line(BUY)
		assert_gt(line, -1, "setup: %s: %s" % [what, _hud.goals.lines()])
		var price: int = _sim.upgrades.cost(Goals.cheapest_upgrade(_sim))
		assert_eq(
			_hud.goals.detail(line),
			"%s gold" % UiFormat.group_thousands(price),
			"%s: the price the goal names" % what
		)
		_hud.shop.set_page(ShopWindow.Page.HEROES)
		_hud.goals.press(line)
		await _opened_at_it(what)
	_sim.party.gold = 0
	for id: StringName in Content.upgrade_ids():
		_sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	assert_eq(Goals.cheapest_upgrade(_sim), &"", "with all of them bought there is none")


func test_r1_the_defeat_note_does_too() -> void:
	_one_to_buy(true)
	assert_true(_guardian_wipe(GUARDIAN_STAGE), "setup: beaten")
	var button: int = _hud.defeat_note.suggestions().find(BUY)
	assert_gt(button, -1, "setup: %s" % [_hud.defeat_note.suggestions()])
	_hud.shop.set_page(ShopWindow.Page.HEROES)
	_hud.defeat_note.press(button)
	await _opened_at_it("the note")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_tally_lists_no_nothing() -> void:
	var window: TallyWindow = _hud.tally
	window.open()
	window.spans.choose(Tally.Span.SESSION)
	var gate := SimEvent.new(SimEvent.Kind.GATE_OPENED, _sim.tick, 1, 0)
	window.tally.observe(gate)
	_hud.advance(STEP)
	var area: String = PlaceText.area_name(_sim.expedition.place)
	assert_eq(
		window.text.side_path_rows(),
		["Side paths: 1 gate, 0 caches", "%s: 1 gate, 0 caches" % area] as Array[String],
		"no cache opened: nothing paid"
	)

	_cache_paid(240, 0, 9)
	_hud.advance(STEP)
	var rows: Array[String] = window.text.side_path_rows()
	assert_eq(rows.size(), 4, "%s" % [rows])
	assert_eq(rows[1], "+240 gold, +9 clay", "at the last level: no XP")
	assert_eq(rows[3], rows[1], "and so for the area")

	_cache_paid(0, 40, 1)
	_hud.advance(STEP)
	assert_eq(window.text.side_path_rows()[1], "+240 gold, +10 clay, 80 XP", "XP that is something")

	var none := SidePathTally.new()
	none.area = _sim.expedition.place
	for event: SimEvent in [
		SimEvent.new(SimEvent.Kind.CACHE_OPENED, 1, 1, 0),
		SimEvent.new(SimEvent.Kind.RESOURCE_GAINED, 1, -1, Content.resource_ids().find(&"clay"), 3)
	]:
		none.observe(event)
	assert_eq(none.lines()[1], "+3 clay", "a cache that paid no gold")


func test_r2_the_best_find_is_one_that_was_given() -> void:
	assert_eq(_best_of(Hero.LEVEL_CAP, Hero.LEVEL_CAP), &"", "nobody was given its XP")
	assert_eq(_best_of(Hero.LEVEL_CAP, Hero.LEVEL_CAP - 1), &"rune_stone", "one still learns")
	assert_eq(_best_of(5, 5), &"rune_stone", "all do")
	var away := Simulation.new(SEED)
	set_party_level(away, Hero.LEVEL_CAP)
	var replay := AwayReplay.new(away, 1.0)
	replay._count_quest(_done(&"locked_chest", 40))
	replay._count_quest(_done(&"rune_stone", 90_000))
	assert_eq(
		Content.quest_ids()[replay.report.best_find.x], &"locked_chest", "gold is gold at any level"
	)


# --- R3 ------------------------------------------------------------------------


func test_r3_no_stage_promised_while_it_keeps_away() -> void:
	var e: Expedition = _sim.expedition
	raise_party(_sim, 60)
	_hunting_on(GUARDIAN_STAGE, GUARDIAN_STAGE - 1)
	_sim.set_auto_push(true)
	_frame()
	var note: String = _hud.countdown.note_label.text
	assert_string_starts_with(note, "Stable in ", "setup: not yet stable")
	assert_eq(_next_words(), "then stage %d" % (GUARDIAN_STAGE + 1), "nothing keeps it here")
	var counts: String = "Time left until this stage is safe."
	var goes_on: String = "%s Then stage %d." % [counts, GUARDIAN_STAGE + 1]
	assert_eq(_road_tip(), goes_on, "its tooltip")

	_sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_frame()
	assert_eq(e.depth, GUARDIAN_STAGE, "setup: still there")
	assert_string_starts_with(_hud.countdown.note_label.text, "Stable in ", "it still counts")
	assert_eq(_next_words(), "Orders (O) to go in", "on the Hold order it will stay")
	assert_eq(_road_tip(), "%s %s" % [counts, HudFrame.holding_tip()], "the tooltip says why")

	_sim.set_guardian_order(Expedition.GuardianOrder.CHALLENGE)
	_frame()
	assert_eq(_next_words(), "then stage %d" % (GUARDIAN_STAGE + 1), "sent in: it goes on")
	assert_eq(_road_tip(), goes_on, "with its tooltip")

	e.wariness.begin(e, GUARDIAN_STAGE)
	_frame()
	assert_true(e.wariness.is_wary(), "setup: beaten by it")
	assert_eq(_next_words(), "Orders (O) to go in", "wary, it will stay")
	assert_eq(_road_tip(), "%s %s" % [counts, StageGoals.wary_hint()], "and why")

	# With Auto off nothing was promised.
	_sim.set_auto_push(false)
	_frame()
	assert_eq(_next_words(), "", "Auto off: nothing comes next")
	assert_eq(_road_tip(), counts, "nor a reason to stay")


# --- R4 ------------------------------------------------------------------------


## That each thing it names pays more for a rank of it is held by test_093 (a cache, over every
## area) and test_323 (a request and a trade).
func test_r4_fat_purse_says_what_it_raises() -> void:
	var purse: UpgradeDef = Content.upgrade(&"fat_purse")
	assert_eq(
		ShopRow.sentence(purse),
		"Each rank gives +5% gold from kills, caches, requests and trades.",
		"its tooltip: each thing that pays more"
	)
	assert_eq(purse.gives, DraughtWords.STATS[purse.stat], "its row: the stat as a draught has it")
	assert_eq(ShopRow.milestone_line(purse, 5), "+25% gold", "the banner")
