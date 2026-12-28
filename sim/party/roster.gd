class_name Roster
extends RefCounted
## The colony's commands about who is in it: recruiting a hero whose class's artifact was found,
## by paying its request, and choosing who goes down in each role's spot. A field of [Simulation],
## kept apart from it so it has room.
##
## The colony holds one hero of each class, since every sentence in the game names a hero by its
## class, and any number of a role. One of each role goes down ([method Party.is_one_of_each]): the
## only change of the four there is puts a hero at camp in its own role's spot. A recruit joins the
## bench; a swap waits for the party's next camp, for it to stand up after a wipe or for it to set
## out on a journey, whichever is first ([SwapCamp]), so no hero leaves part way through a fight, a
## climb, a quest, a journey or the work on a gate.

## The trips: a benched hero with one, out or back with its haul not collected, is not swapped in.
## Set by [Simulation]; none without.
var gathering: Gathering

var _party: Party
var _expedition: Expedition
## Classes asked for by [method recruit], recruited in order on the next step.
var _recruits: Array[StringName] = []
## The heroes at camp asked down by [method swap] and not yet gone, by id, in order.
var _swaps: Array[int] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init(party: Party, expedition: Expedition) -> void:
	_party = party
	_expedition = expedition
	_none.make_read_only()


## Asks to recruit the hero of [param class_id] on the next step. It joins the bench then if the
## class waits at camp ([method is_waiting]) and the party can pay both prices of its request,
## which are paid, with [constant SimEvent.Kind.HERO_RECRUITED]; otherwise nothing happens.
func recruit(class_id: StringName) -> void:
	_recruits.append(class_id)


## Asks for the hero at camp [param bench_id] to go down in its role's spot, in place of the hero
## there, on the first step on which a swap is made ([method SwapCamp.is_now]); the party camps for
## it after its next won fight. An id of no hero at camp does nothing, nor one with a trip
## ([Gathering]), nor any hero for a spot already asked for.
func swap(bench_id: int) -> void:
	if can_swap(bench_id):
		_swaps.append(bench_id)
		_expedition.swap_camp.waits = true


## Whether [method swap] would take hero [param bench_id] now.
func can_swap(bench_id: int) -> bool:
	var leaving: Hero = _replaced_by(_party.hero(bench_id))
	return leaving != null and not swap_waits(leaving.id)


## The heroes at camp asked down and not yet gone, by id, in the order asked.
func waiting() -> Array[int]:
	return _swaps.duplicate()


## Its artifact found and no hero of it in the colony.
func is_waiting(class_id: StringName) -> bool:
	return _party.artifacts.has(class_id) and not _party.has_class(class_id)


## Waiting at camp, and both prices payable now.
func can_recruit(class_id: StringName) -> bool:
	return (
		Content.hero_class(class_id) != null
		and is_waiting(class_id)
		and lacks(class_id) == Vector2i.ZERO
	)


## What [param class_id]'s request still lacks of what the party holds now: x the gold short,
## y the resource short; 0 for a price paid in full or a resource not asked for.
func lacks(class_id: StringName) -> Vector2i:
	var def: HeroClassDef = Content.hero_class(class_id)
	if def == null:
		return Vector2i.ZERO
	var resource_short: int = 0
	if def.recruit_resource != &"":
		resource_short = def.recruit_resource_count - _party.resource(def.recruit_resource)
	return Vector2i(maxi(def.recruit_gold - _party.gold, 0), maxi(resource_short, 0))


## Whether a swap waiting is of hero [param hero_id], coming down or going to camp. Copies nothing,
## for a view that asks every frame.
func swap_waits(hero_id: int) -> bool:
	for coming_id: int in _swaps:
		if coming_id == hero_id or _party.heroes[_party.hero(coming_id).def().role].id == hero_id:
			return true
	return false


## The level a recruit would arrive at now: the lowest of the heroes going down.
func recruit_level() -> int:
	var lowest: int = 0
	for hero: Hero in _party.heroes:
		if lowest == 0 or hero.level < lowest:
			lowest = hero.level
	return maxi(lowest, 1)


## Every class waiting at camp, in [method Content.hero_class_ids] order.
func waiting_at_camp() -> Array[StringName]:
	var found: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		if is_waiting(class_id):
			found.append(class_id)
	return found


## Its artifact in some cache and not found yet; never so of a class not in play
## ([method HeroClassDef.in_play]) or in [constant Party.STARTING_CLASSES].
func is_hidden(class_id: StringName) -> bool:
	if Party.STARTING_CLASSES.has(class_id) or _party.artifacts.has(class_id):
		return false
	var def: HeroClassDef = Content.hero_class(class_id)
	return def != null and def.in_play()


## How many classes are hidden ([method is_hidden]).
func still_hidden() -> int:
	var hidden: int = 0
	for class_id: StringName in Content.hero_class_ids():
		hidden += 1 if is_hidden(class_id) else 0
	return hidden


## Called by [method Simulation.step] after the talent commands: recruits what was asked for and,
## when it is time for them, makes the swaps waiting. Returns the events, stamped [param tick]; on a
## step with nothing done, a shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	var swapping: bool = not _swaps.is_empty() and SwapCamp.is_now(_expedition, tick)
	if _recruits.is_empty() and not swapping:
		return _none
	var events: Array[SimEvent] = []
	if not _recruits.is_empty():
		var asked: Array[StringName] = _recruits
		_recruits = []
		for class_id: StringName in asked:
			_recruit(class_id, tick, events)
	if not swapping:
		return events
	var swaps: Array[int] = _swaps
	_swaps = []
	_expedition.swap_camp.waits = false
	for coming_id: int in swaps:
		var coming: Hero = _party.hero(coming_id)
		var leaving: Hero = _replaced_by(coming)
		if leaving != null:
			_field(coming, leaving, tick, events)
	return events


func _recruit(class_id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not can_recruit(class_id):
		return
	var def: HeroClassDef = Content.hero_class(class_id)
	_party.gold -= def.recruit_gold
	if def.recruit_resource != &"":
		var held: int = _party.resource(def.recruit_resource)
		_party.set_resource(def.recruit_resource, held - def.recruit_resource_count)
	var newest: int = 0
	for hero: Hero in _party.roster():
		newest = maxi(newest, hero.id)
	var level: int = recruit_level()
	var made := Hero.new(newest + 1, def)
	made.upgrades = _party.upgrades
	made.level = level
	made.xp = Hero.xp_for_level(level)
	made.health = made.max_health()
	_party.bench.append(made)
	var place: int = Content.hero_class_ids().find(class_id)
	events.append(
		SimEvent.new(SimEvent.Kind.HERO_RECRUITED, tick, made.id, place, def.recruit_gold)
	)


## The hero going down whose spot [param coming] would take; null for one not at camp or with a
## trip, and where the four would then not be one of each role.
func _replaced_by(coming: Hero) -> Hero:
	if coming == null or not _party.bench.has(coming) or _has_trip(coming.id):
		return null
	var place: int = coming.def().role
	var four: Array[Hero] = _party.heroes.duplicate()
	if place >= four.size():
		return null
	four[place] = coming
	return _party.heroes[place] if Party.is_one_of_each(four) else null


## [param coming] goes down at full health in its role's spot, and [param leaving] is benched.
func _field(coming: Hero, leaving: Hero, tick: int, events: Array[SimEvent]) -> void:
	_party.bench.erase(coming)
	coming.health = coming.max_health()
	_party.heroes[coming.def().role] = coming
	_party.bench.append(leaving)
	_party.bench.sort_custom(func(a: Hero, b: Hero) -> bool: return a.id < b.id)
	events.append(SimEvent.new(SimEvent.Kind.HERO_FIELDED, tick, coming.id, leaving.id))


func _has_trip(id: int) -> bool:
	return gathering != null and gathering.state_of(id) != Gathering.State.NONE
