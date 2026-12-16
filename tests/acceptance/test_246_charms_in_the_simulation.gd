extends PlayFixture
## Acceptance tests for specs/246-charms-in-the-simulation/spec.md, one per requirement (R7's
## `--charms` is tools/tests/godot/test_246_sim_charms.py; its measured tables are the pull
## request's and docs/balance.md's).

## The charms by order, as R2 lists them.
const CHARM_IDS: Array[StringName] = [
	&"jelly_bead",
	&"bat_ear",
	&"silk_knot",
	&"goblin_coin",
	&"mud_heart",
	&"hound_whistle",
	&"ogre_knuckle",
	&"knucklebone",
	&"ghoul_tooth",
	&"wraith_lantern",
	&"imp_cinder",
	&"beetle_shard",
	&"horror_eye",
]
## R2's table, by charm: [monster, trigger, chance, where it lands, what it does, the status (-1
## for none), seconds, the effect's multiplier or the status's amount, what grows, a rank's
## addition, and what else the trigger or effect holds].
const TABLE: Dictionary[StringName, Array] = {
	&"jelly_bead":
	[
		&"slime",
		AbilityDef.Trigger.IS_HIT,
		0.15,
		AbilityEffect.Lands.TARGET,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.SLOWED,
		3.0,
		1.4,
		CharmDef.Grows.CHANCE,
		0.05,
		{},
	],
	&"bat_ear":
	[
		&"cave_bat",
		AbilityDef.Trigger.IS_HIT,
		0.1,
		AbilityEffect.Lands.SELF,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.NIMBLE,
		2.0,
		0.5,
		CharmDef.Grows.CHANCE,
		0.03,
		{},
	],
	&"silk_knot":
	[
		&"spider",
		AbilityDef.Trigger.EVERY_NTH_STRIKE,
		1.0,
		AbilityEffect.Lands.TARGET,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.WEAKENED,
		3.0,
		0.8,
		CharmDef.Grows.SECONDS,
		0.5,
		{"trigger_every": 6},
	],
	&"goblin_coin":
	[
		&"goblin",
		AbilityDef.Trigger.KILLS,
		1.0,
		AbilityEffect.Lands.SELF,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.HASTED,
		3.0,
		0.75,
		CharmDef.Grows.SECONDS,
		0.5,
		{},
	],
	&"mud_heart":
	[
		&"mud_golem",
		AbilityDef.Trigger.FIGHT_STARTS,
		1.0,
		AbilityEffect.Lands.SELF,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.SHIELDED,
		8.0,
		0.08,
		CharmDef.Grows.POWER,
		0.02,
		{"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH},
	],
	&"hound_whistle":
	[
		&"clay_hound",
		AbilityDef.Trigger.FIGHT_STARTS,
		1.0,
		AbilityEffect.Lands.SELF,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.HASTED,
		4.0,
		0.7,
		CharmDef.Grows.SECONDS,
		1.0,
		{},
	],
	&"ogre_knuckle":
	[
		&"ogre",
		AbilityDef.Trigger.LANDS_CRIT,
		1.0,
		AbilityEffect.Lands.AROUND_TARGET,
		AbilityEffect.Does.DAMAGE,
		-1,
		0.0,
		0.5,
		CharmDef.Grows.POWER,
		0.125,
		{"radius": 1.5},
	],
	&"knucklebone":
	[
		&"skeleton",
		AbilityDef.Trigger.EVERY_NTH_STRIKE,
		1.0,
		AbilityEffect.Lands.TARGET,
		AbilityEffect.Does.DAMAGE,
		-1,
		0.0,
		1.5,
		CharmDef.Grows.POWER,
		0.125,
		{"trigger_every": 5, "on_strike": true},
	],
	&"ghoul_tooth":
	[
		&"ghoul",
		AbilityDef.Trigger.LANDS_HIT,
		0.1,
		AbilityEffect.Lands.SELF,
		AbilityEffect.Does.HEAL,
		-1,
		0.0,
		0.02,
		CharmDef.Grows.POWER,
		0.005,
		{"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH},
	],
	&"wraith_lantern":
	[
		&"wraith",
		AbilityDef.Trigger.FALLS_BELOW,
		1.0,
		AbilityEffect.Lands.SELF,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.UNTOUCHABLE,
		2.0,
		0.0,
		CharmDef.Grows.SECONDS,
		0.5,
		{"trigger_share": 0.3, "once_per_fight": true},
	],
	&"imp_cinder":
	[
		&"fire_imp",
		AbilityDef.Trigger.LANDS_HIT,
		0.12,
		AbilityEffect.Lands.TARGET,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.BURNING,
		3.0,
		0.3,
		CharmDef.Grows.POWER,
		0.075,
		{"scale": AbilityEffect.Scale.FIGHTER_DAMAGE},
	],
	&"beetle_shard":
	[
		&"crystal_beetle",
		AbilityDef.Trigger.IS_HIT,
		0.15,
		AbilityEffect.Lands.TARGET,
		AbilityEffect.Does.DAMAGE,
		-1,
		0.0,
		0.6,
		CharmDef.Grows.POWER,
		0.15,
		{},
	],
	&"horror_eye":
	[
		&"deep_horror",
		AbilityDef.Trigger.LANDS_HIT,
		0.1,
		AbilityEffect.Lands.TARGET,
		AbilityEffect.Does.STATUS,
		AbilityEffect.Status.MARKED,
		4.0,
		1.2,
		CharmDef.Grows.CHANCE,
		0.02,
		{},
	],
}
## Rolls the chance is measured over in R3.
const ROLLS: int = 200_000
## The state hashes of new flat games of these seeds every 3000 ticks to 12,000, recorded on dev
## before spec 239 changed anything (test_239's): none of these runs finds a pet; some find a
## charm, and its part of the hash is set aside ([CharmsAside]).
## Re-recorded by spec 248, whose champions are tougher and pay more where a run meets one.
const RECORDED_HASHES: Dictionary = {
	1: [1891639802, 1711692409, 3266788520, 1004430653],
	2: [189178747, 557781661, 821011709, 3113117005],
	3: [2913317010, 2822645722, 1114044389, 542454052],
}
## The same of winding games, recorded alike.
const RECORDED_WINDING: Dictionary = {
	1: [357379815, 491836272, 573290404, 3511254241],
	2: [5812125, 4151154558, 326522466, 4064905246],
}
const CHARM_KINDS: Array[SimEvent.Kind] = [SimEvent.Kind.CHARM_FOUND, SimEvent.Kind.CHARM_WORN]


## A copy of charm [param id], changed by [param change].
func _charm_changed(id: StringName, change: Callable) -> CharmDef:
	var def: CharmDef = Content.charm(id).duplicate(true)
	def.ability = def.ability.duplicate(true)
	var effects: Array[AbilityEffect] = []
	for effect: AbilityEffect in def.ability.effects:
		effects.append(effect.duplicate())
	def.ability.effects = effects
	change.call(def)
	return def


## A new game of seed 7 with each of [param found] found [param times] times, stepped once.
func _sim_with(found: Array[StringName], times: int = 1) -> Simulation:
	var sim := Simulation.new(7)
	for id: StringName in found:
		for i: int in times:
			sim.charms.give(id)
	sim.step()
	sim.drain_events()
	return sim


## Steps [param sim] once and returns its CHARM_WORN events.
func _worn_events(sim: Simulation) -> Array[SimEvent]:
	sim.step()
	return _of_kind(sim.drain_events(), SimEvent.Kind.CHARM_WORN)


## What [param ability]'s charm grows by [param grows]: its chance, its effect's multiplier or
## status's amount, or its seconds.
static func _grown_by(ability: AbilityDef, grows: CharmDef.Grows) -> float:
	var effect: AbilityEffect = ability.effects[0]
	match grows:
		CharmDef.Grows.CHANCE:
			return ability.chance
		CharmDef.Grows.SECONDS:
			return effect.seconds
	return effect.amount if effect.does == AbilityEffect.Does.STATUS else effect.multiplier


## Every event of [param events] but the charms', as plain values.
func _without_charms(events: Array[SimEvent]) -> Array:
	var rows: Array = []
	for e: SimEvent in events:
		if e.kind not in CHARM_KINDS:
			rows.append([e.kind, e.tick, e.source_id, e.target_id, e.amount, e.flag])
	return rows


# --- R1 ------------------------------------------------------------------------


func test_r1_a_charm_is_data() -> void:
	assert_eq(Content.charm_ids(), CHARM_IDS, "the charms, by order then id")
	assert_eq(Content.KINDS[Content.Kind.CHARMS]["folder"], "charms", "a kind of content")
	for id: StringName in CHARM_IDS:
		assert_eq(Content.charm(id).validate(), PackedStringArray(), "%s is sound" % id)
	assert_null(Content.charm(&"no_such_charm"), "an unknown id finds nothing")
	var refused: Dictionary = {
		"description is empty": func(d: CharmDef) -> void: d.description = "",
		"monster: unknown monster 'nobody'": func(d: CharmDef) -> void: d.monster = &"nobody",
		"monster: 'cave_bat' drops bat_ear already":
		func(d: CharmDef) -> void: d.monster = &"cave_bat",
		"one_in 0 is below 1": func(d: CharmDef) -> void: d.one_in = 0,
		"ability is missing: a charm does something": func(d: CharmDef) -> void: d.ability = null,
		"ability is an action, not a passive":
		func(d: CharmDef) -> void: d.ability.kind = AbilityDef.Kind.ACTION,
		"ability: effects[0]: slowed amount 0.5 does nothing":
		func(d: CharmDef) -> void: d.ability.effects[0].amount = 0.5,
		"ability has 2 effects, not 1":
		func(d: CharmDef) -> void: d.ability.effects.append(d.ability.effects[0]),
		"ability has 0 effects, not 1": func(d: CharmDef) -> void: d.ability.effects.clear(),
		"per_rank is 0: a rank adds nothing": func(d: CharmDef) -> void: d.per_rank = 0.0,
		"ability: its id and display name are not the charm's":
		func(d: CharmDef) -> void: d.ability.id = &"other",
	}
	for problem: String in refused:
		var change: Callable = refused[problem]
		var problems: PackedStringArray = _charm_changed(&"jelly_bead", change).validate()
		assert_true(problems.has(problem), "refused: %s (%s)" % [problem, problems])
		if problem.begins_with("ability has 0"):
			continue  # an ability of no effects is refused by its own validate() too
		assert_eq(problems.size(), 1, "and nothing else: %s" % [problems])
	var named: PackedStringArray = (
		_charm_changed(&"jelly_bead", func(d: CharmDef) -> void: d.display_name = "").validate()
	)
	assert_true(named.has("display_name is empty"), "a name is wanted: %s" % [named])
	var high: CharmDef = _charm_changed(&"jelly_bead", func(d: CharmDef) -> void: d.per_rank = 0.3)
	var at_five: PackedStringArray = high.validate()
	assert_eq(at_five.size(), 1, "a chance over 1 at the highest rank: %s" % [at_five])
	if at_five.size() == 1:
		assert_true(at_five[0].begins_with("ability at rank 5: chance 1.35"), at_five[0])
	assert_eq(high.ability.validate(), PackedStringArray(), "though rank 1 is sound")
	assert_eq(Content.charm(&"jelly_bead").validate(), PackedStringArray(), "the copies left it")
	assert_almost_eq(Content.charm(&"jelly_bead").ability.effects[0].amount, 1.4, 0.0001)


# --- R2 ------------------------------------------------------------------------


func test_r2_thirteen_charms() -> void:
	var guarded: Array[StringName] = []
	for monster: StringName in Content.monster_ids():
		if not Content.monster(monster).guardian:
			guarded.append(monster)
	assert_eq(guarded.size(), CHARM_IDS.size(), "one charm for each monster that is no guardian")
	for i: int in CHARM_IDS.size():
		var id: StringName = CHARM_IDS[i]
		var def: CharmDef = Content.charm(id)
		var row: Array = TABLE[id]
		var monster: StringName = row[0]
		var grows: CharmDef.Grows = row[8]
		var trigger: AbilityDef.Trigger = row[1]
		assert_eq(def.monster, monster, "%s's monster" % id)
		assert_eq(Content.charm_of(monster), id, "%s is %s's" % [id, monster])
		assert_eq(def.one_in, 500, "%s: one in 500" % id)
		assert_eq(def.order, i + 1, "%s's order" % id)
		assert_eq(def.grows, grows, "%s grows" % id)
		assert_almost_eq(def.per_rank, row[9] as float, 0.00001, "%s's rank adds" % id)
		var ability: AbilityDef = def.ability
		assert_eq([ability.id, ability.display_name], [id, def.display_name], "named for it")
		assert_eq(ability.kind, AbilityDef.Kind.PASSIVE, "%s is a passive" % id)
		assert_eq(ability.trigger, trigger, "%s's trigger" % id)
		assert_almost_eq(ability.chance, row[2] as float, 0.00001, "%s's chance" % id)
		var effect: AbilityEffect = ability.effects[0]
		assert_eq([effect.lands, effect.does], [row[3], row[4]], "%s: where and what" % id)
		if (row[5] as int) >= 0:
			assert_eq(effect.status, row[5] as int, "%s's status" % id)
			assert_almost_eq(effect.seconds, row[6] as float, 0.00001, "%s's seconds" % id)
		var power: float = effect.amount if (row[5] as int) >= 0 else effect.multiplier
		if effect.status != AbilityEffect.Status.UNTOUCHABLE:
			assert_almost_eq(power, row[7] as float, 0.00001, "%s's strength" % id)
		var extra: Dictionary = row[10]
		for field: String in extra:
			var held: Variant = ability.get(field) if field in ability else effect.get(field)
			var wanted: Variant = extra[field]
			assert_eq(str(held), str(wanted), "%s's %s" % [id, field])
		assert_eq(Content.charm(id).description.countn("%"), 0, "%s: no number" % id)
		_check_it_lands(id)
	assert_eq(Content.charm_of(&"slime_king"), &"", "a guardian has none")
	assert_eq(Content.charm_of(&"nobody"), &"", "nor an unknown monster")


## A made fight of a knight wearing charm [param id] at rank 1, with a cleric beside it, against
## three monsters made for the charm's trigger: the charm is used, by the knight, and what its
## effect does lands as its effect says.
func _check_it_lands(id: StringName) -> void:
	var def: CharmDef = Content.charm(id)
	var stats: Dictionary = {"max_health": 100_000, "damage": 6}
	match def.ability.trigger:
		AbilityDef.Trigger.KILLS:
			stats = {"max_health": 30, "damage": 1}
		AbilityDef.Trigger.FALLS_BELOW:
			stats = {"max_health": 100_000, "damage": 60}
	var knight := Combatant.from_hero(Content.hero_class(&"knight"), 10, 1)
	knight.abilities.append(def.ability_at(1))
	if def.ability.trigger == AbilityDef.Trigger.LANDS_CRIT:
		knight.crit_chance = 1.0
	var heroes: Array[Combatant] = [knight]
	if def.ability.trigger != AbilityDef.Trigger.FALLS_BELOW:
		heroes.append(Combatant.from_hero(Content.hero_class(&"cleric"), 10, 2))
	var monster: MonsterDef = make_monster_def(stats)
	var monsters: Array[Combatant] = []
	for i: int in 3:
		monsters.append(Combatant.from_monster(monster, 1, Expedition.FIRST_MONSTER_ID + i))
	var battle := Battle.new(heroes, monsters, 0.0, 12.0, true, SimRng.new(5))
	var events: Array[SimEvent] = []
	while battle.tick < Battle.MAX_TICKS and battle.result() == Battle.Result.ONGOING:
		battle.step()
		events.append_array(battle.drain_events())
	var used: SimEvent = null
	for e: SimEvent in _of_kind(events, SimEvent.Kind.ABILITY_USED, knight.id):
		if e.ability_id == id:
			used = e
			break
	assert_not_null(used, "%s is used in a fight" % id)
	if used == null:
		return
	var effect: AbilityEffect = def.ability.effects[0]
	var after: Array[SimEvent] = []
	for e: SimEvent in events.slice(events.find(used) + 1):
		if e.tick == used.tick:
			after.append(e)
	var on: int = knight.id if effect.lands == AbilityEffect.Lands.SELF else used.target_id
	match effect.does:
		AbilityEffect.Does.STATUS:
			var began: SimEvent = null
			for e: SimEvent in _of_kind(after, SimEvent.Kind.STATUS_BEGAN, knight.id):
				if e.ability_id == id and e.status == effect.status and e.target_id == on:
					began = e
			assert_not_null(began, "%s: its status lands on %d" % [id, on])
			if began != null:
				var ticks: int = Combatant.seconds_to_ticks(effect.seconds)
				assert_eq(began.amount, ticks, "%s: for %s s" % [id, effect.seconds])
		AbilityEffect.Does.DAMAGE:
			var hits: Array[SimEvent] = _of_kind(after, SimEvent.Kind.HIT, knight.id)
			var on_it: bool = hits.any(func(e: SimEvent) -> bool: return e.target_id == on)
			assert_true(on_it, "%s: a blow on the one it was used on" % id)
		AbilityEffect.Does.HEAL:
			var healed: Array[SimEvent] = _of_kind(after, SimEvent.Kind.HEALED, knight.id)
			assert_eq(healed.size(), 1, "%s: a heal" % id)
			if healed.size() == 1:
				assert_eq(healed[0].target_id, knight.id, "of the wearer")
				var most: int = roundi(knight.max_health * effect.multiplier)
				assert_lte(healed[0].amount, most, "of %d at most" % most)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_find() -> void:
	var rng := SimRng.new(11)
	var found: int = 0
	for i: int in ROLLS:
		if CharmFinds.rolls(rng, &"jelly_bead", Expedition.FIRST_MONSTER_ID + i % 4096, i, 500):
			found += 1
	var wanted: float = float(ROLLS) / 500
	assert_true(absf(found - wanted) <= wanted * 0.15, "%d in %d, near 1 in 500" % [found, ROLLS])
	var again: Dictionary[bool, int] = {}
	for tick: int in 300:
		var drop: bool = CharmFinds.rolls(rng, &"bat_ear", 4242, tick, 15)
		again[drop] = again.get(drop, 0) + 1
	assert_eq(again.size(), 2, "the same monster id on other ticks rolls anew: %s" % again)

	var sim := Simulation.new(3)
	var run: Expedition = sim.expedition
	var before: Dictionary[String, int] = run._rng.save_state()
	var king: MonsterDef = Content.monster(&"slime_king")
	for i: int in 20_000:
		var dead := Combatant.from_monster(king, 5, Expedition.FIRST_MONSTER_ID + i)
		run._tick = i
		CharmFinds.on_kill(run, dead, king)
	assert_eq(_of_kind(run.drain_events(), SimEvent.Kind.CHARM_FOUND).size(), 0, "a guardian")
	assert_eq(sim.charms.found(), [] as Array[StringName], "drops none")
	var slime: MonsterDef = Content.monster(&"slime")
	var finds: Array[SimEvent] = []
	var kills: int = 0
	for i: int in 40_000:
		var dead := Combatant.from_monster(slime, 1, Expedition.FIRST_MONSTER_ID + i % 4096)
		run._tick = 50_000 + i
		CharmFinds.on_kill(run, dead, slime)
		var told: Array[SimEvent] = _of_kind(run.drain_events(), SimEvent.Kind.CHARM_FOUND)
		finds.append_array(told)
		if not told.is_empty():
			assert_eq(told[0].source_id, dead.id, "from the dead monster")
		if finds.size() < 15:
			kills = i + 1
	assert_eq(finds.size(), 15, "found 15 times, then never again (%d kills)" % kills)
	var ranks: Array[int] = []
	for e: SimEvent in finds:
		ranks.append(e.amount)
		assert_eq(e.target_id, 0, "the charm's place: Jelly Bead")
	assert_eq(ranks, [1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4, 5] as Array[int], "its rank now")
	assert_eq(sim.charms.finds(&"jelly_bead"), 15, "every find counted")
	assert_eq(sim.charms.found(), [&"jelly_bead"] as Array[StringName], "only its own")
	assert_eq(sim.charms.worn_by(&"knight"), &"", "not worn")
	assert_eq(run._rng.save_state(), before, "no other stream is drawn from")
	assert_eq(Simulation.new(3).charms.found(), [] as Array[StringName], "a colony starts bare")
	_check_play_finds()


## In play, a kill of a monster whose charm is found reports it with the expedition's tick.
func _check_play_finds() -> void:
	var sim := Simulation.new(2)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	if not step_until(sim, fighting, 3000):
		return
	var battle: Battle = sim.expedition.battle
	# Every monster of the fight is one whose charm drops on every kill.
	for monster: Combatant in battle.monsters:
		monster.health = 1
	var def: CharmDef = Content.charm(Content.charm_of(battle.monsters[0].def_id))
	def.one_in = 1
	var events: Array[SimEvent] = []
	for i: int in 600:
		sim.step()
		events.append_array(sim.drain_events())
		if sim.expedition.battle == null:
			break
	def.one_in = 500
	var found: Array[SimEvent] = _of_kind(events, SimEvent.Kind.CHARM_FOUND)
	assert_gt(found.size(), 0, "a kill in play finds")
	assert_eq(sim.charms.finds(def.id), found.size(), "each counted")
	for e: SimEvent in found:
		var dead: Combatant = battle.combatant(e.source_id)
		assert_eq(Content.charm_ids()[e.target_id], Content.charm_of(dead.def_id), "its own kind's")


# --- R4 ------------------------------------------------------------------------


func test_r4_ranks() -> void:
	var finds: Array[int] = [0, 1, 2, 3, 5, 6, 9, 10, 14, 15, 99]
	var ranks: Array[int] = []
	for count: int in finds:
		ranks.append(CharmDef.rank_at(count))
	assert_eq(ranks, [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5] as Array[int], "a rank by finds in all")
	var needed: Array[int] = []
	for rank: int in range(0, 6):
		needed.append(CharmDef.finds_for(rank))
	assert_eq(needed, [0, 1, 3, 6, 10, 15] as Array[int], "the finds each rank is reached at")
	assert_eq(CharmDef.HIGHEST_RANK, 5)
	var sim := Simulation.new(4)
	var given: Array[bool] = []
	var seen: Array[int] = []
	for i: int in 16:
		given.append(sim.charms.give(&"ogre_knuckle"))
		seen.append(sim.charms.rank(&"ogre_knuckle"))
	assert_eq(given.count(true), 15, "fifteen finds")
	assert_false(given[15], "none past fifteen")
	assert_eq(seen, [1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4, 5, 5] as Array[int], "ranks")
	assert_eq(sim.charms.finds(&"ogre_knuckle"), 15)
	assert_false(sim.charms.give(&"no_such_charm"), "an unknown charm is not found")
	assert_eq(sim.charms.rank(&"bat_ear"), 0, "0 while not found")
	for id: StringName in CHARM_IDS:
		var def: CharmDef = Content.charm(id)
		var row: Array = TABLE[id]
		var base: float = _grown_by(def.ability, def.grows)
		var stored: float = base
		for rank: int in range(1, CharmDef.HIGHEST_RANK + 1):
			var at: AbilityDef = def.ability_at(rank)
			var wanted: float = base + (row[9] as float) * (rank - 1)
			assert_almost_eq(_grown_by(at, def.grows), wanted, 0.00001, "%s at %d" % [id, rank])
			assert_eq(at.validate(), PackedStringArray(), "%s at %d is sound" % [id, rank])
			assert_true(def.ability_at(rank) == at, "%s at %d is kept" % [id, rank])
			assert_eq([at.id, at.trigger], [id, def.ability.trigger], "the same trick")
		assert_eq(_grown_by(def.ability, def.grows), stored, "%s's own is unchanged" % id)


# --- R5 ------------------------------------------------------------------------


func test_r5_worn() -> void:
	var sim: Simulation = _sim_with([&"jelly_bead", &"bat_ear"])
	var benched := Hero.new(5, Content.hero_class(&"ranger"))
	benched.upgrades = sim.upgrades
	sim.party.bench.append(benched)
	sim.charms.wear(&"knight", &"jelly_bead")
	assert_eq(sim.charms.worn_by(&"knight"), &"", "on the next step")
	var events: Array[SimEvent] = _worn_events(sim)
	assert_eq(sim.charms.worn_by(&"knight"), &"jelly_bead", "worn")
	assert_eq(sim.charms.wearer(&"jelly_bead"), &"knight", "by the knight")
	assert_eq(_rows(events), [[1, 0]], "told: the knight's id, the charm's place")
	sim.charms.wear(&"knight", &"bat_ear")
	events = _worn_events(sim)
	assert_eq(_rows(events), [[1, 1]], "another in its place")
	assert_eq(sim.charms.wearer(&"jelly_bead"), &"", "the first is free again")
	sim.charms.wear(&"rogue", &"bat_ear")
	events = _worn_events(sim)
	assert_eq(_rows(events), [[1, -1], [2, 1]], "taken from the knight, told first")
	assert_eq(sim.charms.worn_by(&"knight"), &"", "the knight wears none")
	assert_eq(sim.charms.worn_by(&"rogue"), &"bat_ear", "the rogue wears it")
	sim.charms.wear(&"ranger", &"bat_ear")
	events = _worn_events(sim)
	assert_eq(_rows(events), [[2, -1], [-1, 1]], "a benched hero wears one: -1 for its id")
	assert_eq(sim.charms.wearer(&"bat_ear"), &"ranger")
	sim.charms.wear(&"ranger", &"")
	events = _worn_events(sim)
	assert_eq(_rows(events), [[-1, -1]], "taken off")
	assert_eq(sim.charms.wearer(&"bat_ear"), &"", "worn by none")
	sim.charms.wear(&"mage", &"jelly_bead")
	_worn_events(sim)
	var refusals: Dictionary = {
		"an unknown class": [&"nobody", &"bat_ear"],
		"a class not recruited": [&"tinker", &"bat_ear"],
		"an unfound charm": [&"knight", &"horror_eye"],
		"an unknown charm": [&"knight", &"no_such_charm"],
		"the one that hero wears": [&"mage", &"jelly_bead"],
		"none, for a hero wearing none": [&"cleric", &""],
	}
	for refused: String in refusals:
		var asked: Array = refusals[refused]
		sim.charms.wear(asked[0] as StringName, asked[1] as StringName)
		assert_eq(_worn_events(sim).size(), 0, "%s changes nothing" % refused)
	assert_eq(sim.charms.worn_by(&"mage"), &"jelly_bead", "the mage wears it still")
	assert_eq(sim.charms.wearer(&"bat_ear"), &"", "and the bat ear is free")
	assert_eq(sim.charms.worn_by(&"tinker"), &"", "nothing on a class not recruited")


## [source, target] of each of [param events].
static func _rows(events: Array[SimEvent]) -> Array:
	var rows: Array = []
	for e: SimEvent in events:
		rows.append([e.source_id, e.target_id])
	return rows


# --- R6 ------------------------------------------------------------------------


func test_r6_in_a_fight() -> void:
	var sim: Simulation = _sim_with([&"mud_heart", &"hound_whistle"])
	raise_party(sim, 20)
	var knight: Hero = sim.party.heroes[0]
	var points: int = knight.talent_points()
	var talents: Array[StringName] = knight.talents()
	sim.charms.wear(&"knight", &"mud_heart")
	sim.step()
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	if not step_until(sim, fighting, 3000):
		return
	var battle: Battle = sim.expedition.battle
	var fighter: Combatant = battle.combatant(knight.id)
	var loadout: Array[AbilityDef] = knight.combatant().abilities
	assert_gt(loadout.size(), 0, "the knight has a loadout")
	assert_eq(fighter.abilities.size(), loadout.size() + 1, "and one more")
	assert_eq(fighter.abilities.slice(0, loadout.size()), loadout, "its loadout first")
	var worn: AbilityDef = fighter.abilities.back()
	assert_eq(worn.id, &"mud_heart", "the charm last")
	assert_true(worn == Content.charm(&"mud_heart").ability_at(1), "at its rank")
	for other: Combatant in battle.heroes:
		if other != fighter:
			assert_false(other.abilities.has(worn), "on the wearer only")
	assert_eq(knight.talents(), talents, "no talent")
	assert_eq(knight.talent_points(), points, "takes no point")
	assert_false(AbilityTree.open(knight.def(), talents).has(&"mud_heart"), "in no tree")
	assert_null(Content.ability(&"mud_heart"), "and no ability of the data's")

	for i: int in 5:
		sim.charms.give(&"mud_heart")
	sim.charms.wear(&"knight", &"hound_whistle")
	sim.charms.wear(&"rogue", &"mud_heart")
	sim.step()
	assert_true(sim.expedition.battle == battle, "the same fight")
	var kept: AbilityDef = fighter.abilities.back()
	assert_true(kept == worn, "keeps the charm and rank it began with")
	var rogue_then: AbilityDef = battle.combatant(sim.party.heroes[1].id).abilities.back()
	assert_ne(rogue_then.id, &"mud_heart", "and a hero who put one on fights on without it")
	end_fight(sim)
	sim.step()
	if not step_until(sim, fighting, 3000):
		return
	var next: Battle = sim.expedition.battle
	var rogue: Combatant = next.combatant(sim.party.heroes[1].id)
	var whistle: AbilityDef = next.combatant(knight.id).abilities.back()
	assert_eq(whistle.id, &"hound_whistle", "the next fight")
	var heart: AbilityDef = rogue.abilities.back()
	assert_true(heart == Content.charm(&"mud_heart").ability_at(3), "at its new rank")
	_check_events_carry_the_id(sim, rogue)


## The rogue's shield, as the fight under way in [param sim] starts, is told with the charm's id.
func _check_events_carry_the_id(sim: Simulation, rogue: Combatant) -> void:
	sim.drain_events()
	sim.step()
	var began: Array[SimEvent] = _of_kind(sim.drain_events(), SimEvent.Kind.STATUS_BEGAN, rogue.id)
	assert_eq(began.size(), 1, "the charm shields the rogue as the fight starts")
	if began.size() == 1:
		assert_eq(began[0].ability_id, &"mud_heart", "its events carry the charm's id")
		assert_eq(began[0].status, AbilityEffect.Status.SHIELDED)
		var shield: CombatStatus = rogue.status(AbilityEffect.Status.SHIELDED)
		var most: int = roundi(rogue.max_health * 0.12)
		assert_almost_eq(shield.amount, float(most), 1.0, "12% of its health at rank 3")


# --- R8 ------------------------------------------------------------------------


func test_r8_saved_and_old_saves_load() -> void:
	var sim: Simulation = _sim_with([&"bat_ear"], 4)
	sim.charms.give(&"jelly_bead")
	sim.charms.wear(&"rogue", &"bat_ear")
	sim.step()
	var data: Dictionary = sim.to_save()
	var version: int = data["version"]
	assert_eq(version, 13, "the version stays")
	var saved: Dictionary = data["charms"]
	var wanted: Dictionary = {
		"finds": {"jelly_bead": 1, "bat_ear": 4}, "worn": {"rogue": "bat_ear"}
	}
	assert_eq(saved, wanted, "the charms saved")
	var loaded: Simulation = Simulation.from_save(_through_json(data))
	assert_not_null(loaded, "it loads")
	if loaded != null:
		assert_eq(loaded.charms.finds(&"bat_ear"), 4, "the finds")
		assert_eq(loaded.charms.rank(&"bat_ear"), 2, "so the rank")
		assert_eq(loaded.charms.worn_by(&"rogue"), &"bat_ear", "who wears what")
		var again: Dictionary = _through_json(loaded.to_save())["charms"]
		var first: Dictionary = _through_json(data)["charms"]
		assert_eq(again, first, "and saved again alike")
	var old: Dictionary = _through_json(data)
	old.erase("charms")
	var none: Simulation = Simulation.from_save(old)
	assert_not_null(none, "a save without charms loads")
	if none != null:
		assert_eq(none.charms.found(), [] as Array[StringName], "with none found")
		assert_eq(none.charms.worn_by(&"rogue"), &"", "and none worn")
	var refusals: Dictionary = {
		"charms.finds.nope: unknown charm 'nope'": {"finds": {"nope": 1}, "worn": {}},
		"charms.finds.bat_ear: 0 finds is outside 1 to 15": {"finds": {"bat_ear": 0}, "worn": {}},
		"charms.finds.bat_ear: 16 finds is outside 1 to 15": {"finds": {"bat_ear": 16}, "worn": {}},
		"charms.worn.nobody: unknown class 'nobody'":
		{"finds": {"bat_ear": 1}, "worn": {"nobody": "bat_ear"}},
		"charms.worn.rogue: 'jelly_bead' is not found":
		{"finds": {"bat_ear": 1}, "worn": {"rogue": "jelly_bead"}},
		"charms.worn.mage: 'bat_ear' is worn by rogue too":
		{"finds": {"bat_ear": 1}, "worn": {"rogue": "bat_ear", "mage": "bat_ear"}},
		"charms.worn.rogue: unknown charm 'nope'": {"finds": {}, "worn": {"rogue": "nope"}},
		"charms: not a dictionary of finds and worn": [],
		"charms.finds: missing or not a dictionary of counts": {"worn": {}},
		"charms.worn: missing or not a dictionary of charms by class": {"finds": {}},
	}
	for problem: String in refusals:
		var bad: Dictionary = _through_json(data)
		bad["charms"] = refusals[problem]
		assert_eq(Simulation.save_problems(bad), PackedStringArray([problem]), problem)
		assert_null(Simulation.from_save(bad), "refused: " + problem)


# --- R9 ------------------------------------------------------------------------


func test_r9_no_charm_no_change() -> void:
	_check_recorded(RECORDED_HASHES, Labyrinth.Shape.FLAT)
	_check_recorded(RECORDED_WINDING, Labyrinth.Shape.WINDING)
	var plain := Simulation.new(5)
	var keeping := Simulation.new(5)
	for id: StringName in CHARM_IDS:
		keeping.charms.give(id)
	var plain_events: Array = []
	var keeping_events: Array = []
	for i: int in 9000:
		plain.step()
		keeping.step()
		plain_events.append_array(_without_charms(plain.drain_events()))
		keeping_events.append_array(_without_charms(keeping.drain_events()))
		if plain.tick % 1500 != 0:
			continue
		var run_hash: int = hash(plain.expedition.hash_parts())
		assert_eq(hash(keeping.expedition.hash_parts()), run_hash, "the expedition's hash")
		assert_eq(hash(keeping.party.hash_parts()), hash(plain.party.hash_parts()), "the party's")
	assert_gt(plain_events.size(), 1000, "the run fought")
	assert_eq(keeping_events, plain_events, "every fight, reward and place as it was")
	assert_ne(keeping.state_hash(), plain.state_hash(), "a charm found adds a part")
	var worn := Simulation.new(5)
	worn.charms.give(&"bat_ear")
	worn.charms.wear(&"knight", &"bat_ear")
	worn.step()
	var found_only := Simulation.new(5)
	found_only.charms.give(&"bat_ear")
	found_only.step()
	assert_ne(worn.state_hash(), found_only.state_hash(), "a charm worn adds a part")


## New games of [param shape], one for each seed of [param recorded], hash as recorded: those
## that find no charm as they are, and those that find one with the charms set aside, which then
## holds only because what they found changed nothing else.
func _check_recorded(recorded: Dictionary, shape: Labyrinth.Shape) -> void:
	for seed_value: int in recorded:
		var sim := Simulation.new(seed_value, shape)
		var hashes: Array = []
		var found: int = 0
		for i: int in 12_000:
			sim.step()
			found += _of_kind(sim.drain_events(), SimEvent.Kind.CHARM_FOUND).size()
			if sim.tick % 3000 != 0:
				continue
			var without: int = CharmsAside.state_hash(sim)
			hashes.append(without)
			var moved: bool = sim.state_hash() != without
			assert_eq(moved, sim.charms.any(), "seed %d: moved only by a charm found" % seed_value)
			assert_eq(sim.charms.wearers(), [] as Array[StringName], "and none worn")
		var before: Array = recorded[seed_value]
		var told: String = "seed %d, %d charms found, hashes as before" % [seed_value, found]
		assert_eq(hashes, before, told)


# --- R10 -----------------------------------------------------------------------


func test_r10_the_screen_does_not_mind() -> void:
	_sim = winding_simulation(3)
	raise_party(_sim, 6)
	var wearing: Dictionary[StringName, StringName] = {
		&"knight": &"beetle_shard",
		&"rogue": &"knucklebone",
		&"mage": &"imp_cinder",
		&"cleric": &"mud_heart",
	}
	var names: Array[String] = []
	for class_id: StringName in wearing:
		var id: StringName = wearing[class_id]
		names.append(Content.charm(id).display_name)
		for i: int in 15:
			_sim.charms.give(id)
		_sim.charms.wear(class_id, id)
	_sim.step()
	_build_hud()
	_hear_events()
	_frame_parts = [_fx.advance, _hud.advance]
	var started: bool = false
	var ended: bool = false
	var named: int = 0
	var unnumbered: int = 0
	for i: int in LIMIT_TICKS_3_MIN * FRAMES_PER_TICK:
		var events: Array[SimEvent] = _play_frame()
		if _has(events, SimEvent.Kind.ENCOUNTER_STARTED) and not started:
			started = true
			for monster: Combatant in _sim.expedition.battle.monsters:
				monster.max_health *= 8
				monster.health = monster.max_health
		for text: Node in _world.fx.nodes(&"ability_name"):
			if (text as FxText).text in names:
				named += 1
		unnumbered += _unnumbered(events)
		if started and _has(events, SimEvent.Kind.ENCOUNTER_ENDED):
			ended = true
			break
	assert_true(ended, "a fight is fought to its end")
	var used: Dictionary[StringName, int] = {}
	for e: SimEvent in _of_kind(_events, SimEvent.Kind.ABILITY_USED):
		if Content.charm(e.ability_id) != null:
			used[e.ability_id] = used.get(e.ability_id, 0) + 1
	for id: StringName in [&"beetle_shard", &"knucklebone", &"mud_heart"]:
		var times: int = used.get(id, 0)
		assert_gt(times, 0, "%s was used in the fight: %s" % [id, used])
	assert_eq(named, 0, "no charm is named over its wearer")
	assert_eq(unnumbered, 0, "each of a charm's blows shows its number")
	var tally: Tally = _hud.tally.tally
	var knight: int = _sim.party.heroes[0].id
	var rogue: int = _sim.party.heroes[1].id
	var knight_lines: Dictionary = tally.by_ability(
		knight, Tally.Measure.DAMAGE, Tally.Span.SESSION
	)
	var rogue_lines: Dictionary = tally.by_ability(rogue, Tally.Measure.DAMAGE, Tally.Span.SESSION)
	assert_gt(knight_lines.get("Beetle Shard", 0) as int, 0, "the Tally credits Beetle Shard")
	assert_gt(rogue_lines.get("Knucklebone", 0) as int, 0, "and Knucklebone, by name")
	var dealt: Dictionary[int, int] = {}
	for event: SimEvent in _of_kind(_events, SimEvent.Kind.HIT):
		if event.source_id >= 0 and event.source_id < Expedition.FIRST_MONSTER_ID:
			dealt[event.source_id] = dealt.get(event.source_id, 0) + event.amount
	for hero: Hero in _sim.party.heroes:
		var counted: int = tally.value(hero.id, Tally.Measure.DAMAGE, Tally.Span.SESSION)
		var own: int = dealt.get(hero.id, 0)
		assert_eq(counted, own, "hero %d is credited its own" % hero.id)
	assert_push_error_count(0, "nothing logged as an error")
	assert_engine_error_count(0, "no engine error")


## How many of [param events]' blows by a hero, heard as they happen, show no damage number
## over the one struck.
func _unnumbered(events: Array[SimEvent]) -> int:
	var missing: int = 0
	for event: SimEvent in _of_kind(events, SimEvent.Kind.HIT):
		if event.source_id >= Expedition.FIRST_MONSTER_ID or not _world.may_animate(event):
			continue
		var shown: bool = false
		for text: FxText in _fx.texts():
			shown = shown or (text.over_id == event.target_id and text.kind == &"damage")
		missing += 0 if shown else 1
	return missing
