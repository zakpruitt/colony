class_name MoveReach
extends RefCounted
## Whom a monster's ability would land on if it landed now, read from its data and from where the
## fight's fighters stand, as [BattleAbilities] will land it. It changes nothing.

## How much of an ability reaches a hero: none of it; some, or all of one that reaches everyone it
## reaches alike; or all of one that reaches others only in part (a stun that stops short of where
## the blow does).
enum Hold { CLEAR, REACHED, WHOLE }


## How much of [param ability], which fighter [param source] winds up in [param battle], would
## reach hero [param hero_id] now. Nothing reaches a fallen or an untouchable hero.
static func on(battle: Battle, source: int, hero_id: int, ability: AbilityDef) -> Hold:
	var user: Combatant = battle.combatant(source) if battle != null else null
	var hero: Combatant = battle.combatant(hero_id) if battle != null else null
	if user == null or hero == null or not hero.is_alive():
		return Hold.CLEAR
	if battle.aim.untouchable(user, hero):
		return Hold.CLEAR
	var reached: int = 0
	var nearest: float = INF
	var furthest: float = 0.0
	for effect: AbilityEffect in ability.effects:
		var far: float = _radius(effect)
		nearest = minf(nearest, far)
		furthest = maxf(furthest, far)
		if _lands_on(battle, user, hero, effect):
			reached += 1
	if reached == 0:
		return Hold.CLEAR
	return Hold.WHOLE if nearest < furthest and reached == ability.effects.size() else Hold.REACHED


## True when [param effect] of [param user] would land on [param hero].
static func _lands_on(
	battle: Battle, user: Combatant, hero: Combatant, effect: AbilityEffect
) -> bool:
	var from: float = user.x
	match effect.lands:
		AbilityEffect.Lands.ENEMIES:
			pass
		AbilityEffect.Lands.TARGET:
			return user.target_id == hero.id
		AbilityEffect.Lands.AROUND_TARGET, AbilityEffect.Lands.GROUND:
			var target: Combatant = battle.combatant(user.target_id)
			if target == null:
				return false
			from = target.x
		_:
			return false
	return absf(hero.x - from) <= _radius(effect) + Battle.EPSILON


## How far [param effect] reaches, in tiles; without end for one on every enemy.
static func _radius(effect: AbilityEffect) -> float:
	if effect.lands == AbilityEffect.Lands.ENEMIES and effect.radius <= 0.0:
		return INF
	return effect.radius
