class_name Champions
extends RefCounted
## Champions: now and then one ordinary monster of a chamber is tougher and worth more killed.
## Kept apart from [Expedition], as [ResourceDrops] is.
##
## Whether a chamber holds one is rolled on a stream of its own ([ChamberRules.monsters_of] forks
## it beside the encounter's), so the monsters, their count and their places are what they would
## be without champions, and a chamber rolled again from the seed (after a load) holds the same.

## Each ordinary monster placed from [constant FROM_STAGE] on is a champion one time in this many.
const ONE_IN: int = 40
## The first stage of an area that holds champions.
const FROM_STAGE: int = 2
## A champion's health against its kind's at its level.
const HEALTH_TIMES: int = 4
## A champion's damage against its kind's at its level.
const DAMAGE_TIMES: float = 1.4
## A champion's kill pays this many times its kind's gold.
const GOLD_TIMES: int = 3
## A champion's kill pays this many times its kind's XP.
const XP_TIMES: int = 2
## A champion always drops the area's resource, this many times its kind's drop.
const DROP_TIMES: int = 2
## A champion's kill rolls for its kind's charm and pet at this many times the chance.
const FIND_TIMES: int = 10


## Crowns at most one of [param monsters], placed on stage [param stage] of [param area], a
## champion: each ordinary one (no guardian) one time in [constant ONE_IN], drawn from
## [param rng], a stream nothing else draws from.
static func crown(monsters: Array[Combatant], area: AreaDef, stage: int, rng: SimRng) -> void:
	if area == null or stage < FROM_STAGE:
		return
	var ordinary: Array[Combatant] = []
	for monster: Combatant in monsters:
		if not Content.monster(monster.def_id).guardian:
			ordinary.append(monster)
	# One roll for the chamber at the count's share, then one of them: each is crowned one time in
	# ONE_IN, and never two.
	if ordinary.is_empty() or not rng.chance(float(ordinary.size()) / ONE_IN):
		return
	var champion: Combatant = ordinary[rng.next_int(0, ordinary.size() - 1)]
	champion.champion = true
	champion.max_health *= HEALTH_TIMES
	champion.health = champion.max_health
	champion.damage = roundi(champion.damage * DAMAGE_TIMES)


## What [param dead]'s kill pays in gold times its kind's: [constant GOLD_TIMES] for a
## champion, else 1.
static func gold_times(dead: Combatant) -> int:
	return GOLD_TIMES if dead.champion else 1


## What [param dead]'s kill pays in XP times its kind's: [constant XP_TIMES] for a champion,
## else 1.
static func xp_times(dead: Combatant) -> int:
	return XP_TIMES if dead.champion else 1


## The one-in of a find of [param one_in_kind] for [param dead]'s kill: [constant FIND_TIMES]
## times the chance for a champion.
static func find_one_in(dead: Combatant, one_in_kind: int) -> int:
	if not dead.champion:
		return one_in_kind
	return maxi(roundi(float(one_in_kind) / FIND_TIMES), 1)


## [param run]'s encounter begins with [param monsters]: each champion among them is reported
## as [constant SimEvent.Kind.CHAMPION_MET].
static func on_met(run: Expedition, monsters: Array[Combatant]) -> void:
	for monster: Combatant in monsters:
		if monster.champion:
			_tell(run, SimEvent.Kind.CHAMPION_MET, monster)


## [param dead] fell in [param run]'s fight: a champion's death is reported as
## [constant SimEvent.Kind.CHAMPION_SLAIN].
static func on_slain(run: Expedition, dead: Combatant) -> void:
	if dead.champion:
		_tell(run, SimEvent.Kind.CHAMPION_SLAIN, dead)


static func _tell(run: Expedition, kind: SimEvent.Kind, monster: Combatant) -> void:
	run._emit(kind, monster.id, -1, Content.monster_ids().find(monster.def_id))
