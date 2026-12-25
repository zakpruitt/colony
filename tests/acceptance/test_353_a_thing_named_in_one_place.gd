extends ColonyTest
## Acceptance tests for specs/353-a-thing-named-in-one-place/spec.md. Its words are written out:
## they are what the Camp said before one place came to say them.

const SEED: int = 353
const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"
const FIREBRICK: StringName = &"firebrick"
const TONIC: StringName = &"tonic"
const KEEN: StringName = &"keen_draught"
const SALVAGE: StringName = &"salvage"
const COUNTS: Array[int] = [1, 18]
## Each material and resource as [constant COUNTS] of it read.
const SAID: Dictionary[StringName, Array] = {
	&"firebrick": ["1 firebrick", "18 firebrick"],
	&"tonic": ["1 tonic", "18 tonics"],
	&"clay": ["1 clay", "18 clay"],
	&"embers": ["1 ember", "18 embers"],
	&"glowcaps": ["1 glowcap", "18 glowcaps"],
	&"old_bones": ["1 old bone", "18 old bones"],
}
const NEEDS: Dictionary[StringName, Array] = {
	&"firebrick": ["Needs 1 more firebrick", "Needs 18 more firebrick"],
	&"tonic": ["Needs 1 more tonic", "Needs 18 more tonics"],
}
const STAGES: Dictionary[StringName, Array] = {
	&"beacon": ["20 firebrick", "120 firebrick", "300 firebrick", "720 firebrick"],
	&"elder_tree": ["12 tonics", "30 tonics", "80 tonics", "200 tonics"],
}
const MAKERS: Dictionary[StringName, StringName] = {&"firebrick": KILN, &"tonic": APOTHECARY}

var _price_was: int
var _material_was: StringName
var _stages_were: Array[int]


func before_each() -> void:
	var keen: DraughtDef = Content.draught(KEEN)
	_price_was = keen.price
	_material_was = keen.material
	_stages_were = Content.great_work(TREE).stage_prices.duplicate()


func after_each() -> void:
	var keen: DraughtDef = Content.draught(KEEN)
	keen.price = _price_was
	keen.material = _material_was
	Content.great_work(TREE).stage_prices = _stages_were
	super()


# --- Helpers -------------------------------------------------------------------


## A new game with each workshop of [param built] at its first level.
static func _with_built(built: Array[StringName]) -> Simulation:
	var sim := Simulation.new(SEED)
	for id: StringName in built:
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	return sim


static func _request_for(material_id: StringName, count: int) -> RequestDef:
	var request := RequestDef.new()
	request.material = material_id
	request.material_count = count
	return request


static func _work_priced(material_id: StringName, price: int) -> GreatWorkDef:
	var work := GreatWorkDef.new()
	work.material = material_id
	work.stage_prices = [price] as Array[int]
	return work


## The draughts of [param sim] on their panel.
func _draughts_of(sim: Simulation) -> DraughtsPanel:
	var panel := DraughtsPanel.new()
	add_child_autofree(panel)
	panel.setup(sim, null)
	return panel


## The price the goal for great work [param id] gives with [param stage] stages built.
static func _goal_detail(id: StringName, stage: int) -> String:
	var sim: Simulation = _with_built([MAKERS[Content.great_work(id).material]])
	sim.works.great.restore(id, stage)
	var goal: Goals.Goal = CampGoal.next(sim)
	return goal.detail if goal != null and goal.work == id else "no goal"


# --- R1 ------------------------------------------------------------------------


func test_r1_every_thing_is_covered() -> void:
	assert_eq(NEEDS.size(), Content.material_ids().size(), "every material")
	for id: StringName in Content.material_ids():
		assert_has(NEEDS, id)
		assert_has(SAID, id)
	for id: StringName in Content.resource_ids():
		assert_has(SAID, id)


func test_r1_a_trade_names_a_thing_after_its_count() -> void:
	for id: StringName in SAID:
		for i: int in COUNTS.size():
			assert_eq(TradeWords.amount(id, COUNTS[i]), SAID[id][i] as String)


func test_r1_a_request_names_its_material_after_its_count() -> void:
	for id: StringName in NEEDS:
		for i: int in COUNTS.size():
			var line: String = RequestWords.paid_line(_request_for(id, COUNTS[i]), 40)
			assert_eq(line, "Handed in: +40 gold, +%s" % SAID[id][i])
	assert_eq(RequestWords.paid_line(_request_for(&"", 0), 40), "Handed in: +40 gold", "none")


func test_r1_a_find_names_its_material_after_its_count() -> void:
	for id: StringName in MAKERS:
		var sim: Simulation = _with_built([MAKERS[id]])
		for i: int in COUNTS.size():
			assert_eq(TripTale.find_part(sim, SALVAGE, COUNTS[i]), SAID[id][i] as String)
	assert_eq(TripTale.find_part(_with_built([]), SALVAGE, 18), "", "no workshop, no material")


func test_r1_a_draught_names_its_material_after_its_count() -> void:
	var keen: DraughtDef = Content.draught(KEEN)
	var place: int = Content.draught_ids().find(KEEN)
	for id: StringName in NEEDS:
		for i: int in COUNTS.size():
			var said: String = SAID[id][i]
			keen.material = id
			keen.price = COUNTS[i]
			var tip: String = _draughts_of(_with_built([]))._pour_tip(place)
			assert_string_starts_with(tip, "Pour the keen draught for %s: damage" % said)
			assert_eq(DraughtWords.needs(id, COUNTS[i]), NEEDS[id][i] as String)


func test_r1_a_store_names_its_material_after_its_count() -> void:
	for id: StringName in NEEDS:
		for i: int in COUNTS.size():
			var sim: Simulation = _with_built([MAKERS[id]])
			sim.expedition.travel.open[Content.workshop(MAKERS[id]).opened_by] = true
			sim.works.restore_material(id, COUNTS[i])
			var shop := WorkshopPanel.new()
			add_child_autofree(shop)
			shop.setup(sim, null, MAKERS[id])
			assert_eq(shop.rows.store_label.text, SAID[id][i] as String, "a workshop's")
			if id == Content.draught(Content.draught_ids()[0]).material:
				var store: Label = _draughts_of(sim).store_label
				assert_eq(store.text, SAID[id][i] as String, "the draughts'")


func test_r1_a_great_work_names_its_price() -> void:
	assert_eq(STAGES.size(), Content.great_work_ids().size(), "every great work")
	for id: StringName in STAGES:
		var work: GreatWorkDef = Content.great_work(id)
		assert_eq(work.stages(), STAGES[id].size(), "every stage")
		for stage: int in work.stages():
			assert_eq(GreatWorkPanel.stage_price(work, stage), STAGES[id][stage] as String)
	for id: StringName in NEEDS:
		assert_eq(GreatWorkPanel.stage_price(_work_priced(id, 18), 0), SAID[id][1] as String)


func test_r1_what_no_content_reaches_follows_the_one_place() -> void:
	assert_eq(GreatWorkPanel.stage_price(_work_priced(TONIC, 1), 0), "1 tonic")
	assert_eq(RequestWords.material_part(_request_for(TONIC, 1200)), "1,200 tonics")
	assert_eq(RequestWords.material_part(_request_for(&"slag", 18)), "18 slag", "unknown")
	assert_eq(DraughtWords.needs(&"slag", 18), "Needs 18 more slag", "unknown")


func test_r1_the_goal_names_its_price() -> void:
	for id: StringName in STAGES:
		for stage: int in STAGES[id].size():
			assert_eq(_goal_detail(id, stage), STAGES[id][stage] as String)
	var sim: Simulation = _with_built([])
	sim.expedition.travel.open[Content.workshop(APOTHECARY).opened_by] = true
	assert_eq(CampGoal.next(sim).detail, "8,000 gold", "a workshop's, in gold")


func test_r1_a_goal_priced_at_one_names_one() -> void:
	Content.great_work(TREE).stage_prices[0] = 1
	assert_eq(_goal_detail(TREE, 0), "1 tonic")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_goal_names_the_workshop_that_makes_it() -> void:
	var called: Dictionary[StringName, String] = {
		BEACON: "The Kiln at the Camp (%s) makes firebrick.",
		TREE: "The Apothecary at the Camp (%s) makes tonics.",
	}
	for id: StringName in called:
		var made_by: StringName = MAKERS[Content.great_work(id).material]
		var goal: Goals.Goal = CampGoal.next(_with_built([made_by]))
		assert_not_null(goal, "%s: a goal" % id)
		if goal == null:
			continue
		assert_eq(goal.work, id)
		assert_eq(goal.hint, called[id] % KeyBook.label(ShopWindow.ID))
	assert_null(CampGoal.next(_with_built([])), "nothing can be begun")


func test_r2_offered_and_seen_once_the_maker_is_built() -> void:
	# Built, then whether the draughts are offered, the Beacon seen and the Elder Tree seen.
	var rows: Array[Array] = [
		[[], false, false, false],
		[[KILN], false, true, false],
		[[APOTHECARY], true, false, true],
		[[KILN, APOTHECARY], true, true, true],
	]
	for row: Array in rows:
		var built: Array[StringName] = []
		built.assign(row[0] as Array)
		var works: Works = _with_built(built).works
		var what: String = "built: %s" % [built]
		assert_eq(DraughtWords.offered(works), row[1] as bool, what + ", draughts")
		assert_eq(GreatWorkPanel.seen(Content.great_work(BEACON), works), row[2] as bool, what)
		assert_eq(GreatWorkPanel.seen(Content.great_work(TREE), works), row[3] as bool, what)
	var unmade: GreatWorkDef = _work_priced(&"slag", 18)
	assert_false(GreatWorkPanel.seen(unmade, _with_built([KILN]).works), "nothing makes it")
