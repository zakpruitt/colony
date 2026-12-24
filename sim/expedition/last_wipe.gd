class_name LastWipe
extends RefCounted
## How the party last went down, for the views: beaten, or out of time and by how much. Held by
## [Expedition] ([member Expedition.last_wipe]) and right whether or not a view heard the wipe. No
## rule reads it, it is not in the state hash and it is not saved.

## What the monsters had left as the fight ran out of time ([method left_at_limit]); 0 when the
## party fell, and before any wipe.
var left: int = 0


## True when the last wipe was a fight that ran out of time.
func is_out_of_time() -> bool:
	return left > 0


## What the time limit leaves of the monsters of [param battle], as it stops it with a hero
## standing: the health they have, in thousandths of all they came with, at least 1; 0 for a fight
## lost any other way. Asked before the loss, which heals them.
static func left_at_limit(battle: Battle) -> int:
	var standing: bool = false
	for fighter: Combatant in battle.heroes:
		standing = standing or fighter.is_alive()
	var limit: int = Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS)
	if battle.tick < limit or not standing:
		return 0
	var health: int = 0
	var whole: int = 0
	for monster: Combatant in battle.monsters:
		health += maxi(monster.health, 0)
		whole += monster.max_health
	return maxi(health * 1000 / maxi(whole, 1), 1)
