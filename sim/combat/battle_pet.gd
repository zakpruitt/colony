class_name BattlePet
extends RefCounted
## The pet in one fight, held by [Battle] as [member Battle.pet]: no fighter. It is in neither
## side's list and holds no ground, so nobody aims at it, nothing hurts it, and it changes neither
## when the fight ends nor who wins. Every [member PetDef.every] seconds, the first
## [member PetDef.at_start] seconds in, it uses its [member PetDef.effect] by the rules a hero's
## effects follow, while a hero stands.
##
## Its [member fighter] answers [method Battle.combatant] to [constant PetDef.COMBATANT_ID], so the
## statuses it leaves credit it. That fighter's damage is the heroes' mean as the fight began,
## which an effect measured by the fighter's damage (a burn) is a share of.

## The pet's definition.
var def: PetDef
## The pet as the rules of abilities see it: on the heroes' side, standing, and in no list.
var fighter: Combatant

## The battle tick of its next use: a use that finds nobody to land on waits for the next tick
## that does.
var _next_tick: int
## Its effect as an ability, made once, named for the pet: what [BattleAbilities] uses.
var _ability: AbilityDef
## 1.0 if the heroes face right (toward larger x), -1.0 if they face left.
var _forward: float


## The pet [param pet] in a fight of [param heroes], who face [param forward] (1.0 right).
func _init(pet: PetDef, heroes: Array[Combatant], forward: float) -> void:
	def = pet
	_forward = forward
	fighter = Combatant.new()
	fighter.id = PetDef.COMBATANT_ID
	fighter.team = Combatant.Team.HEROES
	fighter.def_id = pet.id
	fighter.max_health = 1
	fighter.health = 1
	var total: int = 0
	for hero: Combatant in heroes:
		total += hero.damage
	fighter.damage = roundi(float(total) / heroes.size()) if not heroes.is_empty() else 0
	_ability = AbilityDef.new()
	_ability.id = pet.id
	_ability.display_name = pet.display_name
	_ability.kind = AbilityDef.Kind.PASSIVE
	_ability.effects = [pet.effect]
	_next_tick = Combatant.seconds_to_ticks(pet.at_start, 0)


## Uses the pet's effect if its time has come, a hero stands and the effect lands on someone,
## with a [constant SimEvent.Kind.PET_ACTED] before what it does. Called by [method Battle.step]
## once a tick.
func act(battle: Battle) -> void:
	if battle.tick < _next_tick:
		return
	var front: Combatant = _front(battle)
	if front == null:
		return
	fighter.x = front.x
	var target: Combatant = _target(battle, front)
	if target == null or not BattleAbilities.lands_any(battle, fighter, _ability, target):
		return
	battle.record(SimEvent.Kind.PET_ACTED, fighter.id, target.id).ability_id = def.id
	BattleAbilities.use(battle, fighter, _ability, target, false)
	_next_tick = battle.tick + Combatant.seconds_to_ticks(def.every)


## The pet as plain values for the state hash.
func hash_parts() -> Array:
	return [def.id, _next_tick, fighter.damage]


## The standing hero furthest toward the monsters, the first on a tie; null when none stands.
func _front(battle: Battle) -> Combatant:
	var front: Combatant = null
	for hero: Combatant in battle.heroes:
		if hero.is_alive() and (front == null or hero.x * _forward > front.x * _forward):
			front = hero
	return front


## Whom the effect is aimed at: for one that helps, the standing hero with the lowest share of
## health while it is hurt; for one that hurts, the monster nearest [param front], as a strike of
## its would choose it. Null when there is none.
func _target(battle: Battle, front: Combatant) -> Combatant:
	if not def.effect.is_helpful():
		return battle.aim.best_enemy(front, AbilityDef.Aim.NEAREST_ENEMY)
	var weakest: Combatant = null
	for hero: Combatant in battle.heroes:
		if not hero.is_alive() or hero.health >= hero.max_health:
			continue
		if weakest == null or hero.health_fraction() < weakest.health_fraction():
			weakest = hero
	return weakest
