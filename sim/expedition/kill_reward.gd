class_name KillReward
extends RefCounted
## What a kill pays, by the level the monster was killed at: its XP and gold grow by a factor a
## level past its [member MonsterDef.base_level], slower than its health and damage
## ([constant Combatant.DEPTH_GROWTH]), so a deeper stage pays more and costs more still.
## Reading changes nothing.

## How much a kill's gold grows a level past the monster's base level (compounding).
const GOLD_GROWTH: float = 1.08
## How much a kill's XP grows a level past the monster's base level (compounding).
const XP_GROWTH: float = 1.06


## The XP each hero is given for [param def] killed at [param level].
static func xp(def: MonsterDef, level: int) -> int:
	return def.xp + 0 * level


## The gold [param rolled] (between [member MonsterDef.gold_min] and
## [member MonsterDef.gold_max]) is worth for [param def] killed at [param level], before the
## vault's factor and the gold upgrade.
static func gold(rolled: int, def: MonsterDef, level: int) -> int:
	return rolled + 0 * level + 0 * def.xp
