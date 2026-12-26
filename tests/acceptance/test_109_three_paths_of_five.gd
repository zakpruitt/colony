extends "res://tests/acceptance/talent_tree_test_base.gd"
## Acceptance tests for specs/109-skill-paths-three-paths-of-five/spec.md, the checks of it that
## are not about paths, now on the starters' four abilities (spec 139): taking a node, the fight
## order and the order of use, a fresh start, saves, the data check and talents worth having.
## The paths, their tiers and their tab went with spec 139; its tests show the four abilities.

const SEED: int = 109
## How long a headless run may take to beat the Slime King.
const KING_LIMIT_MINUTES: float = 60.0
const KNIGHT_FOUR: Array[StringName] = [
	&"cinder_cleave", &"skyfall", &"ember_guard", &"whirl_of_coals"
]

# --- Helpers -------------------------------------------------------------------


## The ids of the abilities [param hero]'s fighter is handed, in its order.
func _handed(hero: Hero) -> Array[StringName]:
	var ids: Array[StringName] = []
	for ability: AbilityDef in hero.combatant().abilities:
		ids.append(ability.id)
	return ids


## Asks [param sim] to take [param node] for [param hero] and steps once; returns the events.
func _take(sim: Simulation, hero: Hero, node: StringName) -> Array[SimEvent]:
	sim.training.take_talent(hero.id, node)
	sim.step()
	return sim.drain_events()


## Whether the save [param data] is refused with a problem naming [param field] first.
func _refused_at(data: Dictionary, field: String) -> bool:
	for problem: String in Simulation.save_problems(data):
		if problem.begins_with(field + ":"):
			return true
	return false


## Every node of [param hero]'s class, in an order that keeps each one's needs before it: the
## last node open each time, so not the order [method AbilityTree.nodes] lists them in.
static func _shuffled_order(hero: Hero) -> Array[StringName]:
	var taken: Array[StringName] = []
	for i: int in AbilityTree.nodes(hero.def()).size():
		var open: Array[StringName] = AbilityTree.open(hero.def(), taken)
		taken.append(open[open.size() - 1])
	return taken


static func _strings(ids: Array[StringName]) -> Array[String]:
	var all: Array[String] = []
	for id: StringName in ids:
		all.append(String(id))
	return all


## The game time of the first win over the Slime King from seed [param seed_value], or -1, and
## the wipes before it; spending as `dev.py sim --spend-talents` does if [param spending].
func _until_king(seed_value: int, spending: bool) -> Array[float]:
	var sim := Simulation.new(seed_value)
	var wipes: int = 0
	for i: int in roundi(KING_LIMIT_MINUTES * 60.0 * Simulation.TICKS_PER_SECOND):
		if spending:
			TalentSpender.spend(sim)
		var fight: Battle = sim.expedition.battle
		sim.step()
		for e: SimEvent in sim.drain_events():
			if e.kind == SimEvent.Kind.PARTY_WIPED:
				wipes += 1
			elif e.kind == SimEvent.Kind.GUARDIAN_SLAIN and fight != null:
				if fight.combatant(e.source_id).def_id == &"slime_king":
					return [sim.seconds(), float(wipes)] as Array[float]
	return [-1.0, float(wipes)] as Array[float]


## Checks that spending reaches the first Slime King win sooner, on seeds 1 to 5, never with more
## wipes, and with fewer whenever the party without talents wipes at all.
func _check_king_sooner() -> void:
	var report: PackedStringArray = []
	for seed_value: int in range(1, 6):
		var plain: Array[float] = _until_king(seed_value, false)
		var spent: Array[float] = _until_king(seed_value, true)
		var line: String = (
			"seed %d: without %.0f s, %d wipes; with %.0f s, %d wipes"
			% [seed_value, plain[0], plain[1], spent[0], spent[1]]
		)
		report.append(line)
		assert_gt(spent[0], 0.0, "with talents the King falls, " + line)
		assert_true(plain[0] < 0.0 or spent[0] < plain[0], "sooner, " + line)
		# A new party fights with each hero's first ability and may not wipe at all.
		assert_lte(spent[1], plain[1], "with no more wipes, " + line)
		assert_true(plain[1] == 0 or spent[1] < plain[1], "with fewer wipes, " + line)
	gut.p("\n".join(report))


# --- R3 ------------------------------------------------------------------------


func test_r3_taking_a_node() -> void:
	var sim := Simulation.new(SEED)
	var knight: Hero = sim.party.heroes[0]
	var def: HeroClassDef = knight.def()
	assert_eq(def.abilities, KNIGHT_FOUR, "the knight's four")
	var open: Array[String] = _strings(AbilityTree.open(def, [] as Array[StringName]))
	open.sort()
	var wanted: Array[String] = [
		"cinder_cleave.backswing",
		"cinder_cleave.searing_edge",
		"cinder_cleave.wide_arc",
		"ember_guard",
		"skyfall",
		"whirl_of_coals",
	]
	assert_eq(open, wanted, "the three abilities and the first's augments that need nothing")

	# No point: nothing, and no event.
	var events: Array[SimEvent] = _take(sim, knight, &"skyfall")
	assert_eq(knight.talents(), [] as Array[StringName], "nothing without a point")
	assert_eq(_of_kind(events, SimEvent.Kind.TALENT_TAKEN).size(), 0, "and no event")

	raise(knight, 24)
	assert_eq(knight.talent_points(), 23)
	var not_open: Array[StringName] = [
		&"crossed_fangs",
		&"crossed_fangs.third_fang",
		&"no_such_node",
		&"cinder_cleave",
		&"skyfall.crater",
		&"cinder_cleave.third_cut",
	]
	for node: StringName in not_open:
		events = _take(sim, knight, node)
		assert_eq(knight.talents(), [] as Array[StringName], "%s first is ignored" % node)
		assert_eq(_of_kind(events, SimEvent.Kind.TALENT_TAKEN).size(), 0, "and says nothing")

	# Every node, each once its needs are held.
	var order: Array[StringName] = _shuffled_order(knight)
	assert_ne(order, AbilityTree.nodes(def), "an order of its own")
	var taken: Array[StringName] = []
	for node: StringName in order:
		if node == &"cinder_cleave.backswing":
			assert_false(knight.can_take(&"cinder_cleave.third_cut"), "Third Cut waits for it")
		assert_true(knight.can_take(node), "%s is open" % node)
		sim.training.take_talent(knight.id, node)  # asked twice in one step, taken once
		events = _take(sim, knight, node)
		taken.append(node)
		assert_eq(knight.talents(), taken, "taken in the order asked")
		var told: Array[SimEvent] = _of_kind(events, SimEvent.Kind.TALENT_TAKEN)
		assert_eq(told.size(), 1, "one event for %s" % node)
		if not told.is_empty():
			assert_eq(told[0].source_id, knight.id)
			assert_eq(told[0].ability_id, node)
			assert_eq(told[0].amount, 23 - taken.size(), "the points left")
		events = _take(sim, knight, node)
		assert_eq(knight.talents(), taken, "a node taken already is not taken again")
		assert_eq(_of_kind(events, SimEvent.Kind.TALENT_TAKEN).size(), 0, "and says nothing")
	assert_eq(knight.talents().size(), 23, "all 23 held, of all four abilities")
	assert_eq(knight.talent_points(), 0)
	raise(knight, 40)
	assert_eq(knight.talent_points(), 0, "no talent point after level 24")

	# Every class can hold all 23.
	for hero: Hero in sim.party.heroes:
		if hero == knight:
			continue
		raise(hero, 24)
		for node: StringName in _shuffled_order(hero):
			sim.training.take_talent(hero.id, node)
			sim.step()
		assert_eq(hero.talents().size(), 23, "%s holds 23" % hero.class_id)

	# A hero with one point takes one node; then it has none.
	var fresh := Simulation.new(SEED)
	var rogue: Hero = fresh.party.heroes[1]
	raise(rogue, 2)
	_take(fresh, rogue, &"fan_of_knives")
	events = _take(fresh, rogue, &"shadowstep")
	assert_eq(rogue.talents(), [&"fan_of_knives"] as Array[StringName], "one point, one node")
	assert_eq(_of_kind(events, SimEvent.Kind.TALENT_TAKEN).size(), 0, "no point: no event")


# --- R4 ------------------------------------------------------------------------


func test_r4_fight_order() -> void:
	var knight := Hero.new(1, Content.hero_class(&"knight"))
	raise(knight, 24)
	assert_eq(_handed(knight), [&"cinder_cleave"] as Array[StringName], "the first alone")
	knight.set_talents([&"whirl_of_coals", &"skyfall"] as Array[StringName])
	var some: Array[StringName] = [&"cinder_cleave", &"skyfall", &"whirl_of_coals"]
	assert_eq(_handed(knight), some, "in the class's order, whatever the order taken")
	knight.set_talents(_shuffled_order(knight))
	assert_eq(_handed(knight), KNIGHT_FOUR, "all four")

	# Of the actions ready, the one ready the longest, ties to the order above; after an action,
	# a plain strike. Three actions always ready again within a second take turns, a swing between.
	var actions: Array = []
	for id: StringName in [&"first", &"second", &"third"]:
		var poke: AbilityEffect = _kit._fx("DAMAGE", "TARGET", {"multiplier": 0.1})
		actions.append(_kit._action(id, [poke], {"cooldown": 1.0}))
	var fighter: Combatant = _kit._give(_kit._hero(1), actions)
	var duel: Battle = _kit._battle([fighter], [_kit._dummy(10)])
	var seen: Array[String] = []
	for e: SimEvent in _kit._run(duel, 200):
		if e.source_id != 1:
			continue
		if e.kind == SimEvent.Kind.ABILITY_USED:
			seen.append(String(e.ability_id))
		elif e.kind == SimEvent.Kind.ATTACK_STARTED:
			seen.append("swing")
	var turns: Array[String] = [
		"first", "swing", "second", "swing", "third", "swing", "first", "swing", "second"
	]
	assert_gte(seen.size(), turns.size(), "a long enough fight: %s" % [seen])
	assert_eq(seen.slice(0, turns.size()), turns, "each in turn, a plain swing between")


## The order of use is the hero's, carried from fight to fight: a tie at a fight's start goes to
## the action used least recently. It is saved, so a game saved and loaded fights on exactly as
## one played straight on; the check refuses an id that is not a node; a reset clears it.
func test_r4_the_order_of_use_is_kept() -> void:
	var knight := Hero.new(1, Content.hero_class(&"knight"))
	raise(knight, 24)
	var three: Array[StringName] = [&"skyfall", &"ember_guard", &"whirl_of_coals"]
	knight.set_talents(three)
	var first: Combatant = knight.combatant()
	assert_same(first.used, knight.used, "the combatant shares the hero's list")
	var standing: Combatant = _kit._give(_kit._hero(1), [])
	standing.abilities = knight.combatant().abilities
	standing.used = knight.used
	var duel: Battle = _kit._battle([standing], [_kit._dummy(10)])
	var opened: BattleAbilities.Choice = BattleAbilities.choose(duel, standing, false)
	assert_not_null(opened, "an action ready as the fight starts")
	if opened == null:
		return
	# Used once: in the next fight the tie goes past it.
	knight.used.append(opened.action.id)
	var again: Combatant = _kit._give(_kit._hero(1), [])
	again.abilities = knight.combatant().abilities
	again.used = knight.used
	var next_duel: Battle = _kit._battle([again], [_kit._dummy(10)])
	var turned: BattleAbilities.Choice = BattleAbilities.choose(next_duel, again, false)
	assert_not_null(turned, "an action in the next fight")
	if turned != null:
		assert_ne(turned.action.id, opened.action.id, "the tie goes to one used less recently")
	# Taking talents keeps only the nodes held; a reset clears it.
	knight.used.assign([&"skyfall"])
	knight.set_talents([&"ember_guard"] as Array[StringName])
	assert_eq(knight.used, [] as Array[StringName], "a node no longer held leaves the order")
	knight.set_talents(three)
	knight.used.assign([&"skyfall"])
	knight.reset_talents()
	assert_eq(knight.used, [] as Array[StringName], "a reset clears it")

	# Saved and checked.
	var sim := Simulation.new(SEED)
	for hero: Hero in sim.party.heroes:
		raise(hero, 24)
		hero.set_talents(AbilityTree.nodes(hero.def()))
	var plain: Simulation = Simulation.from_save(_through_json(sim.to_save()))
	assert_not_null(plain, "a party with every node loads")
	if plain == null:
		return
	var ticks: int = ticks_in(240.0)
	run_ticks(plain, ticks)
	var used_now: Array = plain.to_save()["heroes"][0]["used"]
	assert_gt(used_now.size(), 1, "the knight's order of use is saved: %s" % [used_now])
	# A load stands the party at its last stable depth (spec 014), so a game played on from a load
	# is set beside the same load saved and loaded again before it fights on.
	var on: Simulation = Simulation.from_save(_through_json(plain.to_save()))
	assert_not_null(on, "saved and loaded")
	if on == null:
		return
	for i: int in plain.party.heroes.size():
		assert_eq(on.party.heroes[i].used, plain.party.heroes[i].used, "the order comes back")
	var cut: Simulation = Simulation.from_save(_through_json(on.to_save()))
	var forgetful: Dictionary = _through_json(on.to_save())
	for saved: Dictionary in forgetful["heroes"]:
		saved["used"] = []
	var blank: Simulation = Simulation.from_save(forgetful)
	run_ticks(on, ticks)
	run_ticks(cut, ticks)
	run_ticks(blank, ticks)
	assert_eq(cut.to_save(), on.to_save(), "a game saved and loaded fights on as one played on")
	assert_eq(cut.state_hash(), on.state_hash(), "to the same state")
	# Loaded without the order, the same game parts ways: the order matters at the ties.
	assert_ne(blank.to_save(), on.to_save(), "without its order of use it fights otherwise")
	# Refused by name.
	var bad: Dictionary = _through_json(plain.to_save())
	bad["heroes"][0]["used"] = ["star_lance"]
	assert_true(_refused_at(bad, "heroes[0].used[0]"), "not its node")
	bad["heroes"][0]["used"] = "skyfall"
	assert_true(_refused_at(bad, "heroes[0].used"), "not a list")
	bad["heroes"][0]["used"] = ["skyfall", "skyfall"]
	assert_true(_refused_at(bad, "heroes[0].used[1]"), "twice")


# --- R5 ------------------------------------------------------------------------


func test_r5_fresh_start() -> void:
	var sim := Simulation.new(SEED)
	var knight: Hero = sim.party.heroes[0]
	raise(knight, 26)
	var nodes: Array[StringName] = [
		&"skyfall",
		&"skyfall.crater",
		&"skyfall.heavy_landing",
		&"ember_guard",
		&"cinder_cleave.wide_arc",
		&"cinder_cleave.backswing",
		&"cinder_cleave.third_cut",
	]
	for node: StringName in nodes:
		sim.training.take_talent(knight.id, node)
	sim.training.spend_paragon(knight.id, TrainingDef.Stat.TOUGHNESS)
	sim.step()
	sim.drain_events()
	assert_eq(knight.talents(), nodes, "seven nodes of three abilities")
	assert_eq(Training.reset_price(knight), 2600, "100 gold a level")

	sim.party.gold = 2599
	sim.training.reset_talents(knight.id)
	sim.step()
	assert_eq(knight.talents().size(), 7, "too poor")
	assert_eq(sim.party.gold, 2599)
	sim.party.gold = 10_000
	for i: int in 3000:
		if sim.expedition.battle != null:
			break
		sim.step()
	assert_not_null(sim.expedition.battle, "a fight")
	sim.training.reset_talents(knight.id)
	sim.step()
	assert_eq(knight.talents().size(), 7, "not during a fight")
	while sim.expedition.battle != null:
		sim.step()
	sim.drain_events()

	var gold: int = sim.party.gold
	var price: int = Training.reset_price(knight)
	sim.training.reset_talents(knight.id)
	sim.step()
	var said: Array[SimEvent] = _of_kind(sim.drain_events(), SimEvent.Kind.TALENTS_RESET)
	assert_eq(sim.party.gold, gold - price, "the price is paid")
	assert_eq(knight.talents(), [] as Array[StringName], "every node given back")
	assert_eq(knight.talent_points(), 23, "as unspent points")
	assert_eq(knight.paragon.rank(TrainingDef.Stat.TOUGHNESS), 1, "paragon untouched")
	assert_eq(knight.paragon.points(), 1)
	assert_eq(_handed(knight), [&"cinder_cleave"] as Array[StringName], "the first kept")
	assert_eq(said.size(), 1, "an event")
	if not said.is_empty():
		assert_eq(said[0].amount, price)
	# With no node taken: refused, and free.
	gold = sim.party.gold
	sim.training.reset_talents(knight.id)
	sim.step()
	assert_eq(_of_kind(sim.drain_events(), SimEvent.Kind.TALENTS_RESET).size(), 0, "no node: no")
	assert_eq(sim.party.gold, gold, "and no gold taken")


# --- R6 ------------------------------------------------------------------------


func test_r6_saves() -> void:
	assert_eq(Simulation.SAVE_VERSION, 13)
	var sim := Simulation.new(SEED)
	var mage: Hero = sim.party.heroes[2]
	var cleric: Hero = sim.party.heroes[3]
	raise(mage, 18)
	raise(cleric, 27)
	var order: Array[StringName] = [
		&"orbit_darts",
		&"comet_fall",
		&"comet_fall.craters",
		&"orbit_darts.seven_stars",
		&"comet_fall.smoulder",
		&"star_lance.piercing_light",
	]
	for node: StringName in order:
		sim.training.take_talent(mage.id, node)
	sim.training.take_talent(cleric.id, &"judgment.halo")
	sim.training.spend_paragon(cleric.id, TrainingDef.Stat.QUICKNESS)
	sim.training.spend_paragon(cleric.id, TrainingDef.Stat.QUICKNESS)
	sim.training.spend_paragon(cleric.id, TrainingDef.Stat.POWER)
	sim.step()
	assert_eq(mage.talents(), order, "taken in that order")
	var data: Dictionary = sim.to_save()
	var version: int = data["version"]
	assert_eq(version, 13, "saved at version 13")
	var saved_talents: Array = data["heroes"][2]["talents"]
	assert_eq(saved_talents, _strings(order), "the order")
	var back: Simulation = Simulation.from_save(_through_json(data))
	assert_not_null(back, "loads: %s" % Simulation.save_problems(_through_json(data)))
	if back == null:
		return
	assert_eq(back.party.heroes[2].talents(), order, "the nodes, in the order taken")
	assert_eq(back.party.heroes[3].talents(), [&"judgment.halo"] as Array[StringName])
	assert_eq(back.party.heroes[3].paragon.rank(TrainingDef.Stat.QUICKNESS), 2)
	assert_eq(back.party.heroes[3].paragon.rank(TrainingDef.Stat.POWER), 1)
	var resaved: Array = back.to_save()["heroes"]
	var first: Array = data["heroes"]
	assert_eq(resaved, first, "the same again")

	# Each bad value is refused by name.
	var cases: Array = [
		["heroes[2].talents[2]", 2, "talents", ["comet_fall", "orbit_darts", "no_such_node"]],
		["heroes[2].talents[1]", 2, "talents", ["comet_fall", "eventide_rift.wider_rift"]],
		["heroes[2].talents[1]", 2, "talents", ["comet_fall", "comet_fall.fourth_comet"]],
		["heroes[2].talents[0]", 2, "talents", ["crossed_fangs.third_fang"]],
		["heroes[2].talents[0]", 2, "talents", ["star_lance"]],
		["heroes[1].talents[1]", 1, "talents", ["fan_of_knives", "fan_of_knives"]],
		["heroes[0].paragon", 0, "paragon", {"power": 1}],
	]
	for case: Array in cases:
		var bad: Dictionary = data.duplicate(true)
		bad["heroes"][case[1]]["level"] = 18
		bad["heroes"][case[1]]["xp"] = Hero.xp_for_level(18)
		bad["heroes"][case[1]][case[2]] = case[3]
		var field: String = case[0]
		var found: PackedStringArray = Simulation.save_problems(bad)
		assert_true(_refused_at(bad, field), "%s refused as %s: %s" % [case[3], field, found])
		assert_null(Simulation.from_save(bad))
	# More nodes than the level earns.
	var greedy: Dictionary = data.duplicate(true)
	greedy["heroes"][0]["level"] = 4
	greedy["heroes"][0]["xp"] = Hero.xp_for_level(4)
	greedy["heroes"][0]["talents"] = [
		"skyfall", "ember_guard", "whirl_of_coals", "cinder_cleave.wide_arc"
	]
	var problems: PackedStringArray = Simulation.save_problems(greedy)
	assert_true(_refused_at(greedy, "heroes[0].talents"), "more than earned: %s" % problems)


# --- R7 ------------------------------------------------------------------------


func test_r7_new_abilities_do_what_they_say() -> void:
	# Damage from healing power is a DAMAGE effect's alone.
	var mend: AbilityEffect = _kit._fx("HEAL", "SELF", {"damage_from_healing": true})
	assert_true(" ".join(mend.validate()).contains("damage_from_healing"), "refused on a heal")
	var judgment: AbilityDef = Content.ability(&"judgment")
	assert_true(judgment.effects[0].damage_from_healing, "Judgment: from healing")
	assert_eq(judgment.validate(), PackedStringArray(), "and that passes on a damage effect")


# --- R9 ------------------------------------------------------------------------


func test_r9_worth_having() -> void:
	# What talents are worth against the Slime King within the hour: it is made weak.
	WeakGuardians.lower(gut)
	_check_king_sooner()
