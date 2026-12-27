class_name BattleAim
extends RefCounted
## Whom a fighter of a [Battle] aims at: its sides, who may be struck, the enemy it strikes and the
## ally a mending strike goes to. A field of [Battle]: it reads the battle's two sides and changes
## nothing, and builds no list and no object a call.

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


## The living enemy [param c] may aim at that is nearest, weakest (the lowest share of health) or
## furthest, by [param aim], or null. It may aim at those that are not untouchable, or if every one
## of them is, at all of them; on a tie, at the first in its side's order. One pass, keeping the
## best of each kind, so the choice makes no list.
func best_enemy(c: Combatant, aim: AbilityDef.Aim) -> Combatant:
	var open: Combatant = null
	var open_score: float = 0.0
	var shut: Combatant = null
	var shut_score: float = 0.0
	for enemy: Combatant in enemies_of(c):
		if not enemy.is_alive():
			continue
		# Larger is better, and only a strictly better one replaces the first found.
		var score: float = absf(enemy.x - c.x)
		if aim == AbilityDef.Aim.NEAREST_ENEMY:
			score = -score
		elif aim == AbilityDef.Aim.WEAKEST_ENEMY:
			score = -enemy.health_fraction()
		if untouchable(c, enemy):
			if shut == null or score > shut_score:
				shut = enemy
				shut_score = score
		elif open == null or score > open_score:
			open = enemy
			open_score = score
	return open if open != null else shut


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
