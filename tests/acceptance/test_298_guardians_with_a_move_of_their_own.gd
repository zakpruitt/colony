extends MainFixture
## Acceptance tests for specs/298-guardians-with-a-move-of-their-own/spec.md, one per requirement.
## R5 is in tools/tests/godot/test_328_the_game_by_the_hour.py; R7 is the reviewer's.

const SIGNATURES: Dictionary[StringName, StringName] = {
	&"slime_king": &"royal_slam",
	&"clay_colossus": &"quake",
	&"bone_lord": &"grave_chill",
	&"deep_maw": &"ember_breath",
}
## The abilities of ordinary monsters (spec 308), listed with the signatures.
const TRICKS: Array[StringName] = [&"club_sweep", &"ember_spit", &"web", &"wither"]
## What each signature does by R3's table: its wind-up in seconds, whether its blow and its status
## reach only the heroes within NEAR tiles (true) or every hero (false), and the status.
const TOLD: Dictionary[StringName, Dictionary] = {
	&"royal_slam":
	{"windup": 1.5, "hits_near": true, "near": true, "status": AbilityEffect.Status.SLOWED},
	&"quake":
	{"windup": 2.0, "hits_near": false, "near": true, "status": AbilityEffect.Status.STUNNED},
	&"grave_chill":
	{"windup": 1.5, "hits_near": false, "near": false, "status": AbilityEffect.Status.WEAKENED},
	&"ember_breath": {"windup": 1.5, "near": false, "status": AbilityEffect.Status.BURNING},
}
const NEAR: float = 2.0
const GUARDIAN_ID: int = Expedition.FIRST_MONSTER_ID
const FIGHT_SECONDS: float = 60.0
## The state hash of [method _shallow_run], every 2,000 ticks, before a monster had abilities.
## Its three stages became one with spec 308, whose Spider has a trick from the second on.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const SHALLOW_HASHES: Array[int] = [4041955287, 2809446830, 523740497]

# --- Helpers -------------------------------------------------------------------


## A fight of the four starting classes, unable to fall and with no abilities of their own, against
## [param def].
func _held_fight(def: MonsterDef) -> Battle:
	var heroes: Array[Combatant] = []
	for class_id: StringName in Party.STARTING_CLASSES:
		var hero: Combatant = Combatant.from_hero(
			Content.hero_class(class_id), def.base_level, heroes.size() + 1
		)
		hero.max_health = 10_000_000
		hero.health = hero.max_health
		heroes.append(hero)
	var monsters: Array[Combatant] = [Combatant.from_monster(def, def.base_level, GUARDIAN_ID)]
	return Battle.new(heroes, monsters, 0.0, 17.0, true, SimRng.new(298).fork("battle"))


## The events of [param ticks] ticks of [param battle], or until it ends.
func _stepped_events(battle: Battle, ticks: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in ticks:
		if battle.result() != Battle.Result.ONGOING:
			break
		battle.step()
		events.append_array(battle.drain_events())
	return events


## The events of [param events] that are of [param kind] and from the guardian.
func _from_guardian(events: Array[SimEvent], kind: SimEvent.Kind) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for event: SimEvent in events:
		if event.kind == kind and event.source_id == GUARDIAN_ID:
			found.append(event)
	return found


## Steps [param battle] until the guardian winds a signature up; that ABILITY_STARTED, or null.
func _until_started(battle: Battle) -> SimEvent:
	for i: int in ticks_in(20.0):
		var started: Array[SimEvent] = _from_guardian(
			_stepped_events(battle, 1), SimEvent.Kind.ABILITY_STARTED
		)
		if not started.is_empty():
			return started[0]
	return null


## The state hash every 2,000 ticks of a party held on Mossy Hollow's first stage, where no
## monster has an ability.
func _shallow_run() -> Array[int]:
	var sim := Simulation.new(298)
	sim.set_auto_push(false)
	sim.set_target_depth(1)
	var hashes: Array[int] = []
	for i: int in 6000:
		sim.step()
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.ABILITY_USED:
				assert_lt(event.source_id, GUARDIAN_ID, "no monster there uses an ability")
		if i % 2000 == 1999:
			hashes.append(sim.state_hash())
	return hashes


# --- R1 ------------------------------------------------------------------------


func test_r1_a_monster_uses_its_abilities() -> void:
	var def: MonsterDef = Content.monster(&"slime").duplicate() as MonsterDef
	var plain: Array[SimEvent] = _stepped_events(_held_fight(def), ticks_in(5.0))
	assert_gt(_from_guardian(plain, SimEvent.Kind.HIT).size(), 0, "a slime strikes")
	assert_eq(_from_guardian(plain, SimEvent.Kind.ABILITY_STARTED).size(), 0, "and only that")

	def.max_health = 10_000_000
	def.abilities = [&"grave_chill"]
	var ability: AbilityDef = Content.ability(&"grave_chill")
	assert_not_null(ability, "the ability is found")
	if ability == null:
		return
	var battle: Battle = _held_fight(def)
	var events: Array[SimEvent] = _stepped_events(battle, ticks_in(ability.cooldown * 2.0))
	var started: Array[SimEvent] = _from_guardian(events, SimEvent.Kind.ABILITY_STARTED)
	var used: Array[SimEvent] = _from_guardian(events, SimEvent.Kind.ABILITY_USED)
	assert_gt(used.size(), 0, "it uses its ability")
	if used.is_empty():
		return
	assert_gte(started[0].tick, ticks_in(ability.cooldown), "not before its cooldown")
	assert_eq(used[0].tick - started[0].tick, ticks_in(ability.windup), "after its wind-up")
	var target: Combatant = battle.combatant(used[0].target_id)
	assert_eq(target.team, Combatant.Team.HEROES, "aimed at a hero")

	assert_eq(
		_shallow_run(), SHALLOW_HASHES, "a run that meets no monster with an ability is as it was"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_monster_abilities_are_their_own_data() -> void:
	var ids: Array[StringName] = Content.monster_ability_ids()
	var wanted: Array[StringName] = SIGNATURES.values()
	wanted.append_array(TRICKS)
	wanted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_eq(ids, wanted, "the monsters' abilities, sorted")
	assert_eq(Content.ability_ids().size(), 32, "the heroes' are 32 as ever")
	for id: StringName in wanted:
		var ability: AbilityDef = Content.ability(id)
		assert_not_null(ability, "%s is found" % id)
		if ability == null:
			continue
		assert_eq(ability.validate(), PackedStringArray(), "%s is valid" % id)
		assert_eq(ability.resource_path, "res://data/monster_abilities/%s.tres" % id)
		assert_does_not_have(Content.ability_ids(), id, "%s is no hero's" % id)
		var grown: AbilityDef = ability.duplicate() as AbilityDef
		grown.augments = Content.ability(Content.ability_ids()[0]).augments
		assert_eq(grown.validate().size(), 1, "%s may have no augments" % id)

	var def: MonsterDef = Content.monster(&"slime_king").duplicate() as MonsterDef
	assert_eq(def.validate(), PackedStringArray(), "the Slime King is valid")
	for wrong: StringName in [&"no_such_ability", Content.ability_ids()[0]]:
		def.abilities = [wrong]
		assert_eq(def.validate().size(), 1, "a monster cannot hold %s" % wrong)


# --- R3 ------------------------------------------------------------------------


func test_r3_each_guardian_has_its_signature() -> void:
	for guardian: StringName in SIGNATURES:
		var id: StringName = SIGNATURES[guardian]
		var def: MonsterDef = Content.monster(guardian)
		assert_eq(def.abilities, [id] as Array[StringName], "%s has its one move" % guardian)
		var battle: Battle = _held_fight(def)
		var uses: Array[int] = []
		var wound: float = TOLD[id]["windup"]
		var burned: int = 0
		var spared: int = 0
		for i: int in ticks_in(FIGHT_SECONDS):
			var events: Array[SimEvent] = _stepped_events(battle, 1)
			for event: SimEvent in _from_guardian(events, SimEvent.Kind.ABILITY_STARTED):
				assert_gt(event.tick, ticks_in(5.0), "%s: not in the first seconds" % id)
				var windup: float = float(event.amount) / Simulation.TICKS_PER_SECOND
				assert_almost_eq(windup, wound, 0.25, "%s: its wind-up" % id)
			if not _from_guardian(events, SimEvent.Kind.ABILITY_USED).is_empty():
				uses.append(battle.tick)
				spared += _check_landing(battle, id, events)
			elif id == &"ember_breath":
				for hit: SimEvent in _from_guardian(events, SimEvent.Kind.HIT):
					var bearer: Combatant = battle.combatant(hit.target_id)
					if bearer.has_status(AbilityEffect.Status.BURNING):
						burned += 1
		assert_gte(uses.size(), 3, "%s lands several times in a minute" % id)
		for i: int in range(1, uses.size()):
			var apart: float = float(uses[i] - uses[i - 1]) / Simulation.TICKS_PER_SECOND
			assert_between(apart, 8.0, 12.0, "%s comes round" % id)
		if TOLD[id]["near"]:
			assert_gt(spared, 0, "%s: a hero stood clear of it" % id)
		if id == &"ember_breath":
			assert_gt(burned, 10, "its fire burns")


## Checks whom [param id], which landed in the tick of [param events], hit and left its status on.
## Returns how many heroes stood further off than NEAR.
func _check_landing(battle: Battle, id: StringName, events: Array[SimEvent]) -> int:
	var told: Dictionary = TOLD[id]
	var status: AbilityEffect.Status = told["status"]
	var boss: Combatant = battle.combatant(GUARDIAN_ID)
	var all: Array[int] = []
	var near: Array[int] = []
	for hero: Combatant in battle.heroes:
		assert_lt(hero.x, boss.x, "every hero is in front of it")
		all.append(hero.id)
		if absf(hero.x - boss.x) <= NEAR + Battle.EPSILON:
			near.append(hero.id)
	var hit: Array[int] = []
	var left: Array[int] = []
	for event: SimEvent in events:
		if event.source_id != GUARDIAN_ID:
			continue
		if event.kind == SimEvent.Kind.HIT:
			hit.append(event.target_id)
			if id == &"royal_slam":
				assert_gt(event.amount, boss.damage, "the slam hits hard: more than a strike")
		elif event.kind == SimEvent.Kind.STATUS_BEGAN:
			assert_eq(event.status, status, "%s: its status" % id)
			assert_eq(event.ability_id, id)
			assert_gt(event.amount, ticks_in(1.0), "%s: for some seconds" % id)
			left.append(event.target_id)
	if told.has("hits_near"):
		assert_eq(hit, near if told["hits_near"] else all, "%s: whom it hits" % id)
	assert_eq(left, near if told["near"] else all, "%s: whom it leaves its status on" % id)
	return all.size() - near.size()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_signature_is_told() -> void:
	for guardian: StringName in SIGNATURES:
		var id: StringName = SIGNATURES[guardian]
		var battle: Battle = _held_fight(Content.monster(guardian))
		var started: SimEvent = _until_started(battle)
		assert_not_null(started, "%s begins" % id)
		if started == null:
			return
		assert_eq(started.ability_id, id, "named by its id")
		var wait: int = ticks_in(Content.ability(id).windup)
		assert_eq(started.amount, wait, "with its wind-up")
		var before: Array[SimEvent] = _stepped_events(battle, wait - 1)
		assert_eq(_from_guardian(before, SimEvent.Kind.ABILITY_USED).size(), 0, "not yet")
		var kinds: Array[SimEvent.Kind] = []
		for event: SimEvent in _stepped_events(battle, 1):
			if event.source_id == GUARDIAN_ID and event.ability_id == id:
				kinds.append(event.kind)
		assert_eq(kinds[0] if not kinds.is_empty() else -1, SimEvent.Kind.ABILITY_USED, "used")
		assert_has(kinds, SimEvent.Kind.STATUS_BEGAN, "then its status")

		for felled: bool in [true, false]:
			battle = _held_fight(Content.monster(guardian))
			assert_not_null(_until_started(battle), "%s begins again" % id)
			var boss: Combatant = battle.combatant(GUARDIAN_ID)
			if felled:
				battle.deal(battle.heroes[0], boss, boss.health, false, Battle.Via.STRIKE)
			else:
				var stun := AbilityEffect.new()
				stun.does = AbilityEffect.Does.STATUS
				stun.status = AbilityEffect.Status.STUNNED
				stun.seconds = 1.0
				BattleStatuses.apply(battle, battle.heroes[0], boss, stun, &"longshot")
			var after: Array[SimEvent] = _stepped_events(battle, wait + 1)
			var how: String = "killed" if felled else "stunned"
			assert_eq(
				_from_guardian(after, SimEvent.Kind.ABILITY_USED).size(), 0, "%s: %s" % [id, how]
			)


# --- R6 ------------------------------------------------------------------------


func test_r6_the_game_plays_it() -> void:
	var sim := Simulation.new(298)
	raise_party(sim, 12)
	var main: Main = _main_of(sim)
	before_guardian(main.simulation, 5)
	var frame_parts: Array[StringName] = [&"effects", &"hud", &"milestones", &"moment"]
	var delta: float = 1.0 / Simulation.TICKS_PER_SECOND
	var landed: int = 0
	var named: bool = false
	var marked: bool = false
	for i: int in LIMIT_TICKS_3_MIN:
		var battle: Battle = main.simulation.expedition.battle
		var boss: Combatant = CombatEffects.battle_guardian(main.simulation)
		if boss != null:
			# The fight is held until the move has landed twice: nobody falls.
			boss.health = boss.max_health
			for hero: Combatant in battle.heroes:
				hero.health = hero.max_health
			landed = boss.uses.get(&"royal_slam", 0)
		_frame(main, 1, delta, frame_parts)
		main.world.ambience.advance(delta)  # the room comes out of the dark as they walk in
		if boss == null:
			continue
		for node: Node in main.world.fx.nodes(&"ability_name"):
			var text: FxText = node as FxText
			named = named or (text.follow_id == boss.id and text.text == "Royal Slam")
		for node: Node in main.find_children("*", "StatusIcons", true, false):
			marked = marked or (node as StatusIcons).kinds.has(AbilityEffect.Status.SLOWED)
		if landed >= 2:
			break
	assert_gte(landed, 2, "the move lands twice")
	assert_true(named, "its name shows over the guardian")
	assert_true(marked, "a hero's frame shows it slowed")
	var taken: int = 0
	for hero: Hero in main.simulation.party.heroes:
		taken += main.hud.tally.tally.value(hero.id, Tally.Measure.TAKEN, Tally.Span.LAST_FIGHT)
	assert_gt(taken, 0, "the tally counts what the party takes")
