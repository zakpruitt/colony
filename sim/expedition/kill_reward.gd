class_name KillReward
extends RefCounted
## What a kill pays, by the level the monster was killed at: its XP and gold grow by a factor a
## level past its [member MonsterDef.base_level], slower than its health and damage
## ([constant Combatant.DEPTH_GROWTH]), so a deeper stage pays more and costs more still. On an
## area's deep stages it counts more than once ([method AreaDef.xp_times], [method
## AreaDef.gold_times]). Reading changes nothing.

## How much a kill's gold grows a level past the monster's base level (compounding).
const GOLD_GROWTH: float = 1.08
## How much a kill's XP grows a level past the monster's base level (compounding).
const XP_GROWTH: float = 1.05


## The XP each hero is given for [param def] killed at [param level], counted [param times] over,
## before what a champion adds.
static func xp(def: MonsterDef, level: int, times: float = 1.0) -> int:
	return roundi(def.xp * growth(XP_GROWTH, def, level) * times)


## The gold [param rolled] (between [member MonsterDef.gold_min] and
## [member MonsterDef.gold_max]) is worth for [param def] killed at [param level], counted
## [param times] over, before the vault's factor, a champion's and the gold upgrade.
static func gold(rolled: int, def: MonsterDef, level: int, times: float = 1.0) -> int:
	return roundi(rolled * growth(GOLD_GROWTH, def, level) * times)


## The factor [param per_level] gives [param def] at [param level]: compounded once a level past
## its base level, 1 at or below it.
static func growth(per_level: float, def: MonsterDef, level: int) -> float:
	return pow(per_level, maxi(level - def.base_level, 0))
