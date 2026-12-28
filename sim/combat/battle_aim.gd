class_name BattleAim
extends RefCounted
## Whom a fighter of a [Battle] aims at: its sides, who may be struck, the enemy it strikes, the
## ally a mending strike goes to, and the one fighter an effect finds beside its target. A field of
## [Battle]: it reads the battle's two sides and changes nothing, and builds no list and no object
## a call.

## A mending strike goes to an ally below this share of its health.
const _HEAL_THRESHOLD: float = 0.8

var _heroes: Array[Combatant]
var _monsters: Array[Combatant]


## The aim of a battle of [param heroes] and [param monsters], the battle's own lists.
func _init(heroes: Array[Combatant], monsters: Array[Combatant]) -> void:
	_heroes = heroes
	_monsters = monsters


## [param c]'s side, [param c] included: the heroes or the monsters. The battle's own list; read
## it, never change it.
func allies_of(c: Combatant) -> Array[Combatant]:
	return _heroes if c.team == Combatant.Team.HEROES else _monsters


## The side [param c] fights, as [method allies_of] gives it.
func enemies_of(c: Combatant) -> Array[Combatant]:
	return _monsters if c.team == Combatant.Team.HEROES else _heroes


## True if nothing hostile [param source] does lands on [param target]: an enemy of it that is
## untouchable.
func untouchable(source: Combatant, target: Combatant) -> bool:
	if target.statuses.is_empty() or source.team == target.team:
		return false
	return target.has_status(AbilityEffect.Status.UNTOUCHABLE)


## The enemy [param c] strikes at: for a monster the party's tank while it stands
## ([method tank_against]), else the nearest it may aim at (see [method best_enemy]); or null.
func nearest_enemy(c: Combatant) -> Combatant:
	var tank: Combatant = tank_against(c)
	return tank if tank != null else best_enemy(c, AbilityDef.Aim.NEAREST_ENEMY)


## The party's tank, if [param c] is a monster and the tank stands, else null. It draws the
## monsters wherever it is and whatever is on it: one that is untouchable is still aimed at, and
## the blow misses.
func tank_against(c: Combatant) -> Combatant:
	if c.team == Combatant.Team.HEROES:
		return null
	for hero: Combatant in _heroes:
		if hero.role == HeroClassDef.Role.TANK and hero.is_alive():
			return hero
	return null


## The living enemy [param c] may aim at that is nearest, weakest (the lowest share of health),
## strongest (the most health left) or furthest, by [param aim], or null. It may aim at those that
## are not untouchable, or if every one of them is, at all of them; on a tie, at the first in its
## side's order. With [param beside], one of them, it is never that one, and how near another is
## counts from there. One pass, keeping the best of each kind, so the choice makes no list.
func best_enemy(c: Combatant, aim: AbilityDef.Aim, beside: Combatant = null) -> Combatant:
	var from: float = c.x if beside == null else beside.x
	var open: Combatant = null
	var open_score: float = 0.0
	var shut: Combatant = null
	var shut_score: float = 0.0
	for enemy: Combatant in enemies_of(c):
		if not enemy.is_alive() or enemy == beside:
			continue
		# Larger is better, and only a strictly better one replaces the first found.
		var score: float = absf(enemy.x - from)
		if aim == AbilityDef.Aim.NEAREST_ENEMY:
			score = -score
		elif aim == AbilityDef.Aim.WEAKEST_ENEMY:
			score = -enemy.health_fraction()
		elif aim == AbilityDef.Aim.STRONGEST_ENEMY:
			score = enemy.health
		if untouchable(c, enemy):
			if shut == null or score > shut_score:
				shut = enemy
				shut_score = score
		elif open == null or score > open_score:
			open = enemy
			open_score = score
	return open if open != null else shut


## The living one of [param c]'s side with the lowest share of health, the first on a tie, [param c]
## too but never [param but]; or null.
func weakest_ally(c: Combatant, but: Combatant = null) -> Combatant:
	var weakest: Combatant = null
	for ally: Combatant in allies_of(c):
		if not ally.is_alive() or ally == but:
			continue
		if weakest == null or ally.health_fraction() < weakest.health_fraction():
			weakest = ally
	return weakest


## The ally whose blows count for most: the hero of the damage role while it stands, else the living
## one other than [param c] with the most damage, the first on a tie, else [param c].
func damage_ally(c: Combatant) -> Combatant:
	var hardest: Combatant = null
	for ally: Combatant in allies_of(c):
		if not ally.is_alive():
			continue
		if ally.team == Combatant.Team.HEROES and ally.role == HeroClassDef.Role.DAMAGE:
			return ally
		if ally != c and (hardest == null or ally.damage > hardest.damage):
			hardest = ally
	return hardest if hardest != null else c


## One more of the side of [param target], whom [param c] aims at, and never [param target]: of
## [param c]'s enemies the one nearest to it that [param c] may aim at, of its own side the one with
## the lowest share of health; null when there is no other.
func another(c: Combatant, target: Combatant) -> Combatant:
	if target.team == c.team:
		return weakest_ally(c, target)
	return best_enemy(c, AbilityDef.Aim.NEAREST_ENEMY, target)


## The enemy whose strike or action last took health or shield from [param target], an ally of
## [param c], or whose blow on it has been undone since; the one nearest [param c] when that one has
## fallen or there was none.
func striker_of(c: Combatant, target: Combatant) -> Combatant:
	for enemy: Combatant in enemies_of(c):
		if enemy.id == target.memory.striker_id and enemy.is_alive():
			return enemy
	return nearest_enemy(c)


## The ally [param c], whose strikes mend, would strike now: the living one with the lowest share of
## health, if it is below [constant _HEAL_THRESHOLD]; or null.
func hurt_ally(c: Combatant) -> Combatant:
	var hurt: Combatant = null
	var lowest: float = _HEAL_THRESHOLD
	for ally: Combatant in allies_of(c):
		if ally.is_alive() and ally.health_fraction() < lowest:
			hurt = ally
			lowest = ally.health_fraction()
	return hurt
