extends ColonyTest
## Acceptance tests for specs/126-a-hero-with-four-abilities/spec.md, one per requirement.
## The class and its four abilities, each with five augments, are made here under ids of their
## own and put in Content until the test ends.

const CLASS: StringName = &"test_four"
const FIRST: StringName = &"test_strike"
const SECOND: StringName = &"test_bolt"
const THIRD: StringName = &"test_ward"
const FOURTH: StringName = &"test_storm"
const FOUR: Array[StringName] = [FIRST, SECOND, THIRD, FOURTH]
## The place in the party's four the four-ability hero stands in: the Mage's.
const PLACE: int = MAGE_PLACE
const RICH: int = 100_000

## True while the class and its abilities are in Content.
var _added: bool = false


func after_each() -> void:
	_take_out()
	super()


func after_all() -> void:
	_take_out()
	super()


# --- Helpers -------------------------------------------------------------------


func _take_out() -> void:
	if not _added:
		return
	_added = false
	_put_content(Content.Kind.HEROES, CLASS, null)
	_put_content(Content.Kind.TALENTS, CLASS, null)
	for id: StringName in FOUR:
		_put_content(Content.Kind.ABILITIES, id, null)


## A hit on the nearest enemy, [param multiplier] times the fighter's damage.
func _hit_effect(multiplier: float) -> AbilityEffect:
	var effect := AbilityEffect.new()
	effect.lands = AbilityEffect.Lands.TARGET
	effect.does = AbilityEffect.Does.DAMAGE
	effect.multiplier = multiplier
	return effect


func _augment(id: StringName, needs: StringName, multiplier: float) -> AugmentDef:
	var augment := AugmentDef.new()
	augment.id = id
	augment.display_name = String(id).capitalize()
	augment.description = "Hits once more."
	augment.needs = needs
	augment.adds = [_hit_effect(multiplier)]
	return augment


## An action hitting the nearest enemy every 2 seconds from anywhere, with five augments: a, b
## (needs a), c, d (needs c), e (needs d).
func _made_ability(id: StringName) -> AbilityDef:
	var ability := AbilityDef.new()
	ability.id = id
	ability.display_name = String(id).capitalize()
	ability.description = "Hits the nearest enemy."
	ability.move = &"cast"
	ability.cooldown = 2.0
	ability.ready_at_start = true
	ability.anywhere = true
	ability.effects = [_hit_effect(1.5)]
	ability.augments = [
		_augment(&"a", &"", 0.1),
		_augment(&"b", &"a", 0.2),
		_augment(&"c", &"", 0.3),
		_augment(&"d", &"c", 0.4),
		_augment(&"e", &"d", 0.5),
	]
	return ability


## The four-ability class, a copy of the Mage listing [constant FOUR], put in Content with its
## abilities.
func _four_class() -> HeroClassDef:
	var def: HeroClassDef = Content.hero_class(&"mage").duplicate() as HeroClassDef
	def.id = CLASS
	def.display_name = "Test Four"
	def.looks_like = &"mage"
	def.artifact_name = "Test Lens"
	def.artifact_chance = 0.5
	def.recruit_gold = 10
	def.abilities = FOUR.duplicate()
	for id: StringName in FOUR:
		_put_content(Content.Kind.ABILITIES, id, _made_ability(id))
	_put_content(Content.Kind.HEROES, CLASS, def)
	_added = true
	assert_eq(def.validate(), PackedStringArray(), "the test's class is sound")
	return def


## A new game with a four-ability hero at level [param level] in [constant PLACE].
func _four_game(level: int = 1) -> Simulation:
	_four_class()
	var sim := Simulation.new(1)
	var hero: Hero = stand_in(sim.party, CLASS, PLACE)
	raise(hero, level)
	return sim


func _four(sim: Simulation) -> Hero:
	return sim.party.heroes[PLACE]


static func _node(ability_id: StringName, augment_id: StringName) -> StringName:
	return StringName("%s.%s" % [ability_id, augment_id])


static func _ids_of(abilities: Array[AbilityDef]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for each: AbilityDef in abilities:
		ids.append(each.id)
	return ids


static func _holds_problem(problems: PackedStringArray, parts: Array[String]) -> bool:
	for problem: String in problems:
		var all: bool = true
		for part: String in parts:
			all = all and problem.contains(part)
		if all:
			return true
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_a_class_with_paths_is_as_it_was() -> void:
	var sim := Simulation.new(1)
	var knight: Hero = sim.party.heroes[0]
	assert_eq(knight.class_id, &"knight", "the knight leads")
	raise(knight, 10)
	assert_eq(knight.talent_points(), 5, "a point every second level")
	assert_eq(knight.paragon_points(), 0, "no paragon yet")
	assert_eq(knight.combatant().abilities.size(), 0, "no abilities before a node")
	var tree: TalentTreeDef = _tree(&"knight")
	var open: Array[StringName] = tree.open_nodes([] as Array[StringName])
	assert_eq(open.size(), TalentTreeDef.PATH_COUNT, "each path's first node is open")
	for node: StringName in open:
		assert_true(knight.can_take(node), "%s may be taken" % node)
	assert_true(knight.take_talent(open[0]), "a node taken")
	assert_eq(_ids_of(knight.combatant().abilities), [open[0]], "it fights with it")
	assert_eq(knight.talent_points(), 4, "one point spent")


# --- R2 ------------------------------------------------------------------------


func test_r2_it_fights_with_its_loadout() -> void:
	var sim: Simulation = _four_game(1)
	var hero: Hero = _four(sim)
	var first: Array[AbilityDef] = hero.combatant().abilities
	assert_eq(_ids_of(first), [FIRST], "level 1: the first ability alone")
	assert_eq(first[0].effects.size(), 1, "with no augment")
	raise(hero, 3)
	assert_true(hero.take_talent(SECOND), "the second ability taken")
	assert_true(hero.take_talent(_node(FIRST, &"a")), "an augment of the first taken")
	var taken: Array[AbilityDef] = hero.combatant().abilities
	var expected: Array[AbilityDef] = AbilityTree.loadout(hero.def(), hero.talents())
	assert_eq(_ids_of(taken), _ids_of(expected), "the loadout of its nodes")
	assert_eq(taken[0].effects.size(), 2, "the first ability with its augment")
	assert_eq(taken[1].effects.size(), 1, "the second as it is")
	var again: Array[AbilityDef] = hero.combatant().abilities
	for i: int in taken.size():
		assert_same(again[i], taken[i], "ability %d is not built again" % i)
	raise(hero, 4)
	assert_true(hero.take_talent(_node(FIRST, &"b")), "another node")
	assert_ne(hero.combatant().abilities[0], taken[0], "built again once the nodes change")
	assert_eq(hero.combatant().abilities[0].effects.size(), 3, "with both augments")
	# The hero window's Talents tab opens for such a hero without an error.
	var data: Dictionary = sim.to_save()
	data["artifacts"] = [String(CLASS)]
	var path: String = save_path()
	assert_true(SaveStore.new(path).write(data), "the game is saved")
	var main: Main = make_main()
	main.save_store = SaveStore.new(path)
	add_child_autofree(main)
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.TALENTS)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	assert_not_null(shown, "the hero window is open")
	assert_eq(main.simulation.party.hero(hero.id).class_id, CLASS, "for the four-ability hero")
	await get_tree().process_frame
	main.hud.hero_windows.close_all()
	await get_tree().process_frame
	assert_false(main.hud.hero_windows.is_open(hero.id), "and closes again")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_point_buys_an_open_node() -> void:
	var sim: Simulation = _four_game(3)
	var hero: Hero = _four(sim)
	assert_eq(hero.talent_points(), 2, "level 3: two points")
	sim.take_talent(hero.id, _node(FIRST, &"b"))
	var events: Array[SimEvent] = _of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENT_TAKEN)
	assert_eq(events.size(), 0, "a closed node: no event")
	assert_eq(hero.talents(), [] as Array[StringName], "and nothing taken")
	sim.take_talent(hero.id, _node(FIRST, &"a"))
	events = _of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENT_TAKEN)
	assert_eq(events.size(), 1, "an open node is taken at the next step")
	if events.size() == 1:
		assert_eq(events[0].source_id, hero.id, "by the hero")
		assert_eq(events[0].ability_id, _node(FIRST, &"a"), "naming the node")
		assert_eq(events[0].amount, 1, "with the points left")
	sim.take_talent(hero.id, THIRD)
	events = _of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENT_TAKEN)
	assert_eq(events.size(), 1, "the second point")
	sim.take_talent(hero.id, _node(FIRST, &"b"))
	events = _of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENT_TAKEN)
	assert_eq(events.size(), 0, "an open node with no point left: no event")
	assert_eq(hero.talents(), [_node(FIRST, &"a"), THIRD], "the two nodes, in order")
	assert_eq(_ids_of(hero.combatant().abilities), [FIRST, THIRD], "it fights with them")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_point_a_level_then_paragon() -> void:
	var sim: Simulation = _four_game(1)
	var hero: Hero = _four(sim)
	var levels: Array[int] = []
	var paragon: Dictionary[int, int] = {}
	for level: int in range(2, 27):
		sim.expedition._give_xp(hero, Hero.xp_for_level(level) - hero.xp)
		for event: SimEvent in sim.expedition.drain_events():
			if event.kind == SimEvent.Kind.TALENT_POINT_GAINED and event.source_id == hero.id:
				levels.append(event.amount)
		paragon[hero.level] = hero.paragon_points()
	assert_eq(hero.level, 26, "levelled to 26")
	var expected: Array[int] = []
	expected.assign(range(2, 25))
	assert_eq(levels, expected, "a point at each level from 2 to 24")
	assert_eq(levels.size(), 23, "23 points")
	assert_eq(hero.talent_points(), 23, "all unspent")
	assert_eq(paragon[24], 0, "no paragon at 24")
	assert_eq(paragon[25], 1, "the first at 25")
	assert_eq(paragon[26], 2, "two at 26")
	assert_true(hero.spend_paragon(TrainingDef.Stat.POWER), "one spent")
	assert_eq(hero.paragon_points(), 1, "less those spent")


# --- R5 ------------------------------------------------------------------------


func test_r5_no_path_ranks() -> void:
	var sim: Simulation = _four_game(1)
	raise_party(sim, 6)
	var hero: Hero = _four(sim)
	hero.set_talents([SECOND, THIRD] as Array[StringName])
	# A class part way over: a talent tree under its id still lists its abilities in a path.
	var tree: TalentTreeDef = _tree(&"knight").duplicate() as TalentTreeDef
	tree.class_id = CLASS
	var path: SkillPathDef = tree.paths[0].duplicate() as SkillPathDef
	path.nodes = [FIRST, SECOND, THIRD, FOURTH, _node(FIRST, &"a")] as Array[StringName]
	tree.paths = [path, tree.paths[1], tree.paths[2]] as Array[SkillPathDef]
	_put_content(Content.Kind.TALENTS, CLASS, tree)
	var knight: Hero = sim.party.heroes[0]
	assert_eq(knight.class_id, &"knight", "a knight beside it")
	knight.set_talents([_tree(&"knight").paths[0].nodes[0]] as Array[StringName])
	var used: Dictionary[StringName, int] = {}
	var ranked: Array[SimEvent] = []
	var won: Array[int] = [0]
	var collect: Callable = func() -> bool:
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.ABILITY_USED and event.source_id == hero.id:
				var so_far: int = used.get(event.ability_id, 0)
				used[event.ability_id] = so_far + 1
			elif event.kind == SimEvent.Kind.PATH_RANKED:
				ranked.append(event)
			elif event.kind == SimEvent.Kind.ENCOUNTER_ENDED and event.flag:
				won[0] += 1
		return won[0] >= 3
	assert_true(step_until(sim, collect, LIMIT_TICKS_5_MIN), "three fights won")
	assert_true(used.has(FIRST) or used.has(SECOND) or used.has(THIRD), "it used its abilities")
	var its_ranks: Array[SimEvent] = ranked.filter(
		func(event: SimEvent) -> bool: return event.source_id == hero.id
	)
	assert_eq(its_ranks.size(), 0, "no PATH_RANKED for the four-ability hero")
	for index: int in TalentTreeDef.PATH_COUNT:
		assert_eq(hero.ranks.xp(index), 0, "no path XP in path %d" % index)
		assert_eq(hero.ranks.rank(index, tree), 0, "rank 0 in path %d" % index)
	assert_gt(knight.ranks.xp(0), 0, "the knight still gains path XP")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_reset_gives_every_node_back() -> void:
	var sim: Simulation = _four_game(5)
	var hero: Hero = _four(sim)
	var nodes: Array[StringName] = [SECOND, _node(FIRST, &"a"), _node(SECOND, &"c")]
	hero.set_talents(nodes)
	assert_eq(hero.talent_points(), 1, "level 5: four points, three spent")
	var price: int = Simulation.reset_price(hero)
	sim.party.gold = RICH
	sim.reset_talents(hero.id)
	var events: Array[SimEvent] = _of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENTS_RESET)
	assert_eq(events.size(), 1, "reset")
	assert_eq(sim.party.gold, RICH - price, "the gold is paid")
	assert_eq(hero.talents(), [] as Array[StringName], "no node held")
	assert_eq(hero.talent_points(), 4, "every point back")
	assert_eq(_ids_of(hero.combatant().abilities), [FIRST], "the first ability alone")
	assert_eq(hero.combatant().abilities[0].effects.size(), 1, "with no augment")
	# Without the gold.
	hero.set_talents(nodes)
	sim.party.gold = price - 1
	sim.reset_talents(hero.id)
	assert_eq(_of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENTS_RESET).size(), 0, "no gold")
	assert_eq(hero.talents(), nodes, "the nodes stay")
	# In a fight.
	sim.party.gold = RICH
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, LIMIT_TICKS_3_MIN), "a fight starts")
	sim.reset_talents(hero.id)
	assert_eq(_of_kind(run_ticks(sim, 1), SimEvent.Kind.TALENTS_RESET).size(), 0, "in a fight")
	assert_eq(hero.talents(), nodes, "the nodes stay")
	assert_eq(sim.party.gold, RICH, "and the gold")


# --- R7 ------------------------------------------------------------------------


func test_r7_it_saves_and_loads_and_a_bad_save_is_refused() -> void:
	var sim: Simulation = _four_game(26)
	var hero: Hero = _four(sim)
	var nodes: Array[StringName] = [SECOND, _node(SECOND, &"a"), _node(FIRST, &"c")]
	for node: StringName in nodes:
		assert_true(hero.take_talent(node), "%s taken" % node)
	hero.used.assign([SECOND, FIRST] as Array[StringName])
	assert_true(hero.spend_paragon(TrainingDef.Stat.POWER), "a paragon point spent")
	var data: Dictionary = sim.to_save()
	data["artifacts"] = [String(CLASS)]
	var parsed: Dictionary = _through_json(data)
	assert_eq(Simulation.save_problems(parsed), PackedStringArray(), "the save is sound")
	var loaded: Simulation = Simulation.from_save(parsed)
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	var back: Hero = loaded.party.hero(hero.id)
	assert_eq(back.class_id, CLASS, "the class")
	assert_eq(back.talents(), nodes, "the nodes, in the order taken")
	assert_eq(back.used, [SECOND, FIRST] as Array[StringName], "used")
	assert_eq(back.paragon_rank(TrainingDef.Stat.POWER), 1, "the paragon point spent")
	assert_eq(back.paragon_points(), hero.paragon_points(), "the paragon points left")
	assert_eq(_ids_of(back.combatant().abilities), [FIRST, SECOND], "it fights as it did")
	# Bad saves: each names the hero's talents.
	var where: String = "heroes[%d].talents" % PLACE
	var bad: Array[Array] = [
		[[String(SECOND), "test_nothing"], 26, "is not a node"],
		[["test_ward.a"], 26, "an augment of test_ward, which is not held"],
		[["test_strike.b"], 26, "needs test_strike.a, which is not held"],
		[["test_strike.a", "test_strike.c"], 2, "level 2 earns 1"],
	]
	for case: Array in bad:
		var broken: Dictionary = _through_json(data)
		var saved: Dictionary = broken["heroes"][PLACE]
		saved["talents"] = case[0]
		saved["used"] = []
		saved["level"] = case[1]
		saved["xp"] = Hero.xp_for_level(case[1] as int)
		saved["paragon"] = {}
		var problems: PackedStringArray = Simulation.save_problems(broken)
		assert_true(
			_holds_problem(problems, [where, case[2] as String]), "%s: %s" % [case, problems]
		)
		assert_null(Simulation.from_save(broken), "refused: %s" % [case[0]])
	# Paragon spent before its class pays any: level 20 earns none.
	var early: Dictionary = _through_json(data)
	var early_hero: Dictionary = early["heroes"][PLACE]
	early_hero["level"] = 20
	early_hero["xp"] = Hero.xp_for_level(20)
	early_hero["paragon"] = {"power": 5}
	var paragon_problems: PackedStringArray = Simulation.save_problems(early)
	var paragon_where: String = "heroes[%d].paragon" % PLACE
	assert_true(
		_holds_problem(paragon_problems, [paragon_where, "level 20 earns 0"]), str(paragon_problems)
	)
	assert_null(Simulation.from_save(early), "refused: paragon at level 20")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_spender_spends_its_points() -> void:
	var sim: Simulation = _four_game(6)
	var hero: Hero = _four(sim)
	assert_eq(hero.talent_points(), 5, "level 6: five points")
	TalentSpender.spend(sim)
	sim.step()
	assert_eq(hero.talent_points(), 0, "no point unspent")
	assert_eq(hero.talents().size(), 5, "five nodes taken")
	var expected: Array[StringName] = []
	for i: int in 5:
		expected.append(AbilityTree.open(hero.def(), expected)[0])
	assert_eq(hero.talents(), expected, "each the first open node")
