extends CampFixture
## Acceptance tests for specs/282-goals-for-the-camp/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"


## A game with every area open and [param gold] in the purse.
func _open_game(gold: int = 0) -> Main:
	var main: Main = _main(ROOM_LARGE)
	for area: StringName in Content.area_ids():
		main.simulation.expedition.travel.open[area] = true
	main.simulation.party.gold = gold
	return main


## The Camp goal [param main]'s goals would show now, or null.
func _camp_goal(main: Main) -> Goals.Goal:
	var found: Goals.Goal = null
	for goal: Goals.Goal in main.hud.goals.applicable():
		if goal.kind == Goals.Kind.CAMP:
			assert_null(found, "one Camp goal at most")
			found = goal
	return found


## Where the Camp goal stands among [param main]'s goals, or -1, and how many there are.
func _place(main: Main) -> Vector2i:
	var all: Array[Goals.Goal] = main.hud.goals.applicable()
	for i: int in all.size():
		if all[i].kind == Goals.Kind.CAMP:
			return Vector2i(i, all.size())
	return Vector2i(-1, all.size())


## The row of [param main]'s goals showing the Camp goal, or -1.
func _shown_at(main: Main) -> int:
	for i: int in main.hud.goals.count():
		if main.hud.goals.goal_at(i).kind == Goals.Kind.CAMP:
			return i
	return -1


## Every hero raised past its microskills with nothing left to spend, so the Camp's goal has room.
func _settle_heroes(sim: Simulation) -> void:
	for hero: Hero in sim.party.heroes:
		hero.gain_xp(Hero.xp_for_level(40) - hero.xp)
		_spend_talents(hero)
		var quickness: TrainingDef.Stat = TrainingDef.Stat.QUICKNESS
		hero.paragon.set_rank(quickness, hero.paragon.rank(quickness) + hero.paragon.points())
		hero.health = hero.max_health()


func test_r1_the_next_thing_to_build() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	assert_null(_camp_goal(main), "no area open, nothing to build")
	sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	assert_eq(_camp_goal(main).work, KILN, "its area is open")
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	assert_eq(_camp_goal(main).work, Content.workshop_ids()[0], "among equals, in order")
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works.restore_material(&"firebrick", 19)
	assert_eq(_camp_goal(main).work, APOTHECARY, "one not built before a larger share")
	sim.works.restore_material(&"firebrick", 20)
	assert_eq(_camp_goal(main).work, BEACON, "one to be paid for before all")
	sim.works.restore_material(&"firebrick", 0)
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	sim.works.restore_material(&"tonic", 6)
	assert_eq(_camp_goal(main).work, &"elder_tree", "the largest share")
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, Content.workshop(id).levels(), 0, 0, 0)
	for id: StringName in Content.great_work_ids():
		sim.works.great.restore(id, Content.great_work(id).stages())
	assert_null(_camp_goal(main), "all built")


func test_r1_a_great_work_waits_for_its_workshop() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	sim.works.restore_workshop(KILN, 4, 0, 0, 0)
	sim.works.great.restore(BEACON, 4)
	assert_null(_camp_goal(main), "no apothecary, no word of the tree")


func test_r2_what_it_says() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	sim.party.gold = 5000
	var goal: Goals.Goal = _camp_goal(main)
	assert_eq(goal.sentence, "Build the Kiln")
	assert_eq(goal.detail, "25,000 gold")
	assert_almost_eq(goal.progress, 0.2, 0.001, "a fifth of it held")
	assert_false(GoalRow.is_gold(goal), "not to be paid for yet")
	assert_string_contains(goal.hint, "gold")
	sim.party.gold = 25000
	goal = _camp_goal(main)
	assert_eq(goal.progress, -1.0, "no bar once it can be paid")
	assert_true(GoalRow.is_gold(goal))
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.party.gold = 149_000
	sim.works.great.restore(BEACON, 1)
	assert_eq(_camp_goal(main).sentence, "Kiln: Woodpile")
	assert_eq(_camp_goal(main).detail, "150,000 gold")
	sim.works.restore_material(&"firebrick", 120)
	assert_eq(_camp_goal(main).sentence, "The Beacon: Tower")
	assert_eq(_camp_goal(main).detail, "120 firebrick")
	sim.works.restore_material(&"firebrick", 119)
	sim.party.gold = 0
	assert_string_contains(_camp_goal(main).hint, "Kiln", "who makes firebrick")


func test_r3_its_place() -> void:
	var main: Main = _open_game()
	var place: Vector2i = _place(main)
	assert_eq(place.x, place.y - 1, "last while it cannot be paid for")
	main.simulation.party.gold = 25000
	place = _place(main)
	assert_eq(
		main.hud.goals.applicable()[place.x - 1].kind, Goals.Kind.DEPTH, "right after the depth"
	)
	assert_lt(place.x, place.y - 1, "before the upgrade")


func test_r3_said_once() -> void:
	var main: Main = _open_game(25000)
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(APOTHECARY, 4, 0, 0, 0)
	sim.works.great.restore(&"elder_tree", 4)
	_settle_heroes(sim)
	_frame(main, 0)
	var tiles: CampWatch = main.hud.camp_watch
	tiles.refresh()
	assert_ne(_shown_at(main), -1, "setup: the goal shows")
	assert_false(tiles.tile_of(KILN).visible, "the goal says it, not the tile too")
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.party.gold = 150_000
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 1000)
	_frame(main, 0)
	main.hud.goals.advance(Goals.CELEBRATE_SECONDS + 0.1)
	main.hud.goals.advance(0.0)
	tiles.refresh()
	assert_eq(main.hud.goals.goal_at(_shown_at(main)).sentence, "Kiln: Woodpile", "setup")
	assert_true(tiles.tile_of(KILN).visible, "an idle kiln waits for a batch, another thing")
	sim.works.restore_material(&"firebrick", 20)
	sim.party.gold = 0
	main.hud.goals.advance(0.0)
	tiles.refresh()
	assert_false(tiles.tile_of(CampReadings.GREAT_WORK).visible, "nor a great work's")


func test_r4_a_click() -> void:
	var main: Main = _open_game(8000)
	main.simulation.works.restore_workshop(KILN, 4, 0, 0, 0)
	main.simulation.works.great.restore(BEACON, 4)
	_frame(main, 0)
	var goals: Goals = main.hud.goals
	var at: int = _shown_at(main)
	assert_ne(at, -1, "setup: it shows")
	assert_eq(goals.action(at), "Click to open it at the Camp.")
	goals.press(at)
	_frame(main, 0)
	var shop: ShopWindow = main.hud.shop
	assert_true(shop.is_open(), "the Camp opens")
	assert_eq(shop.page(), ShopWindow.Page.WORKS)
	assert_eq(shop.works.chosen(), APOTHECARY, "on the thing to build")


func test_r5_done() -> void:
	var main: Main = _open_game(25000)
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(APOTHECARY, 4, 0, 0, 0)
	sim.works.great.restore(&"elder_tree", 4)
	_settle_heroes(sim)
	_frame(main, 0)
	var goals: Goals = main.hud.goals
	assert_eq(goals.goal_at(_shown_at(main)).sentence, "Build the Kiln", "setup")
	var told: Array[String] = []
	goals.goal_finished.connect(func(sentence: String) -> void: told.append(sentence))
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	_frame(main, 0)
	assert_true(goals.is_finished(_shown_at(main)), "it ticks")
	sim.works.great.restore(BEACON, 0)
	sim.works.restore_material(&"firebrick", 20)
	goals.advance(Goals.CELEBRATE_SECONDS + 0.1)
	goals.advance(0.0)
	assert_eq(goals.goal_at(_shown_at(main)).sentence, "The Beacon: Footing", "the next")
	sim.works.great.restore(BEACON, 1)
	goals.advance(0.0)
	assert_eq(told, ["Goal: built the Kiln", "Goal: The Beacon, Footing"] as Array[String])


func test_r6_still_frames_cost_nothing() -> void:
	var main: Main = _open_game(2500)
	main.simulation.works.restore_workshop(APOTHECARY, 4, 0, 0, 0)
	main.simulation.works.great.restore(&"elder_tree", 4)
	main.hud.goals.advance(0.0)
	main.hud.goals.advance(0.0)
	var built: int = Goals.built
	main.simulation.party.gold += 100
	main.hud.goals.advance(0.0)
	assert_eq(Goals.built, built, "under a hundredth of 25,000")
	main.simulation.party.gold += 200
	main.hud.goals.advance(0.0)
	assert_gt(Goals.built, built, "past it")


func test_r7_the_help() -> void:
	assert_lte(HelpPanel.IDEA.size(), 5)
	for idea: String in HelpPanel.IDEA:
		assert_lte(idea.length(), 100, "'%s' within 100 characters" % idea)
		for class_id: StringName in Content.hero_class_ids():
			var named: String = Content.hero_class(class_id).display_name
			# As a word of its own: there is a mage in "damage".
			var word: RegEx = RegEx.create_from_string("(?i)\\b%ss?\\b" % named)
			assert_null(word.search(idea), "true of every hero, no %s: '%s'" % [named, idea])
	var line: String = HelpPanel.IDEA[HelpPanel.TOPICS.find("Camp")]
	assert_string_contains(line, "more as new areas open")
