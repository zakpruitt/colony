class_name CampRank
extends RefCounted
## What the camp has grown into: one of [constant NAMES], by how much stands in it. It is worked
## out from what is built, so no save holds it. Everything counted can be seen in the camp: each
## upgrade's look, each workshop's level and marks of use, each great work's stage, and each
## recruit, pet and trophy. Each rank past the first gives every hero [constant XP_A_RANK] more
## XP ([member Upgrades.standing]).

const NAMES: Array[String] = [
	"Campfire", "Bivouac", "Outpost", "Hamlet", "Village", "Stronghold", "Haven", "Colony"
]
## The share of everything there is to build at which each name is earned: a share, so more
## content moves the names on with it.
const AT: Array[float] = [0.0, 0.08, 0.18, 0.32, 0.48, 0.66, 0.84, 1.0]
## The share more XP every hero is given for each rank past the first.
const XP_A_RANK: float = 0.02
## Ticks between two countings of the camp by the simulation: ten seconds of game time, as a rank
## moves a few times in a hundred hours and the count reads everything built.
const COUNT_EVERY: int = 10 * Simulation.TICKS_PER_SECOND


## The share more XP rank [param rank], from 0, gives every hero.
static func xp_bonus(rank: int) -> float:
	return XP_A_RANK * rank


## The rank, from 0, of the camp of [param simulation] as it stands.
static func now(simulation: Simulation) -> int:
	return rank_of(points(simulation), most())


## The look, 1 to 3, an upgrade's thing stands in at [param rank] of [param max_rank]; 0 for none.
static func look_of(rank: int, max_rank: int) -> int:
	if rank <= 0:
		return 0
	if rank >= max_rank:
		return 3
	if rank * 2 >= max_rank:
		return 2
	return 1


## What stands in the camp of [param simulation], counted.
static func points(simulation: Simulation) -> int:
	var count: int = 0
	for id: StringName in Content.upgrade_ids():
		count += look_of(simulation.upgrades.rank(id), Content.upgrade(id).max_rank)
	for id: StringName in Content.workshop_ids():
		count += simulation.works.level(id) + simulation.works.finish(id)
	for id: StringName in Content.great_work_ids():
		count += simulation.works.stage(id)
	var heroes: int = simulation.party.heroes.size() + simulation.party.bench.size()
	count += maxi(heroes - Party.STARTING_CLASSES.size(), 0)
	count += simulation.pets.found().size()
	return count + simulation.expedition.travel.guardians_beaten.size()


## What stands in a camp with everything built.
static func most() -> int:
	var count: int = Content.upgrade_ids().size() * 3
	for id: StringName in Content.workshop_ids():
		count += Content.workshop(id).levels() + Content.workshop(id).finish_at.size()
	for id: StringName in Content.great_work_ids():
		count += Content.great_work(id).stages()
	count += Content.classes_in_play().size() - Party.STARTING_CLASSES.size()
	return count + Content.pet_ids().size() + Content.area_ids().size()


## The rank, from 0, that [param has] of [param whole] earns.
static func rank_of(has: int, whole: int) -> int:
	var rank: int = 0
	for i: int in AT.size():
		if has >= needs(i, whole):
			rank = i
	return rank


## What rank [param rank] asks of [param whole].
static func needs(rank: int, whole: int) -> int:
	return ceili(AT[rank] * whole)


## How far [param has] is from its rank to the next; 1 at the last.
static func share(has: int, whole: int) -> float:
	var rank: int = rank_of(has, whole)
	if rank >= AT.size() - 1:
		return 1.0
	var from: int = needs(rank, whole)
	return float(has - from) / maxi(needs(rank + 1, whole) - from, 1)
