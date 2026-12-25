extends WorksFixture
## Acceptance tests for specs/332-the-away-report-counts-as-the-camp-does/spec.md.
##
## R3 (one rule) is a fact of the source, for the reviewer:
## [code]grep -rn "WorksTab.waiting" game[/code] finds nothing, and the report asks
## [method CampWaits.work_waits] alone. R4 is a comment.

const APOTHECARY: StringName = &"apothecary"
const KILN: StringName = &"kiln"
const TREE: StringName = &"elder_tree"
const TONIC: StringName = &"tonic"
const DRAUGHTS: StringName = CampStrip.DRAUGHT
## Real seconds away: long enough to be a replay, too short to earn a workshop.
const AWAY: float = 2.0
const KILN_BUILD: String = "The kiln can be built."
const APOTHECARY_BUILD: String = "The apothecary can be built."
const APOTHECARY_IDLE: String = "The apothecary stands idle."
const KILN_IDLE: String = "The kiln stands idle."


## A game with every area open and [param gold], none of the workshops' resources, nothing built.
static func _bare_camp(gold: int) -> Simulation:
	var sim := Simulation.new(7)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	sim.step()
	sim.drain_events()
	sim.party.gold = gold
	for id: StringName in [GLOWCAPS, OLD_BONES, CLAY, EMBERS]:
		sim.party.set_resource(id, 0)
	return sim


static func _first_price(workshop_id: StringName) -> int:
	return Content.workshop(workshop_id).level_gold[0]


static func _play_out(replay: AwayReplay) -> void:
	while not replay.run(1_000_000_000):
		pass


## [param sim] after [constant AWAY] seconds away: the replay, done.
static func _away_on(sim: Simulation) -> AwayReplay:
	var replay := AwayReplay.new(sim, AWAY)
	_play_out(replay)
	return replay


## The gold rows of [param replay]'s report that are about a work.
static func _work_rows(replay: AwayReplay) -> Array[AwayStory.Row]:
	var about: Array[AwayStory.Row] = []
	for row: AwayStory.Row in AwayStory.rows(replay.report, replay.simulation.party):
		if row.part == AwayStory.Part.WAITS and WorksTab.order().has(row.thing):
			about.append(row)
	return about


## The works [param replay]'s report names, in the order of the Works tab's row.
static func _named_works(replay: AwayReplay) -> Array[StringName]:
	var things: Array[StringName] = []
	for row: AwayStory.Row in _work_rows(replay):
		things.append(row.thing)
	return WorksTab.order().filter(things.has)


## The report over [param sim] names exactly [param expected], each once, and so does the Works
## tab's tag in a window opened on the same simulation.
func _tells_what_the_tab_counts(sim: Simulation, expected: Array[StringName], what: String) -> void:
	var replay: AwayReplay = _away_on(sim)
	assert_eq(_named_works(replay), expected, "%s: the report names" % what)
	assert_eq(_work_rows(replay).size(), expected.size(), "%s: a row each" % what)
	var main: Main = _main_of(sim)
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	shop.set_page(ShopWindow.Page.UPGRADES)
	_frame(main, 0)
	await _frames()
	assert_eq(shop.waits.works, expected, "%s: the tab counts" % what)
	var tag: UiBadge = shop.tabs.tags[ShopWindow.Page.WORKS]
	assert_eq(tag.is_visible_in_tree(), not expected.is_empty(), "%s: its tag" % what)
	assert_eq(tag.count, expected.size(), "%s: the tag's number" % what)
	main.free()


# --- R1 ------------------------------------------------------------------------


func test_r1_the_report_tells_what_the_tab_counts() -> void:
	await _tells_what_the_tab_counts(_bare_camp(0), [], "nothing waits")

	var sim: Simulation = _bare_camp(_first_price(APOTHECARY))
	await _tells_what_the_tab_counts(sim, [APOTHECARY], "one can be built")

	sim = _bare_camp(0)
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	for id: StringName in [CLAY, EMBERS]:
		sim.party.set_resource(id, 1000)
	await _tells_what_the_tab_counts(sim, [KILN], "two idle, one to be fed")

	# Gold for the next level of a built one is nothing that waits.
	sim = _bare_camp(1_000_000)
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	await _tells_what_the_tab_counts(sim, [], "a level to raise")

	sim = _every_kind()
	await _tells_what_the_tab_counts(sim, [KILN, APOTHECARY, DRAUGHTS, TREE], "all four kinds")


## A camp where one of each kind waits: the kiln to build, the apothecary idle with its batch in
## the purse, a draught to pour and the Elder Tree's first stage.
func _every_kind() -> Simulation:
	var sim: Simulation = _bare_camp(_first_price(KILN))
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	for id: StringName in [GLOWCAPS, OLD_BONES]:
		sim.party.set_resource(id, 1000)
	sim.works.restore_material(TONIC, 12)
	return sim


func test_r1_told_as_the_last_of_the_time_away_ends() -> void:
	var sim: Simulation = _bare_camp(_first_price(APOTHECARY))
	var replay: AwayReplay = _away_on(sim)
	assert_eq(_named_works(replay), [APOTHECARY] as Array[StringName], "the first time away")
	# Built since, and time away added to the same report: it no longer waits to be built.
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	sim.party.gold = 0
	replay.add(AWAY)
	_play_out(replay)
	assert_eq(_named_works(replay), [] as Array[StringName], "the second")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_workshop_that_can_be_built_has_its_row() -> void:
	var rows: Array[AwayStory.Row] = _work_rows(_away_on(_every_kind()))
	var stage: String = Content.great_work(TREE).stage_names[0]
	var tree: String = Content.great_work(TREE).display_name
	assert_eq(
		_away_texts(rows),
		[
			KILN_BUILD,
			APOTHECARY_IDLE,
			DraughtWords.CAN_POUR,
			"%s's %s can be built." % [tree, stage],
		],
		"before the idle row, the others as they were"
	)
	for row: AwayStory.Row in rows:
		assert_eq(row.tone, UiColours.GOLD, "%s in gold" % row.label)
	# Before the idle rows whichever workshop it is.
	var sim: Simulation = _bare_camp(_first_price(APOTHECARY))
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	for id: StringName in [CLAY, EMBERS]:
		sim.party.set_resource(id, 1000)
	assert_eq(_away_texts(_work_rows(_away_on(sim))), [APOTHECARY_BUILD, KILN_IDLE])


func test_r2_its_click_opens_that_workshop() -> void:
	var sim: Simulation = _bare_camp(_first_price(APOTHECARY) + _first_price(KILN))
	var replay: AwayReplay = _away_on(sim)
	var main: Main = _main_of(sim)
	for id: StringName in [APOTHECARY, KILN]:
		main.ui.windows.close_window(ShopWindow.ID)
		var window: AwayWindow = main.ui.show_away(replay.report, sim.party, main.looks)
		window.asked.connect(main.hud.camp_watch.picked.emit)
		await wait_process_frames(3)
		var at: int = -1
		for i: int in window.show_buttons.size():
			if window.show_buttons[i].name == "Show_%s" % id:
				at = i
		assert_gte(at, 0, "%s: a button" % id)
		if at < 0:
			continue
		_click_on(main, window.show_buttons[at])
		assert_false(window.is_open(), "%s: the report closes" % id)
		assert_true(main.ui.windows.is_open(ShopWindow.ID), "%s: the Camp opens" % id)
		assert_eq(main.hud.shop.page(), ShopWindow.Page.WORKS, "%s: on Works" % id)
		assert_eq(main.hud.shop.works.chosen(), id, "%s: its panel" % id)
