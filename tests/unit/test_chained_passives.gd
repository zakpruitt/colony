extends ColonyTest
## Passives set off by passives: a moment is answered by the damage that brought it about, once,
## however many passives that damage set off in between.


## A passive called [param id] that answers [param trigger] by dealing [param lands] a hundredth
## of its owner's damage, so at least 1.
func _passive(
	id: StringName, trigger: AbilityDef.Trigger, lands: AbilityEffect.Lands
) -> AbilityDef:
	var effect := AbilityEffect.new()
	effect.lands = lands
	effect.does = AbilityEffect.Does.DAMAGE
	effect.multiplier = 0.01
	var ability := AbilityDef.new()
	ability.id = id
	ability.display_name = String(id)
	ability.kind = AbilityDef.Kind.PASSIVE
	ability.trigger = trigger
	ability.effects = [effect]
	return ability


## A fight of one knight against two still monsters of 1000 health.
func _knight_and_two_foes() -> Battle:
	var def: MonsterDef = make_monster_def({"max_health": 1000, "damage": 1})
	var heroes: Array[Combatant] = [Combatant.from_hero(Content.hero_class(&"knight"), 10, 1)]
	var monsters: Array[Combatant] = []
	for i: int in 2:
		monsters.append(Combatant.from_monster(def, 1, Expedition.FIRST_MONSTER_ID + i))
	var battle := Battle.new(heroes, monsters, 0.0, 12.0, true, SimRng.new(5))
	battle.drain_events()
	return battle


func _uses(battle: Battle, id: StringName) -> int:
	var count: int = 0
	for event: SimEvent in battle.drain_events():
		if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == id:
			count += 1
	return count


func test_a_kill_by_a_passive_is_answered_once() -> void:
	var battle: Battle = _knight_and_two_foes()
	var knight: Combatant = battle.combatant(1)
	var foe: Combatant = battle.combatant(Expedition.FIRST_MONSTER_ID)
	var lands := AbilityEffect.Lands.TARGET
	knight.abilities = [
		_passive(&"finisher", AbilityDef.Trigger.LANDS_HIT, lands),
		_passive(&"reaper", AbilityDef.Trigger.KILLS, AbilityEffect.Lands.ENEMIES),
	]
	foe.health = 11
	battle.deal(knight, foe, 10, false, Battle.Via.STRIKE)
	assert_false(foe.is_alive(), "the hit left 1 health and the passive took it")
	assert_eq(_uses(battle, &"reaper"), 1, "one kill, answered once")


func test_a_share_crossed_by_a_passive_is_answered_once() -> void:
	var battle: Battle = _knight_and_two_foes()
	var knight: Combatant = battle.combatant(1)
	var foe: Combatant = battle.combatant(Expedition.FIRST_MONSTER_ID)
	knight.abilities = [
		_passive(&"finisher", AbilityDef.Trigger.LANDS_HIT, AbilityEffect.Lands.TARGET)
	]
	var desperate: AbilityDef = _passive(
		&"desperate", AbilityDef.Trigger.FALLS_BELOW, AbilityEffect.Lands.TARGET
	)
	desperate.trigger_share = 0.5
	desperate.effects[0].does = AbilityEffect.Does.HEAL
	foe.abilities = [desperate]
	foe.health = 510
	battle.deal(knight, foe, 10, false, Battle.Via.STRIKE)
	assert_lt(foe.health_fraction(), 0.51, "below the share it stood above")
	assert_eq(_uses(battle, &"desperate"), 1, "crossed once, answered once")
