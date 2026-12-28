class_name LastWipe
extends RefCounted
## How close the last fight the party lost was, for the views. Held by [Expedition]
## ([member Expedition.last_wipe]) and right whether or not a view heard the wipe. No rule reads it,
## it is not in the state hash and it is not saved.

## What the monsters had left as the last hero fell, in thousandths of all they came with
## ([method left_of]); 0 after a wipe outside a fight, and before any wipe.
var left: int = 0


## The health [param monsters], the fallen among them, have between them, in thousandths of all
## they came with: at least 1 while one of them stands. Asked before a loss heals them.
static func left_of(monsters: Array[Combatant]) -> int:
	var health: int = 0
	var whole: int = 0
	for monster: Combatant in monsters:
		health += maxi(monster.health, 0)
		whole += monster.max_health
	return maxi(health * 1000 / whole, 1) if health > 0 else 0
