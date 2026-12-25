class_name AreaMastery
extends RefCounted
## How well the party knows each area: the monsters it has killed there (a guardian counts
## [constant GUARDIAN_KILLS]), and the rank those kills earn, up to [constant RANKS]. Rank
## [code]n[/code] asks [code]KILLS * n * n[/code] kills, so each rank asks more than the one
## before. Each rank adds [constant SHARE] to the gold and the resources the party is given in
## that area ([method bonus]); the XP is not touched.
##
## Held by [Expedition] ([member Expedition.mastery]), which tells it of every monster killed
## ([method count]); a rank gained is told as MASTERY_GAINED. The kills are saved ([AreaSave])
## and in the state hash once any area has one.

const KILLS: int = 75
const RANKS: int = 20
const SHARE: float = 0.04
## What a guardian killed counts for.
const GUARDIAN_KILLS: int = 10

## The expedition that holds this, weakly, so neither keeps the other alive.
var _run: WeakRef
## The kills in each area, by id; an area with none is left out.
var _kills: Dictionary[StringName, int] = {}


func _init(run: Expedition) -> void:
	_run = weakref(run)


## The rank of the party's mastery of [param area]: 0 to [constant RANKS].
func rank(area: StringName) -> int:
	return rank_of(kills(area))


## The rank [param killed] kills earn: the highest [code]n[/code], to [constant RANKS], with
## [code]KILLS * n * n[/code] at most [param killed].
static func rank_of(killed: int) -> int:
	var earned: int = mini(floori(sqrt(float(maxi(killed, 0)) / KILLS)), RANKS)
	# The square root of a float may land a hair either side of a whole rank.
	while earned < RANKS and KILLS * (earned + 1) * (earned + 1) <= killed:
		earned += 1
	while earned > 0 and KILLS * earned * earned > killed:
		earned -= 1
	return earned


## The kills counted in [param area].
func kills(area: StringName) -> int:
	return _kills.get(area, 0)


## The kills [param area]'s next rank asks for; 0 at the last.
func next_at(area: StringName) -> int:
	var next: int = rank(area) + 1
	return 0 if next > RANKS else KILLS * next * next


## How far the kills in [param area] have come from its rank toward the next: 0 as a rank is
## earned, short of 1 until the next is, and 1 at the last.
func share(area: StringName) -> float:
	var earned: int = rank(area)
	if earned >= RANKS:
		return 1.0
	var from: int = KILLS * earned * earned
	return float(kills(area) - from) / float(next_at(area) - from)


## What the gold and resources given in [param area] are multiplied by: 1.0 and
## [constant SHARE] a rank.
func bonus(area: StringName) -> float:
	return 1.0 + SHARE * rank(area)


## A monster was killed in [param area] ([param guardian]: a guardian, which counts
## [constant GUARDIAN_KILLS]); each rank it gains is told as MASTERY_GAINED.
func count(area: StringName, guardian: bool) -> void:
	var before: int = rank(area)
	_kills[area] = kills(area) + (GUARDIAN_KILLS if guardian else 1)
	var after: int = rank(area)
	if after == before:
		return
	var run: Expedition = _run.get_ref()
	var place: int = Content.area_ids().find(area)
	for reached: int in range(before + 1, after + 1):
		run._emit(SimEvent.Kind.MASTERY_GAINED, -1, place, reached)


## Sets the kills of [param area] to [param killed] without telling of a rank: a save loaded.
func restore(area: StringName, killed: int) -> void:
	if killed <= 0:
		_kills.erase(area)
	else:
		_kills[area] = killed


## The kills as plain values, for the state hash: nothing while no area has one, so a run
## before any kill hashes as one made before mastery.
func hash_parts() -> Array:
	if _kills.is_empty():
		return []
	var each: Array = []
	for id: StringName in Content.area_ids():
		each.append(_kills.get(id, 0))
	return [["mastery", each]]
