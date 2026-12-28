extends AbilityKitFixture
## Spec 382: burns, bleeds and mends add up, each effect for its own time; nothing cuts a status
## short; what lands around a target lands around where it fell; the Knight begins a Whirl of Coals
## only with an enemy in its reach; and a talent that leaves a burn or a bleed gives what its data
## promises. The heroes deal 10 (hero 2 deals 20) and stand still, so every blow told is a status's
## or a landing's.

const HERO: int = 1
const FRIEND: int = 2
const FOE: int = 11
const NEAR_FOE: int = 12
const FAR_FOE: int = 13
const WHIRL: StringName = &"whirl_of_coals"
## How long a hero uses its abilities where its talents are measured, and what is left to work
## after.
const MEASURED: int = 40 * TPS
const REST: int = 10 * TPS
## Health no hero wears down.
const ENDLESS: int = 100_000_000
## The statuses that hurt each second.
const HURTING: Array[AbilityEffect.Status] = [
	AbilityEffect.Status.BURNING, AbilityEffect.Status.BLEEDING
]


## Two heroes who do nothing of themselves, against [param foes].
func _still_battle(foes: Array) -> Battle:
	var friend: Combatant = _hero(FRIEND, STILL.merged({"damage": 20, "max_health": 1000}))
	return _battle([_hero(HERO, STILL), friend], foes)


## Puts [param effect] on [param bearer] now, from [param source]'s ability [param id].
func _lay_on(
	battle: Battle, source: int, bearer: int, effect: AbilityEffect, id: StringName
) -> void:
	BattleStatuses.apply(battle, battle.combatant(source), battle.combatant(bearer), effect, id)


func _bleed(seconds: float, amount: float) -> AbilityEffect:
	return _st("BLEEDING", seconds, amount, "TARGET", BY_DAMAGE)


## The ticks a status of [param kind] ended on [param bearer].
func _ended(events: Array[SimEvent], bearer: int, kind: AbilityEffect.Status) -> Array[int]:
	var ticks: Array[int] = []
	for event: SimEvent in _of_kind(events, SimEvent.Kind.STATUS_ENDED):
		if event.target_id == bearer and event.status == kind:
			ticks.append(event.tick)
	return ticks


# --- R1 ------------------------------------------------------------------------


func test_r1_two_bleeds_add_up() -> void:
	var battle: Battle = _still_battle([_dummy(FOE)])
	battle.step()
	_lay_on(battle, HERO, FOE, _bleed(4.0, 0.5), &"one")
	_lay_on(battle, HERO, FOE, _bleed(2.0, 1.0), &"other")
	var hits: Array[SimEvent] = _of_kind(run_battle(battle, 6 * TPS), SimEvent.Kind.HIT)
	assert_eq(_ticks(hits), [11, 21, 31, 41] as Array[int], "for the longer one's 4 seconds")
	assert_eq(_amounts(hits), [15, 15, 5, 5] as Array[int], "both, then the one still on")

	battle = _still_battle([_dummy(FOE)])
	battle.step()
	_lay_on(battle, HERO, FOE, _bleed(3.0, 0.5), &"one")
	run_battle(battle, 5)
	_lay_on(battle, FRIEND, FOE, _bleed(3.0, 0.5), &"other")
	hits = _of_kind(run_battle(battle, 6 * TPS), SimEvent.Kind.HIT)
	var mine: Array[SimEvent] = _of_kind(hits, SimEvent.Kind.HIT, HERO)
	var other: Array[SimEvent] = _of_kind(hits, SimEvent.Kind.HIT, FRIEND)
	assert_eq(_amounts(mine), [5, 5, 5] as Array[int], "each fighter's for its own time")
	assert_eq(_amounts(other), [10, 10, 10] as Array[int], "and its own strength")


func test_r1_the_same_bleed_again_starts_over() -> void:
	var bleed: AbilityEffect = _bleed(3.0, 0.5)
	var battle: Battle = _still_battle([_dummy(FOE)])
	battle.step()
	_lay_on(battle, HERO, FOE, bleed, &"one")
	var events: Array[SimEvent] = run_battle(battle, 2 * TPS)
	_lay_on(battle, HERO, FOE, bleed, &"one")
	events.append_array(run_battle(battle, 6 * TPS))
	var hits: Array[SimEvent] = _of_kind(events, SimEvent.Kind.HIT)
	assert_eq(_amounts(hits), [5, 5, 5, 5, 5] as Array[int], "never twice, for 2 seconds more")
	assert_eq(_ended(events, FOE, AbilityEffect.Status.BLEEDING), [51] as Array[int])


func test_r1_mends_add_up() -> void:
	var battle: Battle = _still_battle([_dummy(FOE)])
	battle.step()
	var friend: Combatant = battle.combatant(FRIEND)
	friend.health = 100
	_lay_on(battle, HERO, FRIEND, _st("MENDING", 4.0, 0.02, "TARGET", BY_HEALTH), &"one")
	_lay_on(battle, HERO, FRIEND, _st("MENDING", 2.0, 0.01, "TARGET", BY_HEALTH), &"other")
	var heals: Array[SimEvent] = _of_kind(run_battle(battle, 6 * TPS), SimEvent.Kind.HEALED)
	assert_eq(_amounts(heals), [30, 30, 20, 20] as Array[int])


# --- R2 ------------------------------------------------------------------------


func test_r2_one_blow_a_second_from_each() -> void:
	var battle: Battle = _still_battle([_dummy(FOE)])
	battle.step()
	_lay_on(battle, HERO, FOE, _bleed(2.0, 0.24), &"one")
	_lay_on(battle, FRIEND, FOE, _bleed(2.0, 0.5), &"theirs")
	_lay_on(battle, HERO, FOE, _bleed(2.0, 0.24), &"other")
	_lay_on(battle, HERO, FOE, _st("BURNING", 2.0, 0.3, "TARGET", BY_DAMAGE), &"fire")
	var hits: Array[SimEvent] = _of_kind(run_battle(battle, 3 * TPS), SimEvent.Kind.HIT)
	assert_eq(_ticks(hits), [11, 11, 11, 21, 21, 21] as Array[int], "together, on the second")
	var sources: Array[int] = _ints(hits.map(func(e: SimEvent) -> int: return e.source_id))
	assert_eq(sources.slice(0, 3), [HERO, FRIEND, HERO] as Array[int], "a bleed each, a burn")
	assert_eq(_amounts(hits).slice(0, 3), [5, 10, 3] as Array[int], "2.4 and 2.4 are 5, not 4")


func test_r2_the_tally_names_each_blow() -> void:
	var battle: Battle = _still_battle([_dummy(FOE)])
	battle.step()
	var credit := AbilityCredit.new()
	_lay_on(battle, HERO, FOE, _bleed(2.0, 0.5), &"one")
	_lay_on(battle, FRIEND, FOE, _bleed(1.0, 0.5), &"theirs")
	var named: Array[String] = []
	var abilities: Array[StringName] = []
	for event: SimEvent in run_battle(battle, 3 * TPS):
		credit.observe(event)
		if event.kind == SimEvent.Kind.HIT:
			var line: String = AbilityCredit.name_of(credit.key(), false)
			named.append("%d %d %s" % [event.tick, event.source_id, line])
			abilities.append(event.ability_id)
	assert_eq(
		named, ["11 1 Bleeding", "11 2 Bleeding", "21 1 Bleeding"] as Array[String], "each a bleed"
	)
	assert_eq(abilities, [&"one", &"theirs", &"one"] as Array[StringName], "each its ability's")
	# Hero 2's bleed is over, so a blow of its on the next second is no bleed, though the foe bleeds.
	_lay_on(battle, HERO, FOE, _bleed(3.0, 0.5), &"one")
	_lay_on(battle, FRIEND, FOE, _bleed(1.0, 0.5), &"theirs")
	run_battle(battle, 2 * TPS)
	battle.deal(battle.combatant(FRIEND), battle.combatant(FOE), 9, false, Battle.Via.STRIKE)
	for event: SimEvent in battle.drain_events():
		credit.observe(event)
	assert_eq(AbilityCredit.name_of(credit.key(), false), AbilityCredit.STRIKES, "a strike")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_short_stun_leaves_a_long_one() -> void:
	var shorter_after: Array = [
		[_st("STUNNED", 3.0, 0.0, "TARGET"), _st("STUNNED", 1.0, 0.0, "TARGET")],
		[_st("SLOWED", 3.0, 1.4, "TARGET"), _st("SLOWED", 1.0, 1.5, "TARGET")],
		[
			_st("SHIELDED", 3.0, 2.0, "TARGET", BY_DAMAGE),
			_st("SHIELDED", 1.0, 3.0, "TARGET", BY_DAMAGE)
		],
	]
	for pair: Array in shorter_after:
		var battle: Battle = _still_battle([_dummy(FOE)])
		battle.step()
		var book := StatusBook.new()
		var first: AbilityEffect = pair[0]
		var second: AbilityEffect = pair[1]
		_lay_on(battle, HERO, FOE, first, &"long")
		_lay_on(battle, HERO, FOE, second, &"short")
		var on: CombatStatus = battle.combatant(FOE).status(first.status)
		var said: String = AbilityEffect.Status.find_key(first.status)
		var stronger: float = second.amount
		if first.status == AbilityEffect.Status.SHIELDED:
			stronger *= battle.combatant(HERO).damage
		assert_eq(on.amount, stronger, "%s: the stronger amount" % said)
		for event: SimEvent in battle.drain_events():
			book.observe(event)
		assert_eq(book.find(FOE, first.status).end_tick, 31, "%s: on screen" % said)
		var events: Array[SimEvent] = run_battle(battle, 5 * TPS)
		assert_eq(_ended(events, FOE, first.status), [31] as Array[int], "%s: the later end" % said)


# --- R4 ------------------------------------------------------------------------


## Hero 1 uses an action of the one [param effect] on the first of three foes, who then falls. The
## events from its fall on.
func _after_the_fall(effect: AbilityEffect) -> Array[SimEvent]:
	var hero: Combatant = _give(_hero(HERO, STILL), [_action(&"later", [effect])])
	var foes: Array = [_dummy(FOE), _dummy(NEAR_FOE), _dummy(FAR_FOE)]
	var battle: Battle = _battle([hero], foes)
	battle.combatant(FOE).x = 8.0
	battle.combatant(NEAR_FOE).x = 9.0
	battle.combatant(FAR_FOE).x = 14.0
	while _used(battle.drain_events(), &"later").is_empty():
		battle.step()
	battle.deal(hero, battle.combatant(FOE), 5000, false, Battle.Via.PASSIVE)
	assert_false(battle.combatant(FOE).is_alive(), "the target has fallen")
	battle.drain_events()
	return run_battle(battle, 2 * TPS)


func test_r4_it_lands_where_the_target_fell() -> void:
	var later: Dictionary = {"delay": 0.5, "radius": 2.0}
	var events: Array[SimEvent] = _after_the_fall(_fx("DAMAGE", "AROUND_TARGET", later))
	assert_eq(
		_targets(_of_kind(events, SimEvent.Kind.HIT)), [NEAR_FOE] as Array[int], "who is near"
	)
	var told: Array[SimEvent] = _of_kind(events, SimEvent.Kind.EFFECT_LANDED)
	assert_eq(told.size(), 1, "and it is told")
	if told.size() == 1:
		assert_eq(told[0].x, 8.0, "where the target fell")


func test_r4_one_on_the_target_is_still_lost() -> void:
	var events: Array[SimEvent] = _after_the_fall(_fx("DAMAGE", "TARGET", {"delay": 0.5}))
	assert_eq(_of_kind(events, SimEvent.Kind.HIT).size(), 0)
	assert_eq(_of_kind(events, SimEvent.Kind.EFFECT_LANDED).size(), 0, "nor told")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_whirl_waits_for_an_enemy_in_reach() -> void:
	var whirl: AbilityDef = Content.ability(WHIRL)
	for each: AbilityEffect in whirl.effects:
		assert_true(each.radius >= whirl.condition_tiles, "every spin reaches who it began for")
	for tiles: float in [3.0, 2.0]:
		var knight: Combatant = _give(_hero(HERO, STILL), [whirl])
		var foe: Combatant = _dummy(FOE)
		var battle: Battle = _battle([knight], [foe])
		knight.x = 5.0
		foe.x = 5.0 + tiles
		knight.action_ready_tick[WHIRL] = 0
		var target: Combatant = BattleAbilities.ready_target(battle, knight, whirl, false)
		assert_eq(target != null, tiles == 2.0, "with its enemy %s tiles off" % tiles)


# --- R6 ------------------------------------------------------------------------


## What [param class_id] deals to [param foes] with every talent but [param left_out], then what it
## left behind working itself out: the damage, how many burns and bleeds [param ability] put on, and
## how often it was used. The hero is hurt all along if that is for a hurt ally.
func _measured(
	class_id: StringName, left_out: StringName, ability: StringName, foes: int
) -> Vector3i:
	var def: HeroClassDef = Content.hero_class(class_id)
	var taken: Array[StringName] = AbilityTree.nodes(def)
	taken.erase(left_out)
	var hero: Combatant = Combatant.from_hero(def, 24, HERO)
	hero.abilities = AbilityTree.loadout(def, taken)
	var many: Array = []
	for i: int in foes:
		many.append(_dummy(FOE + i, {"max_health": ENDLESS}))
	var battle: Battle = _battle([hero], many)
	var hurt: bool = Content.ability(ability).condition in DrawnAbilitiesFixture.WAITS_FOR_THE_HURT
	var found := Vector3i.ZERO
	for i: int in MEASURED + REST:
		if i == MEASURED:
			hero.abilities.clear()
		if hurt:
			hero.health = hero.max_health / 2
		battle.step()
		for event: SimEvent in battle.drain_events():
			if event.kind == SimEvent.Kind.HIT and event.source_id == HERO:
				found.x += event.amount
			elif event.ability_id != ability:
				continue
			elif event.kind == SimEvent.Kind.ABILITY_USED:
				found.z += 1
			elif event.kind == SimEvent.Kind.STATUS_BEGAN:
				found.y += int(event.status in HURTING)
	return found


func test_r6_each_talent_gives_what_it_says() -> void:
	var seen: int = 0
	for class_id: StringName in Content.hero_class_ids():
		var def: HeroClassDef = Content.hero_class(class_id)
		var plain: Combatant = Combatant.from_hero(def, 24, HERO)
		for ability_id: StringName in def.abilities:
			var ability: AbilityDef = Content.ability(ability_id)
			for augment: AugmentDef in ability.augments:
				for each: AbilityEffect in augment.adds:
					var is_status: bool = each.does == AbilityEffect.Does.STATUS
					if not is_status or not each.status in HURTING:
						continue
					seen += 1
					var foes: int = maxi(ability.condition_count, 1)
					var whole: Vector3i = _measured(class_id, &"", ability_id, foes)
					var node: StringName = AbilityTree.node_of(ability_id, augment.id)
					var less: Vector3i = _measured(class_id, node, ability_id, foes)
					var landed: int = whole.y - less.y
					assert_true(landed >= whole.z, "%s lands each time" % augment.display_name)
					var unit: int = plain.damage
					if each.scale == AbilityEffect.Scale.FIGHTER_HEALING:
						unit = plain.heal_power
					var promised: float = landed * unit * each.amount * floorf(each.seconds)
					var share: float = (whole.x - less.x) / promised
					assert_gt(share, 0.9, "%s, %s" % [def.display_name, augment.display_name])
	assert_gt(seen, 12, "every class's burns and bleeds")
