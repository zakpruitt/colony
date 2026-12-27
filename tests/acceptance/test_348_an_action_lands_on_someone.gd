extends AbilityKitFixture
## Spec 348: Shared Wall leaves the Knight's own shield its length, and an action that reaches
## anywhere is aimed as it starts. One that lands on nobody is spent, as before.

const WHIRL: StringName = &"whirl_of_coals"
const GUARD: StringName = &"ember_guard"
const HERO: int = 1
const FRIEND: int = 2
const HURT: int = 3
const FOE: int = 11
const OTHER_FOE: int = 12
## Where a foe stands that no Whirl reaches.
const FAR: float = 14.0


## Steps [param battle] until [param source] does [param kind], [param ticks] at most, and
## returns that event, or null.
func _next(battle: Battle, kind: SimEvent.Kind, source: int, ticks: int) -> SimEvent:
	for i: int in ticks:
		battle.step()
		var found: Array[SimEvent] = _of_kind(battle.drain_events(), kind, source)
		if not found.is_empty():
			return found[0]
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_an_action_that_lands_on_nobody_is_spent() -> void:
	var knight: Combatant = _give(_hero(HERO), [Content.ability(WHIRL)])
	var foe: Combatant = _dummy(FOE)
	var battle: Battle = _battle([knight], [foe])
	var started: SimEvent = _next(battle, SimEvent.Kind.ABILITY_STARTED, HERO, 200)
	assert_not_null(started, "the Whirl is wound up")
	assert_lt(absf(foe.x - knight.x), 2.0, "with its enemy near")
	foe.x = FAR
	var events: Array[SimEvent] = run_battle(battle, started.amount)
	assert_null(knight.pending_action, "it has landed")
	assert_eq(_used(events, WHIRL).size(), 0, "on nobody, so it is not told")
	assert_eq(knight.action_ready_tick[WHIRL], battle.tick + 9 * TPS, "its cooldown runs")
	assert_eq(knight.used, [WHIRL] as Array[StringName], "and it is the one used last")


# --- R2 ------------------------------------------------------------------------


func test_r2_shared_wall_leaves_the_knights_shield_its_length() -> void:
	var alone: Array[StringName] = []
	var shared: Array[StringName] = [&"banked_coals", &"shared_wall"]
	for taken: Array[StringName] in [alone, shared]:
		var guard: AbilityDef = Content.ability(GUARD).augmented(taken)
		var knight: Combatant = _give(_hero(HERO, STILL), [guard])
		var friend: Combatant = _hero(FRIEND, STILL)
		var events: Array[SimEvent] = run_battle(_battle([knight, friend], [_dummy(FOE)]), 8 * TPS)
		var used: Array[SimEvent] = _used(events, GUARD)
		assert_eq(used.size(), 1, "one Guard")
		assert_eq(
			_shield_ends(events, HERO), [used[0].tick + 5 * TPS], "the Knight's: %s" % [taken]
		)
		var expected: Array = [used[0].tick + 5 * TPS] if taken == shared else []
		assert_eq(_shield_ends(events, FRIEND), expected, "the ally's: %s" % [taken])


## The ticks a shield on [param bearer] ended on.
func _shield_ends(events: Array[SimEvent], bearer: int) -> Array:
	var ticks: Array = []
	for event: SimEvent in _of_kind(events, SimEvent.Kind.STATUS_ENDED):
		if event.target_id == bearer and event.status == AbilityEffect.Status.SHIELDED:
			ticks.append(event.tick)
	return ticks


# --- R3 ------------------------------------------------------------------------


func test_r3_mend_lands_on_the_weakest_as_it_begins() -> void:
	var numbers: Dictionary = {"strikes_mend": true, "heal_power": 1, "attack_range": 20.0}
	var cleric: Combatant = _hero(HERO, numbers, HeroClassDef.Role.HEALER)
	_give(cleric, [Content.ability(&"mend")])
	var first: Combatant = _hero(FRIEND, STILL)
	var second: Combatant = _hero(HURT, STILL)
	var battle: Battle = _battle([cleric, first, second], [_dummy(FOE)])
	first.health = 40
	second.health = 60
	# Not ready until its first swing is over, so the Mend waits out that swing.
	cleric.action_ready_tick[&"mend"] = 3
	assert_not_null(_next(battle, SimEvent.Kind.PROJECTILE_LAUNCHED, HERO, 20), "its swing")
	run_battle(battle, 2)
	assert_null(cleric.pending_action, "waiting out the swing")
	assert_eq(cleric.target_id, FRIEND, "with the weakest in mind")

	second.health = 20
	var started: SimEvent = _next(battle, SimEvent.Kind.ABILITY_STARTED, HERO, 20)
	assert_not_null(started, "the Mend begins")
	assert_eq(started.target_id, HURT, "on the weakest now")
	var used: SimEvent = _next(battle, SimEvent.Kind.ABILITY_USED, HERO, started.amount)
	assert_not_null(used, "and lands")
	assert_eq(used.target_id, HURT, "on the same one")


func test_r3_an_action_from_anywhere_is_aimed_as_it_begins() -> void:
	var foes: Array = [_dummy(FOE), _dummy(OTHER_FOE)]
	var battle: Battle = _waiting_with(Content.ability(&"scan_beam"), foes)
	var shooter: Combatant = battle.heroes[0]
	assert_eq(shooter.target_id, OTHER_FOE, "the furthest")
	assert_eq(shooter.chasing, &"", "an action not walked to keeps no target")
	battle.monsters[0].x = 15.5
	var started: SimEvent = _next(battle, SimEvent.Kind.ABILITY_STARTED, HERO, 20)
	assert_not_null(started)
	assert_eq(started.target_id, FOE, "the furthest now")


func test_r3_an_action_walked_to_keeps_its_target() -> void:
	var props: Dictionary = {"anywhere": false, "reach": 1.0, "aim": "FURTHEST_ENEMY"}
	var stab: AbilityDef = _action(&"stab", [_fx("DAMAGE", "TARGET")], props)
	var battle: Battle = _waiting_with(stab, [_dummy(FOE), _dummy(OTHER_FOE)])
	var walker: Combatant = battle.heroes[0]
	assert_eq(walker.target_id, OTHER_FOE, "the furthest")
	assert_eq(walker.chasing, &"stab", "kept while it walks")
	battle.monsters[0].x = 15.5
	var started: SimEvent = _next(battle, SimEvent.Kind.ABILITY_STARTED, HERO, 200)
	assert_not_null(started)
	assert_eq(started.target_id, OTHER_FOE, "still the one it set out for")


## A battle of one hero with [param ability], which it has chosen and may not begin for 10 ticks,
## two of them stepped, against [param foes].
func _waiting_with(ability: AbilityDef, foes: Array) -> Battle:
	var hero: Combatant = _give(_hero(HERO), [ability])
	var battle: Battle = _battle([hero], foes)
	hero.action_ready_tick[ability.id] = 0
	hero.ready_tick = 11
	run_battle(battle, 2)
	return battle
