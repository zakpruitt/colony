class_name Blow
extends RefCounted
## One blow of a fight, as it comes to whoever it strikes ([method Battle.land_blow]): who deals it,
## how hard it is and what deals it. Fighters keep some of theirs ([FightMemory]), so it knows the
## two by their ids alone.

## How many times as hard a critical blow is, before armour.
const CRITICAL: float = 2.0

## The [member Combatant.id] of who deals it and of whom it strikes.
var source_id: int
var target_id: int
var via: Battle.Via
## Its damage, before a shield takes a part.
var amount: int
var critical: bool = false
## Of the chance it had to be critical, the share that a keen status gave; 0 for one that is not
## critical, or is so by no chance.
var keen: float = 0.0
## How many passives deep it is ([method BattleAbilities.fire]).
var chain: int = 0
## What deals it, as [member SimEvent.ability_id], [member SimEvent.status] and
## [member SimEvent.later] say it.
var by: StringName = &""
var status: int = -1
var later: bool = false
## True for a blow that happens again or strikes back for one undone ([enum AbilityEffect.Does]):
## it is no blow of the fighter's own to repeat.
var again: bool = false
## Its number among the blows that have waited on its target in the fight, from 0
## ([method FightMemory.hold]); -1 for one that has not.
var waited: int = -1
## The health it took, set as it lands.
var took: int = 0


func _init(source: Combatant, target: Combatant, dealt_via: Battle.Via, damage: int = 0) -> void:
	source_id = source.id
	target_id = target.id
	via = dealt_via
	amount = damage


## True for an ordinary strike's or an action's, which a passive that answers a hit answers.
func is_struck() -> bool:
	return via == Battle.Via.STRIKE or via == Battle.Via.ACTION
