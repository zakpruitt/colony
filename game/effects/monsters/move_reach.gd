class_name MoveReach
extends RefCounted
## How much of a monster's ability would land on a hero if it landed now: what the battle answers
## for each of its effects ([method BattleAbilities.lands_on]), counted.

## None of it; some, or all of an ability whose effects reach alike; or all of one whose effects
## do not (a stun that stops short of where the blow does).
enum Hold { CLEAR, REACHED, WHOLE }


## How much of [param ability], which fighter [param source] winds up in [param battle], would
## land on hero [param hero_id] now.
static func on(battle: Battle, source: int, hero_id: int, ability: AbilityDef) -> Hold:
	if battle == null:
		return Hold.CLEAR
	var user: Combatant = battle.combatant(source)
	var hero: Combatant = battle.combatant(hero_id)
	var target: Combatant = battle.combatant(user.target_id) if user != null else null
	if hero == null or target == null:
		return Hold.CLEAR
	var landing: int = 0
	var alike: bool = true
	var first: AbilityEffect = ability.effects[0]
	for effect: AbilityEffect in ability.effects:
		alike = alike and effect.lands == first.lands and effect.radius == first.radius
		if BattleAbilities.lands_on(battle, user, effect, target, hero, target.x):
			landing += 1
	if landing == 0:
		return Hold.CLEAR
	return Hold.WHOLE if not alike and landing == ability.effects.size() else Hold.REACHED
