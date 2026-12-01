extends "res://tests/unit/ability_kit_test_base.gd"
## Acceptance tests for specs/125-effects-that-come-later/spec.md, one per requirement.
## Each builds its own battle: hero 1 (damage 10, no armor anywhere, an ordinary strike that never
## finishes) uses one action, ready at once with a one-tick wind-up, on monsters that stand still
## and never strike. The action lands on the second tick.

const HERO: int = 1
const FOE: int = 10

# --- Helpers -------------------------------------------------------------------


## A hit of [param multiplier] times the fighter's damage, landing as [param lands] with the
## timing and radius in [param props].
func _blow(lands: String, props: Dictionary = {}, multiplier: float = 1.0) -> AbilityEffect:
	var values: Dictionary = {"multiplier": multiplier}
	values.merge(props, true)
	return _fx("DAMAGE", lands, values)


## Hero 1, still but for its one action [param effects], against [param foes].
func _one_action(effects: Array, foes: Array, others: Array = []) -> Battle:
	var hero: Combatant = _give(_hero(HERO, STILL), [_action(&"later", effects)])
	return _battle([hero] + others, foes)


## Steps [param battle] until its action has landed, and returns the tick it landed on.
func _until_used(battle: Battle) -> int:
	for i: int in 10:
		var used: Array[SimEvent] = _used(_run(battle, 1), &"later")
		if not used.is_empty():
			return used[0].tick
	fail_test("the action never landed")
	return -1


## The HITs hero 1 deals in [param events].
func _hits(events: Array[SimEvent]) -> Array[SimEvent]:
	return _of(events, SimEvent.Kind.HIT, HERO)


## Steps [param battle] to the end of [param tick] and returns the events of the ticks stepped.
func _to_tick(battle: Battle, tick: int) -> Array[SimEvent]:
	return _run(battle, tick - battle.tick)


func _receivers_of(events: Array[SimEvent]) -> Array[int]:
	var found: Array[int] = _targets(_hits(events))
	found.sort()
	return found


## Checks [param sound] has no problem and [param ability], the same with the mistake
## [param words] names, has one that says [param problem].
func _refused_not_sound(
	sound: AbilityDef, ability: AbilityDef, words: String, problem: String
) -> void:
	assert_eq(sound.validate(), PackedStringArray(), "%s: without it, sound" % words)
	var found: PackedStringArray = ability.validate()
	var named: bool = false
	for line: String in found:
		named = named or line.contains(problem)
	assert_true(named, "%s is refused as %s: %s" % [words, problem, found])


# --- R1 ------------------------------------------------------------------------


func test_r1_no_ability_of_a_class_with_paths_comes_later() -> void:
	var seen: int = 0
	var looked: Array[StringName] = []
	var listed: Array[StringName] = []
	for class_id: StringName in tree_class_ids():
		listed.append_array(Content.hero_class(class_id).abilities)
	for id: StringName in Content.ability_ids():
		if listed.has(id):
			continue
		looked.append(id)
		var ability: AbilityDef = Content.ability(id)
		var effects: Array[AbilityEffect] = ability.effects.duplicate()
		for augment: AugmentDef in ability.augments:
			effects.append_array(augment.adds)
		for i: int in effects.size():
			seen += 1
			assert_false(effects[i].comes_later(), "%s effect %d lands at once" % [id, i])
	var in_paths: Array[StringName] = []
	for class_id: StringName in path_class_ids():
		for path: SkillPathDef in Content.talent_tree(class_id).paths:
			in_paths.append_array(path.nodes)
	in_paths.sort()
	looked.sort()
	assert_eq(looked, in_paths, "every ability of every class with paths was looked at")
	assert_gt(seen, looked.size(), "with its effects")


# --- R2 ------------------------------------------------------------------------


func test_r2_an_effect_waits() -> void:
	var effects: Array = [_blow("TARGET"), _blow("TARGET", {"delay": 0.5})]
	var battle: Battle = _one_action(effects, [_dummy(FOE)])
	var landed: int = _until_used(battle)
	var later: Array[SimEvent] = _to_tick(battle, landed + 20)
	var wait: int = Combatant.seconds_to_ticks(0.5)
	assert_eq(wait, 5, "half a second is five ticks")
	var all: Array[SimEvent] = _hits(later)
	assert_eq(_ticks(all), [landed + wait], "the waiting hit lands once, half a second later")
	assert_eq(_amounts(all), [10], "at the fighter's damage")


func test_r2_the_others_land_at_once() -> void:
	var effects: Array = [
		_blow("TARGET"), _blow("TARGET", {"delay": 0.5}), _blow("TARGET", {}, 2.0)
	]
	var battle: Battle = _one_action(effects, [_dummy(FOE)])
	var hero: Combatant = battle.combatant(HERO)
	var events: Array[SimEvent] = _run(battle, 2)
	var landed: int = _used(events, &"later")[0].tick
	var now: Array[SimEvent] = _hits(events)
	assert_eq(_ticks(now), [landed, landed], "the first and third land as the ability lands")
	assert_eq(_amounts(now), [10, 20], "in their order")
	assert_eq(hero.damage, 10)
	var later: Array[SimEvent] = _hits(_to_tick(battle, landed + 20))
	assert_eq(_ticks(later), [landed + 5], "the second lands after its delay")


# --- R3 ------------------------------------------------------------------------


func test_r3_an_effect_repeats() -> void:
	var timing: Dictionary = {"delay": 0.2, "repeats": 3, "every": 0.4}
	var battle: Battle = _one_action([_blow("TARGET", timing)], [_dummy(FOE)])
	var landed: int = _until_used(battle)
	var later: Array[SimEvent] = _to_tick(battle, landed + 60)
	var first: int = landed + Combatant.seconds_to_ticks(0.2)
	var gap: int = Combatant.seconds_to_ticks(0.4)
	assert_eq(_ticks(_hits(later)), [first, first + gap, first + 2 * gap], "three, and no fourth")
	assert_eq(_amounts(_hits(later)), [10, 10, 10])


func test_r3_repeats_from_the_moment_it_lands() -> void:
	var battle: Battle = _one_action([_blow("TARGET", {"repeats": 2, "every": 0.3})], [_dummy(FOE)])
	var events: Array[SimEvent] = _run(battle, 2)
	var landed: int = _used(events, &"later")[0].tick
	events.append_array(_to_tick(battle, landed + 30))
	assert_eq(_ticks(_hits(events)), [landed, landed + 3], "with no delay, the first lands at once")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_floor_keeps_its_place() -> void:
	var timing: Dictionary = {"radius": 1.0, "delay": 0.5, "repeats": 3, "every": 0.5}
	var foes: Array = [_dummy(FOE), _dummy(FOE + 1), _dummy(FOE + 2)]
	var battle: Battle = _one_action([_blow("GROUND", timing)], foes)
	var target: Combatant = battle.combatant(FOE)
	var near: Combatant = battle.combatant(FOE + 1)
	var far: Combatant = battle.combatant(FOE + 2)
	target.x = 10.0
	near.x = 10.5
	far.x = 14.0
	var landed: int = _until_used(battle)
	# The target walks off: the place stays at 10. One walks in.
	target.x = 13.0
	far.x = 10.8
	var first: Array[SimEvent] = _to_tick(battle, landed + 5)
	assert_eq(_receivers_of(first), [FOE + 1, FOE + 2], "those on the place, not the target")
	# The target dies; one leaves the place.
	battle.deal(battle.combatant(HERO), target, 5000, false, Battle.Via.PASSIVE)
	assert_false(target.is_alive(), "the target is dead")
	battle.drain_events()
	near.x = 13.5
	var second: Array[SimEvent] = _to_tick(battle, landed + 10)
	assert_eq(_receivers_of(second), [FOE + 2], "the place still burns, and not the one who left")
	# The one who left comes back.
	near.x = 9.5
	var third: Array[SimEvent] = _to_tick(battle, landed + 15)
	assert_eq(_receivers_of(third), [FOE + 1, FOE + 2], "the one who came back is caught")
	assert_eq(_hits(_to_tick(battle, landed + 40)), [] as Array[SimEvent], "three landings only")


func test_r4_a_floor_effect_lands_on_the_targets_side() -> void:
	var heal: AbilityEffect = _fx("HEAL", "GROUND", {"radius": 1.0, "repeats": 2, "every": 0.5})
	var rooted: Dictionary = {"windup": NEVER, "move_speed": 0.0}
	var hero: Combatant = _give(_hero(HERO, rooted), [_action(&"later", [heal], {"aim": "SELF"})])
	var other: Combatant = _hero(HERO + 1, rooted)
	var battle: Battle = _battle([hero, other], [_dummy(FOE)])
	hero.health = 50
	other.health = 50
	hero.x = 2.0
	other.x = 2.5
	battle.combatant(FOE).x = 2.2
	var events: Array[SimEvent] = _run(battle, 12)
	var healed: Array[SimEvent] = _of(events, SimEvent.Kind.HEALED, HERO)
	var whom: Array[int] = _targets(healed)
	assert_eq(whom, [HERO, HERO + 1, HERO, HERO + 1], "both heroes, twice; never the monster")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_later_landing_is_worked_out_then() -> void:
	var timing: Dictionary = {"delay": 0.5, "repeats": 2, "every": 0.5}
	var battle: Battle = _one_action([_blow("TARGET", timing)], [_dummy(FOE)])
	var hero: Combatant = battle.combatant(HERO)
	var landed: int = _until_used(battle)
	var first: Array[SimEvent] = _hits(_to_tick(battle, landed + 5))
	var might: AbilityEffect = _st("MIGHTY", NEVER, 2.0, "SELF")
	BattleStatuses.apply(battle, hero, hero, might, &"might")
	var second: Array[SimEvent] = _hits(_to_tick(battle, landed + 10))
	assert_eq(_amounts(first), [10], "the first at the fighter's damage then")
	assert_eq(_amounts(second), [20], "the second at its damage now, mighty")


func test_r5_a_later_hit_sets_passives_off() -> void:
	var marker: AbilityDef = _marker(&"lands", "LANDS_HIT")
	var hero: Combatant = _give(_hero(HERO, STILL), [])
	hero.abilities.assign([_action(&"later", [_blow("TARGET", {"delay": 0.5})]), marker])
	var battle: Battle = _battle([hero], [_dummy(FOE, {"armor": 4})])
	var events: Array[SimEvent] = _run(battle, 20)
	var hit: Array[SimEvent] = _hits(events)
	assert_eq(_amounts(hit), [6], "armour counts")
	assert_eq(_ticks(_used(events, &"lands")), _ticks(hit), "landing a hit sets its passive off")


func test_r5_a_dead_target_takes_nothing() -> void:
	var battle: Battle = _one_action(
		[_blow("TARGET", {"delay": 0.5})], [_dummy(FOE), _dummy(FOE + 1)]
	)
	var landed: int = _until_used(battle)
	var target: Combatant = battle.combatant(FOE)
	battle.deal(battle.combatant(HERO), target, 5000, false, Battle.Via.PASSIVE)
	battle.drain_events()
	var later: Array[SimEvent] = _to_tick(battle, landed + 20)
	assert_eq(_hits(later), [] as Array[SimEvent], "a hit on the dead target makes no HIT")
	var around: AbilityEffect = _blow("AROUND_TARGET", {"radius": 5.0, "delay": 0.5})
	battle = _one_action([around], [_dummy(FOE), _dummy(FOE + 1)])
	landed = _until_used(battle)
	battle.deal(battle.combatant(HERO), battle.combatant(FOE), 5000, false, Battle.Via.PASSIVE)
	battle.drain_events()
	later = _to_tick(battle, landed + 20)
	assert_eq(_hits(later), [] as Array[SimEvent], "nor one around it")


func test_r5_the_user_dead_it_still_lands() -> void:
	var other: Combatant = _hero(HERO + 1, STILL)
	var battle: Battle = _one_action([_blow("TARGET", {"delay": 0.5})], [_dummy(FOE)], [other])
	var landed: int = _until_used(battle)
	var hero: Combatant = battle.combatant(HERO)
	battle.deal(battle.combatant(FOE), hero, 5000, false, Battle.Via.PASSIVE)
	assert_false(hero.is_alive(), "the user is dead")
	var later: Array[SimEvent] = _hits(_to_tick(battle, landed + 20))
	assert_eq(_ticks(later), [landed + 5], "the landing still happens")
	assert_eq(_targets(later), [FOE])


# --- R6 ------------------------------------------------------------------------


func test_r6_the_view_is_told() -> void:
	var patch: AbilityEffect = _blow("GROUND", {"radius": 1.0, "delay": 0.3, "repeats": 2})
	patch.every = 0.3
	var battle: Battle = _one_action([_blow("TARGET"), patch], [_dummy(FOE)])
	var place: float = battle.combatant(FOE).x
	var events: Array[SimEvent] = _run(battle, 2)
	var landed: int = _used(events, &"later")[0].tick
	events.append_array(_to_tick(battle, landed + 30))
	var laid: Array[SimEvent] = _of(events, SimEvent.Kind.EFFECT_LAID)
	assert_eq(laid.size(), 1, "one EFFECT_LAID, for the floor effect only")
	if laid.size() == 1:
		assert_eq(laid[0].tick, landed, "as the ability lands")
		assert_eq(laid[0].source_id, HERO, "the user")
		assert_eq(laid[0].ability_id, &"later", "the ability")
		assert_eq(laid[0].target_id, 1, "the effect's index")
		assert_almost_eq(laid[0].x, place, 0.0001, "the place")
		assert_eq(laid[0].amount, 6, "its life: to the last landing, six ticks")
		assert_almost_eq(laid[0].radius, 1.0, 0.0001, "its size")
		assert_gt(events.find(laid[0]), events.find(_used(events, &"later")[0]), "after the use")
	var landings: Array[SimEvent] = _of(events, SimEvent.Kind.EFFECT_LANDED)
	assert_eq(_ticks(landings), [landed + 3, landed + 6], "one EFFECT_LANDED for each landing")
	for e: SimEvent in landings:
		assert_eq([e.source_id, e.ability_id, e.target_id], [HERO, &"later", 1], "same names")
		assert_almost_eq(e.x, place, 0.0001, "the same place")
		assert_almost_eq(e.radius, 1.0, 0.0001, "the same size")
		var next: SimEvent = events[events.find(e) + 1]
		assert_eq([next.kind, next.tick], [SimEvent.Kind.HIT, e.tick], "the HIT follows it")


func test_r6_the_events_carry_the_size_the_fighter_has() -> void:
	var timing: Dictionary = {"delay": 0.3}
	var stored: AbilityEffect = _blow("GROUND", timing.merged({"radius": 1.0}))
	var single: AbilityEffect = _blow("TARGET", timing.merged({"radius": 2.0}))
	var added: AbilityEffect = _blow("ENEMIES", timing.merged({"radius": 3.0}))
	var wider := AugmentDef.new()
	wider.id = &"wider"
	wider.adds.assign([added])
	wider.widens = 0.5
	var ability: AbilityDef = _action(&"later", [stored, single])
	ability.augments.assign([wider])
	var held: AbilityDef = ability.augmented([&"wider"] as Array[StringName])
	var hero: Combatant = _give(_hero(HERO, STILL), [held])
	var events: Array[SimEvent] = _run(_battle([hero], [_dummy(FOE)]), 10)
	var sizes: Dictionary[int, float] = {0: 1.5, 1: 0.0, 2: 3.5}
	var laid: Array[SimEvent] = _of(events, SimEvent.Kind.EFFECT_LAID)
	var landings: Array[SimEvent] = _of(events, SimEvent.Kind.EFFECT_LANDED)
	assert_eq(_targets(laid), [0, 1, 2], "each effect laid, the added one too")
	assert_eq(_targets(landings), [0, 1, 2], "and each landed")
	for e: SimEvent in laid + landings:
		var kind: String = SimEvent.Kind.keys()[e.kind]
		var size: float = sizes[e.target_id]
		assert_almost_eq(e.radius, size, 0.0001, "%s %d: radius %s" % [kind, e.target_id, size])
	assert_almost_eq(ability.effects[0].radius, 1.0, 0.0001, "the stored ability is narrower")


func test_r6_an_ability_that_lands_at_once_sends_neither() -> void:
	var effects: Array = [
		_blow("TARGET"), _blow("ENEMIES"), _blow("AROUND_TARGET", {"radius": 2.0})
	]
	var battle: Battle = _one_action(effects, [_dummy(FOE)])
	var events: Array[SimEvent] = _run(battle, 20)
	assert_eq(_used(events, &"later").size(), 1, "it was used")
	assert_eq(_of(events, SimEvent.Kind.EFFECT_LAID), [] as Array[SimEvent], "no EFFECT_LAID")
	assert_eq(_of(events, SimEvent.Kind.EFFECT_LANDED), [] as Array[SimEvent], "no EFFECT_LANDED")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_end_of_the_fight_drops_what_waits() -> void:
	var timing: Dictionary = {"delay": 0.5, "repeats": 3, "every": 0.5}
	var effects: Array = [_blow("TARGET", {}, 3.0), _blow("ENEMIES", timing)]
	var battle: Battle = _one_action(effects, [_dummy(FOE, {"max_health": 25})])
	var events: Array[SimEvent] = _run(battle, 2)
	var landed: int = _used(events, &"later")[0].tick
	assert_eq(battle.result(), Battle.Result.HEROES_WON, "the last monster fell as it landed")
	assert_true(battle.echoes.is_empty(), "nothing waits once the fight is over")
	var after: Array[SimEvent] = _run(battle, 30)
	after.append_array(battle.drain_events())
	assert_eq(after, [] as Array[SimEvent], "no event after the end")
	assert_eq(_of(events, SimEvent.Kind.EFFECT_LANDED), [] as Array[SimEvent], "none landed")
	assert_eq(_ticks(_of(events, SimEvent.Kind.EFFECT_LAID)), [landed], "though one was laid")


func test_r7_ended_early_nothing_lands() -> void:
	var timing: Dictionary = {"delay": 0.5, "repeats": 3, "every": 0.5}
	var battle: Battle = _one_action([_blow("ENEMIES", timing)], [_dummy(FOE)])
	var hero: Combatant = battle.combatant(HERO)
	var landed: int = _until_used(battle)
	assert_false(battle.echoes.is_empty(), "a landing waits")
	battle.end()
	assert_true(battle.echoes.is_empty(), "the time limit drops it")
	var later: Array[SimEvent] = _to_tick(battle, landed + 30)
	assert_eq(_hits(later), [] as Array[SimEvent], "it lands on no one")
	assert_eq(_of(later, SimEvent.Kind.EFFECT_LANDED), [] as Array[SimEvent], "and is not told")
	assert_eq(hero.id, HERO)
	var again: Battle = _battle([_hero(HERO, STILL)], [_dummy(FOE)])
	assert_true(again.echoes.is_empty(), "a second battle starts with nothing waiting")
	assert_eq(_hits(_run(again, 30)), [] as Array[SimEvent], "nothing of the first lands in it")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_data_check_refuses_what_cannot_be() -> void:
	var sound: AbilityDef = _action(&"sound", [_blow("TARGET")])
	var bad: AbilityDef = _action(&"bad", [_blow("TARGET", {"delay": -0.5})])
	_refused_not_sound(sound, bad, "a negative delay", "delay -0.5 is negative")
	bad = _action(&"bad", [_blow("TARGET", {"repeats": 0})])
	_refused_not_sound(sound, bad, "repeats below 1", "repeats 0 is below 1")
	bad = _action(&"bad", [_blow("TARGET", {"repeats": 3, "every": 0.0})])
	_refused_not_sound(sound, bad, "repeats with no time between", "it repeats, but every 0")
	bad = _action(&"bad", [_blow("GROUND", {"radius": 0.0})])
	_refused_not_sound(sound, bad, "a floor with no radius", "it lands on the floor, but radius")
	var at_once: String = "a summon or a revive lands at once"
	var summon_def := SummonDef.new()
	summon_def.id = &"hawk"
	summon_def.display_name = "Hawk"
	var hawk: Dictionary = {"move_speed": 3.0, "attack_range": 4.0, "seconds": 8.0}
	_set_all(summon_def, hawk.merged({"health_share": 0.5, "ahead": 2.0}))
	var summon: Dictionary = {"summon": summon_def}
	var calls: AbilityDef = _action(&"calls", [_fx("SUMMON", "SELF", summon)], {"aim": "SELF"})
	summon.merge({"delay": 0.5})
	bad = _action(&"late", [_fx("SUMMON", "SELF", summon)], {"aim": "SELF"})
	_refused_not_sound(calls, bad, "a summon that waits", at_once)
	var revive: Dictionary = {"revive_share": 0.5}
	var raises: AbilityDef = _action(&"raises", [_fx("REVIVE", "ALLIES", revive)])
	bad = _action(&"bad", [_fx("REVIVE", "ALLIES", revive.merged({"repeats": 2, "every": 1.0}))])
	_refused_not_sound(raises, bad, "a revive that repeats", at_once)
	var on_ground: AbilityEffect = _fx("REVIVE", "GROUND", {"revive_share": 0.5, "radius": 2.0})
	bad = _action(&"bad", [on_ground], {"aim": "WEAKEST_ALLY"})
	_refused_not_sound(raises, bad, "a revive on the floor", at_once)
	var strike: Dictionary = {"on_strike": true, "multiplier": 2.0}
	var boost: AbilityDef = _passive(&"boost", "LANDS_HIT", [_blow("TARGET", strike)])
	bad = _passive(&"bad", "LANDS_HIT", [_blow("TARGET", strike.merged({"delay": 0.5}))])
	_refused_not_sound(boost, bad, "a late strike", "a multiplied strike lands with the strike")
	var passive: String = "only an action's effect waits, repeats or lands on the floor"
	var answer: AbilityDef = _passive(&"answer", "LANDS_HIT", [_blow("TARGET")])
	bad = _passive(&"bad", "LANDS_HIT", [_blow("TARGET", {"delay": 0.5})])
	_refused_not_sound(answer, bad, "a passive's effect that waits", passive)
	bad = _passive(&"bad", "LANDS_HIT", [_blow("GROUND", {"radius": 1.0})])
	_refused_not_sound(answer, bad, "a passive's floor", passive)
	bad = _passive(&"bad", "LANDS_HIT", [_blow("TARGET", {"repeats": 2, "every": 1.0})])
	_refused_not_sound(answer, bad, "a passive repeat", passive)


func test_r8_a_sound_floor_effect_passes() -> void:
	var timing: Dictionary = {"radius": 1.5, "delay": 0.5, "repeats": 4, "every": 1.0}
	var burn: AbilityDef = _action(&"burn", [_blow("TARGET"), _blow("GROUND", timing)])
	assert_eq(burn.validate(), PackedStringArray(), "a waiting floor that burns")
	var heal: AbilityEffect = _fx("HEAL", "GROUND", timing)
	var well: AbilityDef = _action(&"well", [heal], {"aim": "WEAKEST_ALLY"})
	assert_eq(well.validate(), PackedStringArray(), "a floor that heals the fighter's side")
	var bad: AbilityDef = _action(&"bad", [heal])
	assert_false(bad.validate().is_empty(), "but not one that heals the enemy's")
