extends ColonyTest
## Acceptance tests for specs/239-pets-in-the-simulation/spec.md, one per requirement (R6's
## `--pet` is tools/tests/godot/test_239_sim_pet.py; its measured tables are the pull request's).

const PET_IDS: Array[StringName] = [&"gloop", &"wick", &"singe"]
## Each pet's drops, as R2 gives them: monster id to one in how many kills.
const DROPS: Dictionary[StringName, Dictionary] = {
	&"gloop": {&"slime": 300, &"slime_king": 15},
	&"wick": {&"wraith": 1000, &"bone_lord": 15},
	&"singe": {&"fire_imp": 2000, &"deep_maw": 15},
}
## Rolls a chance is measured over in R3.
const ROLLS: int = 200_000
## The state hashes of new flat games of these seeds every 3000 ticks to 12,000, recorded on dev
## before this spec changed anything. None of these runs finds a pet.
## Re-recorded by spec 248, whose champions are tougher and pay more where a run meets one.
## Re-recorded by spec 298, whose guardians have a move of their own and lighter strikes.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## With its timing seed 2 finds a pet, so seed 4, which finds none, stands in its place.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 348, whose Shared Wall lasts longer and whose Mend is aimed as it begins.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const RECORDED_HASHES: Dictionary = {
	1: [518947122, 2105655311, 3355827548, 336510926],
	3: [4234900137, 1707365677, 636083880, 2633613923],
	4: [3515490365, 4175496492, 3281202631, 2055036371],
}
## The same of winding games, recorded alike.
## Re-recorded by spec 298, whose guardians have a move of their own and lighter strikes.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## With its timing seed 1 finds a pet, so seed 3, which finds none, stands in its place.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const RECORDED_WINDING: Dictionary = {
	2: [2178205342, 3497454477, 144447302, 1033240417],
	3: [4290037465, 3849965130, 3663500064, 3757663340],
}
const PET_KINDS: Array[SimEvent.Kind] = [
	SimEvent.Kind.PET_FOUND, SimEvent.Kind.PET_FIELDED, SimEvent.Kind.PET_ACTED
]


## A made fight on a floor 0 to 12 of four heroes (a knight, a mage, a rogue and a cleric at
## levels 10, 5, 8 and 3) against [param count] monsters of [param monster] stats, the pet
## [param pet] with them.
func _made_fight(pet: StringName, count: int = 3, monster: Dictionary = {}) -> Battle:
	var heroes: Array[Combatant] = []
	var classes: Array[StringName] = [&"knight", &"mage", &"rogue", &"cleric"]
	var levels: Array[int] = [10, 5, 8, 3]
	for i: int in classes.size():
		heroes.append(Combatant.from_hero(Content.hero_class(classes[i]), levels[i], i + 1))
	var stats: Dictionary = {"max_health": 100_000, "damage": 1}
	stats.merge(monster, true)
	var def: MonsterDef = make_monster_def(stats)
	var monsters: Array[Combatant] = []
	for i: int in count:
		monsters.append(Combatant.from_monster(def, 1, Expedition.FIRST_MONSTER_ID + i))
	return Battle.new(heroes, monsters, 0.0, 12.0, true, SimRng.new(5), pet)


## Steps [param battle] to its tick [param tick] and returns the events of those steps.
func _battle_to(battle: Battle, tick: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	while battle.tick < tick and battle.result() == Battle.Result.ONGOING:
		battle.step()
		events.append_array(battle.drain_events())
	return events


## The standing hero furthest toward the monsters (who face right here), and the monster nearest
## it: whom a pet that hurts aims at.
func _nearest_the_front(battle: Battle) -> Combatant:
	var front: Combatant = null
	for hero: Combatant in battle.heroes:
		if hero.is_alive() and (front == null or hero.x > front.x):
			front = hero
	var nearest: Combatant = null
	for monster: Combatant in battle.monsters:
		var closer: bool = nearest == null
		closer = closer or absf(monster.x - front.x) < absf(nearest.x - front.x)
		if monster.is_alive() and closer:
			nearest = monster
	return nearest


## The ticks of [param events] of [param kind].
func _ticks_told(events: Array[SimEvent], kind: SimEvent.Kind) -> Array[int]:
	var ticks: Array[int] = []
	for e: SimEvent in _of_kind(events, kind):
		ticks.append(e.tick)
	return ticks


## A copy of pet [param id], changed by [param change].
func _changed(id: StringName, change: Callable) -> PetDef:
	var def: PetDef = Content.pet(id).duplicate(true)
	change.call(def)
	return def


## A new game of seed 7 with [param found] found, stepped once.
func _sim_with(found: Array[StringName]) -> Simulation:
	var sim := Simulation.new(7)
	for id: StringName in found:
		sim.pets.give(id)
	sim.step()
	sim.drain_events()
	return sim


## Steps [param sim] once and returns its PET_FIELDED events.
func _fielded_events(sim: Simulation) -> Array[SimEvent]:
	sim.step()
	return _of_kind(sim.drain_events(), SimEvent.Kind.PET_FIELDED)


## Every event of [param events] but the pets', as plain values.
func _plain(events: Array[SimEvent]) -> Array:
	var rows: Array = []
	for e: SimEvent in events:
		if e.kind not in PET_KINDS:
			rows.append([e.kind, e.tick, e.source_id, e.target_id, e.amount, e.flag])
	return rows


## R1's breaks of a pet's drops.
static func _drop_nothing(def: PetDef) -> void:
	def.monsters = []
	def.one_in = []


static func _one_chance(def: PetDef) -> void:
	def.one_in = [300]


static func _unknown_monster(def: PetDef) -> void:
	def.monsters = [&"slime", &"nobody"]


static func _slime_twice(def: PetDef) -> void:
	def.monsters = [&"slime", &"slime"]


# --- R1 ------------------------------------------------------------------------


func test_r1_a_pet_is_data() -> void:
	assert_eq(Content.pet_ids(), PET_IDS, "the pets, by order then id")
	assert_eq(Content.KINDS[Content.Kind.PETS]["folder"], "pets", "a kind of content")
	for id: StringName in PET_IDS:
		assert_eq(Content.pet(id).validate(), PackedStringArray(), "%s is sound" % id)
	assert_null(Content.pet(&"no_such_pet"), "an unknown id finds nothing")
	var refused: Dictionary = {
		"display_name is empty": func(d: PetDef) -> void: d.display_name = "",
		"description is empty": func(d: PetDef) -> void: d.description = "",
		"monsters is empty: nothing drops it": _drop_nothing,
		"monsters has 2 and one_in 1: one chance a monster": _one_chance,
		"monsters[1]: unknown monster 'nobody'": _unknown_monster,
		"monsters[1]: 'slime' is in it twice": _slime_twice,
		"one_in[0]: 0 is below 1": func(d: PetDef) -> void: d.one_in = [0, 15],
		"every 0.0 is not above 0": func(d: PetDef) -> void: d.every = 0.0,
		"every -1.0 is not above 0": func(d: PetDef) -> void: d.every = -1.0,
		"at_start -0.5 is negative": func(d: PetDef) -> void: d.at_start = -0.5,
		"effect is missing: a pet does something": func(d: PetDef) -> void: d.effect = null,
	}
	for problem: String in refused:
		var change: Callable = refused[problem]
		var problems: PackedStringArray = _changed(&"gloop", change).validate()
		assert_eq(problems, PackedStringArray([problem]), "refused: " + problem)
	var gentle: PetDef = _changed(&"gloop", func(d: PetDef) -> void: d.effect.amount = 0.5)
	assert_eq(gentle.validate(), PackedStringArray(["effect: slowed amount 0.5 does nothing"]))
	assert_eq(Content.pet(&"gloop").validate(), PackedStringArray(), "the copies left it alone")


# --- R2 ------------------------------------------------------------------------


func test_r2_three_pets() -> void:
	for id: StringName in PET_IDS:
		var def: PetDef = Content.pet(id)
		var drops: Dictionary = {}
		for i: int in def.monsters.size():
			drops[def.monsters[i]] = def.one_in[i]
		assert_eq(drops, DROPS[id], "%s's drops" % id)
	_check_gloop()
	_check_wick()
	_check_singe()


## Gloop: every 8 s, first at 2 s, the monster nearest the front hero is slowed for 4 s by 1.5.
func _check_gloop() -> void:
	var battle: Battle = _made_fight(&"gloop")
	var events: Array[SimEvent] = _battle_to(battle, 19)
	assert_eq(_of_kind(events, SimEvent.Kind.PET_ACTED).size(), 0, "Gloop waits 2 s")
	var aimed: Combatant = _nearest_the_front(battle)
	events = _battle_to(battle, 20)
	var acted: Array[SimEvent] = _of_kind(events, SimEvent.Kind.PET_ACTED)
	assert_eq(acted.size(), 1, "Gloop acts at 2 s")
	if acted.size() != 1:
		return
	assert_eq(acted[0].source_id, PetDef.COMBATANT_ID, "as the pet")
	assert_eq(acted[0].target_id, aimed.id, "on the monster nearest the front hero")
	var began: Array[SimEvent] = _of_kind(events, SimEvent.Kind.STATUS_BEGAN)
	assert_eq(began.size(), 1, "a status")
	assert_eq(began[0].status, AbilityEffect.Status.SLOWED, "slowed")
	assert_eq(began[0].source_id, PetDef.COMBATANT_ID, "from the pet")
	assert_eq(began[0].amount, 40, "for 4 s")
	assert_lt(events.find(acted[0]), events.find(began[0]), "told before what it does")
	assert_almost_eq(aimed.status(AbilityEffect.Status.SLOWED).amount, 1.5, 0.0001)
	var slowed: int = roundi(aimed.attack_interval_ticks * 1.5)
	assert_eq(aimed.strike_interval_ticks(), slowed, "half as long again between its strikes")
	assert_eq(battle.combatant(PetDef.COMBATANT_ID), battle.pet.fighter, "its source answers")
	events = _battle_to(battle, 200)
	assert_eq(_ticks_told(events, SimEvent.Kind.PET_ACTED), [100, 180] as Array[int], "every 8 s")


## Wick: every 8 s, first at 4 s, the standing hero lowest in health is healed 8% of its most;
## with nobody hurt it waits, and acts on the first tick somebody is.
func _check_wick() -> void:
	var battle: Battle = _made_fight(&"wick")
	var acted: Array[SimEvent] = []
	while battle.tick < 60:
		for hero: Combatant in battle.heroes:
			hero.health = hero.max_health
		battle.step()
		acted.append_array(_of_kind(battle.drain_events(), SimEvent.Kind.PET_ACTED))
	assert_eq(acted.size(), 0, "Wick waits while nobody is hurt, past 4 s")
	for hero: Combatant in battle.heroes:
		hero.health = hero.max_health
	var rogue: Combatant = battle.heroes[2]
	var mage: Combatant = battle.heroes[1]
	rogue.health = rogue.max_health / 2
	mage.health = mage.max_health * 3 / 4
	battle.step()
	var events: Array[SimEvent] = battle.drain_events()
	acted = _of_kind(events, SimEvent.Kind.PET_ACTED)
	assert_eq(acted.size(), 1, "it acts on the first tick somebody is hurt")
	if acted.size() != 1:
		return
	assert_eq(acted[0].tick, 61, "that tick")
	assert_eq(acted[0].target_id, rogue.id, "on the lowest share of health")
	var healed: Array[SimEvent] = _of_kind(events, SimEvent.Kind.HEALED, PetDef.COMBATANT_ID)
	assert_eq(healed.size(), 1, "a heal from the pet")
	if healed.size() == 1:
		assert_eq(healed[0].target_id, rogue.id)
		assert_eq(healed[0].amount, roundi(rogue.max_health * 0.08), "8% of its maximum")
	# Nobody heals the rogue but the pet, so it is still hurt 8 s on.
	battle.heroes[3].heal_power = 0
	var later: Array[SimEvent] = _battle_to(battle, 160)
	assert_eq(_ticks_told(later, SimEvent.Kind.PET_ACTED), [141] as Array[int], "8 s on")


## Singe: every 6 s, first at 2 s, the monster nearest the front hero burns for 3 s, each second 0.6
## of the heroes' mean damage as the fight began.
func _check_singe() -> void:
	var battle: Battle = _made_fight(&"singe")
	var total: int = 0
	for hero: Combatant in battle.heroes:
		total += hero.damage
	var burn: int = roundi(roundi(total / 4.0) * 0.6)
	assert_gt(burn, 1, "the burn is measured, not the least a hit is")
	_battle_to(battle, 19)
	var aimed: Combatant = _nearest_the_front(battle)
	for hero: Combatant in battle.heroes:
		hero.damage *= 3
	var events: Array[SimEvent] = _battle_to(battle, 60)
	var acted: Array[SimEvent] = _of_kind(events, SimEvent.Kind.PET_ACTED)
	assert_eq(_ticks_told(events, SimEvent.Kind.PET_ACTED), [20] as Array[int], "at 2 s")
	if acted.size() != 1:
		return
	assert_eq(acted[0].target_id, aimed.id, "on the monster nearest the front hero")
	var began: Array[SimEvent] = _of_kind(events, SimEvent.Kind.STATUS_BEGAN)
	assert_eq(began.size(), 1, "a status")
	if began.size() == 1:
		assert_eq(began[0].status, AbilityEffect.Status.BURNING, "burning")
		assert_eq(began[0].amount, 30, "for 3 s")
	var burns: Array[SimEvent] = _of_kind(events, SimEvent.Kind.HIT, PetDef.COMBATANT_ID)
	assert_eq(_ticks_told(burns, SimEvent.Kind.HIT), [30, 40, 50] as Array[int], "each second")
	for hit: SimEvent in burns:
		assert_eq(hit.target_id, aimed.id)
		assert_eq(hit.amount, burn, "0.6 of the mean damage as the fight began")
	events = _battle_to(battle, 150)
	assert_eq(_ticks_told(events, SimEvent.Kind.PET_ACTED), [80, 140] as Array[int], "every 6 s")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_find() -> void:
	var rng := SimRng.new(11)
	for id: StringName in PET_IDS:
		var drops: Dictionary = DROPS[id]
		for monster: StringName in drops:
			var one_in: int = drops[monster]
			var found: int = 0
			for i: int in ROLLS:
				if PetFinds.rolls(rng, id, Expedition.FIRST_MONSTER_ID + i % 4096, i, one_in):
					found += 1
			var wanted: float = float(ROLLS) / one_in
			var near: bool = absf(found - wanted) <= wanted * 0.15
			assert_true(
				near, "%s from %s: %d in %d, near 1 in %d" % [id, monster, found, ROLLS, one_in]
			)
	var again: Dictionary[bool, int] = {}
	for tick: int in 300:
		var drop: bool = PetFinds.rolls(rng, &"gloop", 4242, tick, 15)
		again[drop] = again.get(drop, 0) + 1
	assert_eq(again.size(), 2, "the same monster id on other ticks rolls anew: %s" % again)

	var sim := Simulation.new(3)
	var run: Expedition = sim.expedition
	var before: Dictionary[String, int] = run._rng.save_state()
	var goblin: MonsterDef = Content.monster(&"goblin")
	for i: int in 20_000:
		var dead := Combatant.from_monster(goblin, 1, Expedition.FIRST_MONSTER_ID + i)
		run._tick = i
		PetFinds.on_kill(run, dead, goblin)
	assert_eq(run.pets.found(), [] as Array[StringName], "a monster that drops none never does")
	var king: MonsterDef = Content.monster(&"slime_king")
	var finds: Array[SimEvent] = []
	for i: int in 3000:
		var dead := Combatant.from_monster(king, 5, Expedition.FIRST_MONSTER_ID + i)
		run._tick = 50_000 + i
		PetFinds.on_kill(run, dead, king)
		finds.append_array(_of_kind(run.drain_events(), SimEvent.Kind.PET_FOUND))
	assert_eq(finds.size(), 1, "found once, and a found pet never drops again")
	if finds.size() == 1:
		assert_eq(finds[0].target_id, 0, "the pet's place: Gloop")
		assert_eq(finds[0].amount, Content.monster_ids().find(&"slime_king"), "the monster's kind")
		assert_gte(finds[0].source_id, Expedition.FIRST_MONSTER_ID, "from the dead monster")
	assert_eq(run.pets.found(), [&"gloop"] as Array[StringName], "it waits at camp")
	assert_eq(run.pets.fielded, &"", "not sent down")
	assert_eq(run._rng.save_state(), before, "no other stream is drawn from")
	var fresh := Simulation.new(3)
	assert_eq(fresh.pets.found(), [] as Array[StringName], "a colony starts with none")
	_check_the_kill_tick()


## One monster id killed on tick after tick, Gloop unfound each time: the run's own tick goes
## into the roll, so it misses on some ticks and finds on others.
func _check_the_kill_tick() -> void:
	var run: Expedition = Simulation.new(9).expedition
	var king: MonsterDef = Content.monster(&"slime_king")
	var dead := Combatant.from_monster(king, 5, Expedition.FIRST_MONSTER_ID + 7)
	var finds: int = 0
	for tick: int in 300:
		run.pets.restore([], &"")
		run._tick = 1000 + tick
		PetFinds.on_kill(run, dead, king)
		finds += _of_kind(run.drain_events(), SimEvent.Kind.PET_FOUND).size()
	assert_gt(finds, 0, "the same monster finds on some ticks")
	assert_lt(finds, 300, "and misses on others: %d of 300" % finds)


# --- R4 ------------------------------------------------------------------------


func test_r4_one_goes_down() -> void:
	var sim: Simulation = _sim_with([&"gloop", &"wick"])
	sim.pets.field(&"gloop")
	assert_eq(sim.pets.fielded, &"", "on the next step")
	var events: Array[SimEvent] = _fielded_events(sim)
	assert_eq(sim.pets.fielded, &"gloop", "fielded")
	assert_eq(events.size(), 1, "told")
	if events.size() == 1:
		assert_eq(events[0].target_id, 0, "Gloop's place")
	sim.pets.field(&"wick")
	events = _fielded_events(sim)
	assert_eq(sim.pets.fielded, &"wick", "swapped")
	assert_eq(events.size(), 1, "told")
	if events.size() == 1:
		assert_eq(events[0].target_id, 1, "Wick's place")
	for refused: StringName in [&"wick", &"singe", &"no_such_pet"]:
		sim.pets.field(refused)
		assert_eq(_fielded_events(sim).size(), 0, "%s changes nothing" % refused)
		assert_eq(sim.pets.fielded, &"wick")
	sim.pets.field(&"")
	events = _fielded_events(sim)
	assert_eq(sim.pets.fielded, &"", "sent back to camp")
	assert_eq(events.size(), 1, "told")
	if events.size() == 1:
		assert_eq(events[0].target_id, -1, "none")
	sim.pets.field(&"")
	assert_eq(_fielded_events(sim).size(), 0, "none again changes nothing")
	assert_eq(sim.party.heroes.size(), 4, "it takes no hero's place")

	sim.pets.field(&"gloop")
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	if not step_until(sim, fighting, 3000):
		return
	var battle: Battle = sim.expedition.battle
	assert_eq(battle.pet.def.id, &"gloop", "the fight has the pet fielded")
	assert_eq(battle.heroes.size(), 4, "and its four heroes")
	sim.pets.field(&"wick")
	sim.step()
	assert_eq(sim.pets.fielded, &"wick", "fielded during the fight")
	assert_true(sim.expedition.battle == battle, "the same fight")
	assert_eq(battle.pet.def.id, &"gloop", "keeps the pet it began with")
	end_fight(sim)
	var next: Callable = func() -> bool: return sim.expedition.battle != null
	if step_until(sim, next, 3000):
		assert_eq(sim.expedition.battle.pet.def.id, &"wick", "the next fight has the new one")
	sim.pets.field(&"")
	end_fight(sim)
	sim.step()
	if step_until(sim, next, 3000):
		assert_null(sim.expedition.battle.pet, "and with none, none")


# --- R5 ------------------------------------------------------------------------


func test_r5_never_in_the_way() -> void:
	var battle: Battle = _made_fight(&"singe", 3, {"max_health": 20_000, "damage": 10})
	var events: Array[SimEvent] = _battle_to(battle, Battle.MAX_TICKS)
	assert_gt(_of_kind(events, SimEvent.Kind.PET_ACTED).size(), 3, "it acted")
	var pet: Combatant = battle.pet.fighter
	assert_false(battle.fighters().has(pet), "no fighter")
	assert_false(battle.heroes.has(pet) or battle.monsters.has(pet), "in neither side's list")
	for e: SimEvent in events:
		var aimed: bool = e.target_id == PetDef.COMBATANT_ID
		assert_false(
			aimed, "%s at tick %d is not at the pet" % [SimEvent.Kind.keys()[e.kind], e.tick]
		)
	assert_eq(pet.health, pet.max_health, "never hurt")
	assert_true(pet.statuses.is_empty(), "nothing on it")

	var lost: Battle = _made_fight(&"wick", 4, {"max_health": 100_000, "damage": 60})
	events = _battle_to(lost, Battle.MAX_TICKS)
	assert_eq(lost.result(), Battle.Result.MONSTERS_WON, "a party that falls has lost")
	var last_death: int = 0
	for e: SimEvent in _of_kind(events, SimEvent.Kind.DIED):
		last_death = e.tick
	var acted: Array[int] = _ticks_told(events, SimEvent.Kind.PET_ACTED)
	assert_gt(acted.size(), 0, "Wick tended the party")
	if not acted.is_empty():
		assert_lte(acted.back() as int, last_death, "and acts only while a hero stands")
	_check_a_burning_kill()


## In play, a monster the pet's burn kills pays and is counted as any kill.
func _check_a_burning_kill() -> void:
	var sim := Simulation.new(4)
	sim.pets.give(&"singe")
	sim.pets.field(&"singe")
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	if not step_until(sim, fighting, 3000):
		return
	sim.drain_events()
	var battle: Battle = sim.expedition.battle
	# The heroes stand stunned, so only the burn can kill.
	for hero: Combatant in battle.heroes:
		hero.statuses[AbilityEffect.Status.STUNNED] = CombatStatus.new(
			AbilityEffect.Status.STUNNED, hero.id, &"", 0.0, battle.tick, 100_000
		)
	var gold: int = sim.party.gold
	var kills: int = sim.expedition.mastery.kills(sim.expedition.area)
	var burned: Combatant = null
	var events: Array[SimEvent] = []
	for i: int in 100:
		sim.step()
		var step_events: Array[SimEvent] = sim.drain_events()
		events.append_array(step_events)
		for e: SimEvent in _of_kind(step_events, SimEvent.Kind.STATUS_BEGAN, PetDef.COMBATANT_ID):
			burned = battle.combatant(e.target_id)
			burned.health = 1
		if burned != null and not burned.is_alive():
			break
	assert_not_null(burned, "Singe set one burning")
	if burned == null:
		return
	var hits: Array[SimEvent] = _of_kind(events, SimEvent.Kind.HIT, PetDef.COMBATANT_ID)
	assert_eq(hits.size(), 1, "the burn hit it")
	var died: Array[SimEvent] = _of_kind(events, SimEvent.Kind.DIED, burned.id)
	assert_eq(died.size(), 1, "and it died of it")
	var paid: Array[SimEvent] = _of_kind(events, SimEvent.Kind.GOLD_GAINED, burned.id)
	assert_eq(paid.size(), 1, "a kill by burning pays")
	assert_gt(sim.party.gold, gold, "gold")
	assert_eq(_of_kind(events, SimEvent.Kind.XP_GAINED).size() > 0, true, "and XP")
	var counted: int = sim.expedition.mastery.kills(sim.expedition.area)
	assert_eq(counted, kills + 1, "counted as any kill")


# --- R7 ------------------------------------------------------------------------


func test_r7_saved_and_old_saves_load() -> void:
	var sim: Simulation = _sim_with([&"singe", &"gloop"])
	sim.pets.field(&"singe")
	sim.step()
	var data: Dictionary = sim.to_save()
	var version: int = data["version"]
	var saved: Dictionary = data["pets"]
	assert_eq(version, 13, "the version stays")
	assert_eq(saved, {"found": ["gloop", "singe"], "fielded": "singe"}, "the pets saved")
	var loaded: Simulation = Simulation.from_save(_through_json(data))
	assert_not_null(loaded, "it loads")
	if loaded != null:
		assert_eq(loaded.pets.found(), [&"gloop", &"singe"] as Array[StringName], "found")
		assert_eq(loaded.pets.fielded, &"singe", "fielded")
		var again: Dictionary = loaded.to_save()["pets"]
		assert_eq(again, saved, "and saved again alike")
	var old: Dictionary = _through_json(data)
	old.erase("pets")
	var none: Simulation = Simulation.from_save(old)
	assert_not_null(none, "a save without pets loads")
	if none != null:
		assert_eq(none.pets.found(), [] as Array[StringName], "with none found")
		assert_eq(none.pets.fielded, &"", "and none going down")
	var refusals: Dictionary = {
		"pets.found[1]: unknown pet 'nope'": {"found": ["gloop", "nope"], "fielded": ""},
		"pets.found[1]: 'gloop' is in it twice": {"found": ["gloop", "gloop"], "fielded": ""},
		"pets.fielded: 'wick' is not found": {"found": ["gloop"], "fielded": "wick"},
	}
	for problem: String in refusals:
		var bad: Dictionary = _through_json(data)
		bad["pets"] = refusals[problem]
		assert_eq(Simulation.save_problems(bad), PackedStringArray([problem]), problem)
		assert_null(Simulation.from_save(bad), "refused: " + problem)


# --- R8 ------------------------------------------------------------------------


func test_r8_no_pet_no_change() -> void:
	_check_recorded(RECORDED_HASHES, Labyrinth.Shape.FLAT)
	_check_recorded(RECORDED_WINDING, Labyrinth.Shape.WINDING)
	var plain := Simulation.new(5)
	var keeping := Simulation.new(5)
	keeping.pets.give(&"gloop")
	var plain_events: Array = []
	var keeping_events: Array = []
	var slimes: int = 0
	for i: int in 9000:
		var fight: Battle = keeping.expedition.battle
		plain.step()
		keeping.step()
		plain_events.append_array(_plain(plain.drain_events()))
		var kept: Array[SimEvent] = keeping.drain_events()
		keeping_events.append_array(_plain(kept))
		for e: SimEvent in _of_kind(kept, SimEvent.Kind.DIED):
			var dead: Combatant = fight.combatant(e.source_id) if fight != null else null
			if dead != null and dead.def_id == &"slime":
				slimes += 1
		if plain.tick % 1500 != 0:
			continue
		var run_hash: int = hash(plain.expedition.hash_parts())
		assert_eq(hash(keeping.expedition.hash_parts()), run_hash, "the expedition's hash")
		assert_eq(hash(keeping.party.hash_parts()), hash(plain.party.hash_parts()), "the party's")
	assert_gt(slimes, 0, "the run killed slimes, which roll for Gloop but for a pet found")
	assert_eq(keeping_events, plain_events, "every fight, reward and place as it was")
	assert_ne(keeping.state_hash(), plain.state_hash(), "a pet found adds a part")
	var fielded := Simulation.new(5)
	fielded.pets.give(&"wick")
	fielded.pets.field(&"wick")
	fielded.step()
	var found_only := Simulation.new(5)
	found_only.pets.give(&"wick")
	found_only.step()
	assert_ne(fielded.state_hash(), found_only.state_hash(), "a pet fielded adds a part")


## New games of [param shape], one for each seed of [param recorded], hash as recorded, and none
## finds a pet.
func _check_recorded(recorded: Dictionary, shape: Labyrinth.Shape) -> void:
	for seed_value: int in recorded:
		var sim := Simulation.new(seed_value, shape)
		var hashes: Array = []
		var found: int = 0
		for i: int in 12_000:
			sim.step()
			found += _of_kind(sim.drain_events(), SimEvent.Kind.PET_FOUND).size()
			if sim.tick % 3000 == 0:
				hashes.append(sim.state_hash())
		assert_eq(found, 0, "seed %d finds no pet" % seed_value)
		var before: Array = recorded[seed_value]
		assert_eq(hashes, before, "seed %d hashes as before" % seed_value)
