extends ColonyTest
## Acceptance tests for specs/248-champions/spec.md, one per requirement (R5 is the measured table
## of docs/balance.md, "Champions (spec 248)", and the pull request's).

## Ordinary monsters rolled for R1's share.
const ROLLS: int = 100_000


## [param count] ordinary monsters of [param kind] at [param level], none a champion yet.
static func _monsters(kind: StringName, level: int, count: int) -> Array[Combatant]:
	var made: Array[Combatant] = []
	for i: int in count:
		made.append(
			Combatant.from_monster(Content.monster(kind), level, Expedition.FIRST_MONSTER_ID + i)
		)
	return made


## How many of [param monsters] are champions.
static func _champions(monsters: Array) -> int:
	var crowned: int = 0
	for monster: Combatant in monsters:
		if monster.champion:
			crowned += 1
	return crowned


## The first lone [param kind] at [param level] that [method Champions.crown] makes a champion on
## stage [param stage] of [param area], by the seeds it is tried with.
static func _a_champion(kind: StringName, level: int, area: AreaDef, stage: int) -> Combatant:
	for seed_value: int in 4000:
		var lone: Array[Combatant] = _monsters(kind, level, 1)
		Champions.crown(lone, area, stage, SimRng.new(seed_value))
		if lone[0].champion:
			return lone[0]
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_one_in_forty() -> void:
	var area: AreaDef = Content.area(Content.area_ids()[0])
	var pool: Array[Combatant] = _monsters(&"slime", 4, 5)
	var rolled: int = 0
	var crowned: int = 0
	var twice: int = 0
	var chamber: int = 0
	while rolled < ROLLS:
		var monsters: Array[Combatant] = pool.slice(0, 2 + chamber % 4)
		for monster: Combatant in monsters:
			monster.champion = false
		Champions.crown(monsters, area, 2 + chamber % 7, SimRng.new(chamber))
		var here: int = _champions(monsters)
		crowned += here
		twice += 1 if here > 1 else 0
		rolled += monsters.size()
		chamber += 1
	var wanted: float = float(rolled) / Champions.ONE_IN
	assert_eq(Champions.ONE_IN, 40, "one in forty")
	assert_true(
		absf(crowned - wanted) <= wanted * 0.1, "%d in %d, near 1 in 40" % [crowned, rolled]
	)
	assert_eq(twice, 0, "at most one a chamber")

	var first: int = 0
	var guarded: int = 0
	var king: StringName = area.guardian
	for i: int in 4000:
		var early: Array[Combatant] = _monsters(&"slime", 1, 3)
		Champions.crown(early, area, 1, SimRng.new(i))
		first += _champions(early)
		var guardian: Array[Combatant] = _monsters(king, 5, 1)
		Champions.crown(guardian, area, 5, SimRng.new(i))
		guarded += _champions(guardian)
	assert_eq(first, 0, "none on stage 1")
	assert_eq(guarded, 0, "a guardian never is")
	_check_same_chambers()


## Chambers rolled in play hold what they would without champions: the same count, kinds, ids and
## places, and the same numbers for all but the champion.
func _check_same_chambers() -> void:
	var sim := Simulation.new(4)
	var run: Expedition = sim.expedition
	var area: AreaDef = Content.area(run.place)
	var label: String = AreaTravel.label(area.id)
	var met: int = 0
	var compared: int = 0
	for stage: int in range(2, 12):
		var level: LabyrinthLevel = sim.labyrinth.level(stage)
		for index: int in level.chambers.size():
			for visit: int in 4:
				var crowned: Array[Combatant] = ChamberRules.monsters_of(
					sim.labyrinth, area, run._rng, stage, index, visit
				)
				var where: String = "%d/%d/%d" % [stage, index, visit]
				var encounter: SimRng = run._rng.fork(label + "encounter/" + where)
				var guardian: StringName = &""
				if ChamberRules.is_guardians(sim.labyrinth, area, stage, index):
					guardian = EncounterRoll.guardian_at(area, stage)
				var room: LabyrinthChamber = level.chambers[index]
				var plain: Array[Combatant] = EncounterRoll.roll(
					room, area, stage, visit, guardian, encounter
				)
				assert_eq(crowned.size(), plain.size(), "the count, " + where)
				if crowned.size() != plain.size():
					continue
				compared += 1
				met += _champions(crowned)
				for i: int in plain.size():
					var a: Combatant = crowned[i]
					var b: Combatant = plain[i]
					var same: Array = [a.id, a.def_id, a.x, a.level]
					assert_eq(same, [b.id, b.def_id, b.x, b.level], "kind, id and place, " + where)
					if not a.champion:
						assert_eq(a.max_health, b.max_health, "an ordinary one's health, " + where)
						assert_eq(a.damage, b.damage, "and damage, " + where)
	assert_gt(compared, 100, "chambers compared")
	assert_gt(met, 0, "some of them with a champion")


# --- R2 ------------------------------------------------------------------------


func test_r2_tougher() -> void:
	var area: AreaDef = Content.area(Content.area_ids()[0])
	for kind: StringName in [&"slime", &"goblin", &"ogre", &"deep_horror"]:
		var level: int = 9
		var champion: Combatant = _a_champion(kind, level, area, 3)
		assert_not_null(champion, "%s crowned" % kind)
		if champion == null:
			continue
		var plain := Combatant.from_monster(Content.monster(kind), level, champion.id)
		assert_eq(champion.max_health, plain.max_health * 4, "%s: four times the health" % kind)
		assert_eq(champion.health, champion.max_health, "%s: and full" % kind)
		assert_eq(champion.damage, roundi(plain.damage * 1.4), "%s: 1.4 times the damage" % kind)
		assert_eq(champion.armor, plain.armor, "%s: the rest as its kind" % kind)
		assert_eq(
			champion.attack_interval_ticks, plain.attack_interval_ticks, "%s: its pace" % kind
		)


# --- R3 ------------------------------------------------------------------------


## A simulation of seed 6 in its first fight, the first monster of it crowned or not.
func _in_a_fight(crowned: bool) -> Simulation:
	var sim := Simulation.new(6)
	step_until(sim, func() -> bool: return sim.expedition.battle != null, 4000)
	sim.drain_events()
	sim.expedition.battle.monsters[0].champion = crowned
	return sim


func test_r3_worth_it() -> void:
	var told: Array[Dictionary] = []
	var kills: Array[int] = []
	for crowned: bool in [false, true]:
		var sim: Simulation = _in_a_fight(crowned)
		var run: Expedition = sim.expedition
		var dead: Combatant = run.battle.monsters[0]
		var before: int = run.mastery.kills(run.place)
		run._reward(dead)
		kills.append(run.mastery.kills(run.place) - before)
		var paid: Dictionary[SimEvent.Kind, int] = {}
		for e: SimEvent in run.drain_events():
			paid[e.kind] = paid.get(e.kind, 0) + e.amount
		told.append(paid)
	for kind: SimEvent.Kind in [SimEvent.Kind.XP_GAINED, SimEvent.Kind.GOLD_GAINED]:
		var what: String = SimEvent.Kind.keys()[kind]
		var plain: int = told[0].get(kind, 0)
		var champion: int = told[1].get(kind, 0)
		assert_gt(plain, 0, "its kind pays " + what)
		assert_eq(champion, plain * 5, "a champion five times the " + what)
	assert_eq(kills, [1, 1] as Array[int], "one kill each")
	# R5 lowered the pay from six times to five (docs/balance.md, "Champions (spec 248)").
	assert_eq(Champions.PAY_TIMES, 5, "the pay R5 measured")
	_check_drops()
	_check_finds()


## A champion always drops the area's resource, three times what its kind drops.
func _check_drops() -> void:
	var sim := Simulation.new(6)
	var run: Expedition = sim.expedition
	run._battle_key = Vector2i(3, 1)
	var slime: MonsterDef = Content.monster(&"slime")
	var plain: Array[int] = []
	var crowned_drops: Array[int] = []
	for crowned: bool in [false, true]:
		for i: int in 200:
			var dead := Combatant.from_monster(slime, 4, Expedition.FIRST_MONSTER_ID + i)
			dead.champion = crowned
			ResourceDrops.on_kill(run, dead, slime)
			for e: SimEvent in _of_kind(run.drain_events(), SimEvent.Kind.RESOURCE_GAINED):
				(crowned_drops if crowned else plain).append(e.amount)
	var once: int = ResourceDrops.amount_at(slime.size, 3)
	assert_between(plain.size(), 30, 100, "a slime drops some of the time")
	assert_eq(crowned_drops.size(), 200, "a champion always drops")
	assert_eq(crowned_drops.slice(0, 1), [once * 3] as Array[int], "three times as much")
	assert_eq(plain.slice(0, 1), [once] as Array[int], "as its kind's drop")


## A champion's kill rolls for its kind's charm and pet at ten times the chance.
func _check_finds() -> void:
	var sim := Simulation.new(7)
	var run: Expedition = sim.expedition
	var slime: MonsterDef = Content.monster(&"slime")
	var found: Dictionary[String, int] = {}
	for crowned: bool in [false, true]:
		for i: int in 30_000:
			var dead := Combatant.from_monster(slime, 1, Expedition.FIRST_MONSTER_ID + i % 4096)
			dead.champion = crowned
			run._tick = i
			CharmFinds.on_kill(run, dead, slime)
			PetFinds.on_kill(run, dead, slime)
			for e: SimEvent in run.drain_events():
				var key: String = "%s %s" % [SimEvent.Kind.keys()[e.kind], crowned]
				found[key] = found.get(key, 0) + 1
			sim.charms.restore({}, {})
			run.pets.restore([], &"")
	var charms_wanted: float = 30_000.0 / 50
	var charms: int = found.get("CHARM_FOUND true", 0)
	assert_true(absf(charms - charms_wanted) <= charms_wanted * 0.15, "charms: %s" % found)
	var pets_wanted: float = 30_000.0 / 30
	var pets: int = found.get("PET_FOUND true", 0)
	assert_true(absf(pets - pets_wanted) <= pets_wanted * 0.15, "pets: %s" % found)
	var plain_charms: int = found.get("CHARM_FOUND false", 0)
	assert_true(absf(plain_charms - 60.0) <= 60.0 * 0.4, "its kind's charms: %s" % found)


# --- R4 ------------------------------------------------------------------------


func test_r4_told() -> void:
	var sim := Simulation.new(2)
	var run: Expedition = sim.expedition
	var level: LabyrinthLevel = sim.labyrinth.level(1)
	# Every chamber of the first stage holds a champion first, by its flag alone.
	for index: int in level.chambers.size():
		var waiting: Array[Combatant] = run.chambers.monsters_in(1, index)
		if not waiting.is_empty():
			waiting[0].champion = true
	var events: Array[SimEvent] = []
	var fighting: Callable = func() -> bool: return run.battle != null
	assert_true(step_until(sim, fighting, 4000), "a fight begins")
	if run.battle == null:
		return
	for monster: Combatant in run.battle.monsters:
		if not monster.champion:
			monster.health = 1
	var champion: Combatant = run.battle.monsters[0]
	assert_true(champion.champion, "the first is the champion")
	var place: int = Content.monster_ids().find(champion.def_id)
	events.append_array(sim.drain_events())
	var started: int = _of_kind(events, SimEvent.Kind.ENCOUNTER_STARTED).size()
	assert_eq(started, 1, "the encounter began")
	var met: Array[SimEvent] = _of_kind(events, SimEvent.Kind.CHAMPION_MET)
	assert_eq(met.size(), 1, "one champion met")
	if met.size() == 1:
		assert_eq([met[0].source_id, met[0].amount], [champion.id, place], "the monster, its kind")
		var at: int = events.find(met[0])
		var began: int = events.find(_of_kind(events, SimEvent.Kind.ENCOUNTER_STARTED)[0])
		assert_gt(at, began, "as the encounter begins")
	champion.health = 1
	var fought: Battle = run.battle
	var over: Callable = func() -> bool:
		events.append_array(sim.drain_events())
		return run.battle == null
	assert_true(step_until(sim, over, 3000), "the fight ends")
	events.append_array(sim.drain_events())
	var slain: Array[SimEvent] = _of_kind(events, SimEvent.Kind.CHAMPION_SLAIN)
	assert_eq(slain.size(), 1, "its death told once")
	if slain.size() == 1:
		assert_eq([slain[0].source_id, slain[0].amount], [champion.id, place], "the same monster")
	var died: int = 0
	for e: SimEvent in _of_kind(events, SimEvent.Kind.DIED):
		if e.source_id >= Expedition.FIRST_MONSTER_ID:
			died += 1
	assert_eq(died, fought.monsters.size(), "every monster died, the ordinary ones told as none")
	assert_gt(died, 1, "ordinary ones among them")


# --- R6 ------------------------------------------------------------------------


## The first chamber on stages 2 to 9 of [param sim] that holds a champion waiting, as
## Vector2i(stage, index); (0, -1) if none does.
static func _champions_chamber(sim: Simulation) -> Vector2i:
	for stage: int in range(2, 10):
		for index: int in sim.labyrinth.level(stage).chambers.size():
			if _champions(sim.expedition.chambers.monsters_in(stage, index)) > 0:
				return Vector2i(stage, index)
	return Vector2i(0, -1)


## The champion waiting in chamber [param key] of [param sim], or null.
static func _champion_in(sim: Simulation, key: Vector2i) -> Combatant:
	for monster: Combatant in sim.expedition.chambers.monsters_in(key.x, key.y):
		if monster.champion:
			return monster
	return null


func test_r6_saved() -> void:
	var data: Dictionary = _through_json(Simulation.new(8).to_save())
	data["last_stable_depth"] = 6
	data["deepest_depth"] = 6
	data["target_depth"] = 6
	var first: Simulation = Simulation.from_save(data)
	assert_not_null(first, "a save on stage 6 loads")
	if first == null:
		return
	var key: Vector2i = _champions_chamber(first)
	assert_gt(key.y, -1, "a champion waits on some stage")
	if key.y < 0:
		return
	var waiting: Combatant = _champion_in(first, key)
	var loaded: Simulation = Simulation.from_save(_through_json(first.to_save()))
	var again: Combatant = _champion_in(loaded, key)
	assert_not_null(again, "waiting: a champion after the load")
	if again != null:
		var after: Array = [again.id, again.def_id, again.max_health, again.damage]
		var saved: Array = [waiting.id, waiting.def_id, waiting.max_health, waiting.damage]
		assert_eq(after, saved, "the same one")
	var run: Expedition = first.expedition
	run.depth = key.x
	run._start_battle(first.labyrinth.level(key.x).chambers[key.y])
	assert_eq(_champions(run.battle.monsters), 1, "fighting it")
	var mid_fight: Simulation = Simulation.from_save(_through_json(first.to_save()))
	assert_not_null(_champion_in(mid_fight, key), "fighting: a champion after the load")
	assert_false(JSON.stringify(first.to_save()).contains("champion"), "the save is as it was")
	var old: Dictionary = _through_json(Simulation.new(8).to_save())
	assert_eq(Simulation.save_problems(old), PackedStringArray(), "an older save loads")
