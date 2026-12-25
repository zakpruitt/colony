class_name AreaTravel
extends RefCounted
## The areas as the expedition keeps them: which are open, the safe and furthest stage
## of each area the party is not in, each area's labyrinth, and a journey asked for or under way.
## Kept apart from [Expedition] so its file stays under gdlint's 1000 lines.

## Seconds the party spends on the way from one area to another.
const JOURNEY_SECONDS: float = 10.0
## What a destination asked for waits for the end of.
const _BUSY: Array[Expedition.State] = [
	Expedition.State.FIGHTING, Expedition.State.REVIVING, Expedition.State.WORKING
]

## Areas open to the party, by id.
var open: Dictionary[StringName, bool] = {}
## Vector2i(safe stage, furthest stage) of each area the party has been in and is not in now. The
## area it is in keeps them in [member Expedition.last_stable_depth] and
## [member Expedition.deepest_depth].
var stages: Dictionary[StringName, Vector2i] = {}
## Areas whose guardian the party has beaten at least once, by id.
var guardians_beaten: Dictionary[StringName, bool] = {}
## The deepest stage of each area whose guardian the party has beaten, by area id.
var guardian_stages: Dictionary[StringName, int] = {}
## A destination asked for by a command, taken up once the party is free to go; &"" when none.
var pending_area: StringName = &""
var pending_stage: int = 0
## While the party is on its way: the stage asked for, and the tick it arrives on.
var stage: int = 0
var arrive_tick: int = 0
## True once a target was chosen during the journey: that target, not [member stage], is the
## target on arrival.
var target_chosen: bool = false

var _labyrinths: Dictionary[StringName, Labyrinth] = {}
## The last answer of [method kill_gold], and the level it counted each area by, in area order (0
## for one not open). Worked out from the rest, so neither saved nor hashed.
var _kill_gold: float = 0.0
var _kill_levels: Array[int] = []
## The expedition these areas are of, for [method progress_of], held weakly: it holds this, and
## a strong reference both ways would keep the two alive for ever.
var _run: WeakRef


## The areas of a new game for [param run], the expedition that holds them: those opened by no
## other are open, and [param first] is the first area's labyrinth.
func _init(first: Labyrinth, run: Expedition) -> void:
	_run = weakref(run)
	run._party.upgrades.see_beaten(guardians_beaten)
	for id: StringName in Content.area_ids():
		if Content.area(id).opened_by == &"":
			open[id] = true
	var ids: Array[StringName] = Content.area_ids()
	if not ids.is_empty():
		_labyrinths[ids[0]] = first


## Asks to send the party to [param stage] (1 or more) of area [param id]. Whether the area is open
## is judged now: a closed one is ignored. The party goes once it is free
## (after any fight or quest, and up from a wipe); on its way, it turns to the new destination
## and starts the journey again.
func ask(id: StringName, stage_asked: int) -> void:
	if not open.has(id):
		return
	pending_area = id
	pending_stage = maxi(stage_asked, 1)


## Forgets a destination asked for that the party has not left for yet; a journey under way is
## left as it is.
func call_off() -> void:
	pending_area = &""
	pending_stage = 0


## The first area by order: where a new game starts.
static func first_area() -> StringName:
	var ids: Array[StringName] = Content.area_ids()
	return ids[0] if not ids.is_empty() else &""


## What the streams of area [param id] are forked under: nothing for the first area, whose
## labyrinth and rolls are the seed's own, and "area/<id>/" for every other.
static func label(id: StringName) -> String:
	return "" if id == first_area() else "area/" + String(id) + "/"


## The labyrinth of area [param id], made from the first area's seed, in its shape, once and
## then kept.
func labyrinth(id: StringName) -> Labyrinth:
	if not _labyrinths.has(id):
		var first: Labyrinth = _labyrinths[first_area()]
		_labyrinths[id] = Labyrinth.new(first.seed_value, label(id), first.shape)
	return _labyrinths[id]


## Opens every area that beating [param beaten]'s guardian opens and was not open yet; returns
## them, in area order.
func open_after(beaten: StringName) -> Array[StringName]:
	var opened: Array[StringName] = []
	for id: StringName in Content.area_ids():
		if Content.area(id).opened_by == beaten and not open.has(id):
			open[id] = true
			opened.append(id)
	return opened


## The open areas, in area order.
func open_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in Content.area_ids():
		if open.has(id):
			ids.append(id)
	return ids


## True if the party may be sent to area [param area_id]: it is open from the start, or its
## opener's guardian has been beaten.
func is_open(area_id: StringName) -> bool:
	return open.has(area_id)


## The safe stage (x) and furthest stage (y) of area [param area_id]; Vector2i(1, 0) for an area
## the party has never been in.
func progress_of(area_id: StringName) -> Vector2i:
	var run: Expedition = _run.get_ref()
	if run == null:
		return stages.get(area_id, Vector2i(1, 0))
	return progress(run, area_id)


## The gold an average kill is worth at the best of the open areas' last safe stages, before any
## bonus. It is the same wherever the party stands; an area never been in counts by its stage 1,
## where a journey there would arrive. The monsters are asked again only once an open area's safe
## stage or the areas open have changed, as the trader's tab asks for this many times a second.
func kill_gold() -> float:
	var ids: Array[StringName] = Content.area_ids()
	var moved: bool = _kill_levels.size() != ids.size()
	_kill_levels.resize(ids.size())
	for i: int in ids.size():
		var level: int = 0
		if open.has(ids[i]):
			level = Content.area(ids[i]).level_at(progress_of(ids[i]).x)
		if _kill_levels[i] != level:
			_kill_levels[i] = level
			moved = true
	if moved:
		_kill_gold = 0.0
		for level: int in _kill_levels:
			if level > 0:
				_kill_gold = maxf(_kill_gold, QuestDef.kill_value(level).x)
	return _kill_gold


## True once area [param area_id]'s guardian has been beaten at least once; a save keeps it.
func is_beaten(area_id: StringName) -> bool:
	return guardians_beaten.has(area_id)


## Notes that the guardian of [param at_stage] of area [param area_id] has been beaten.
func note_beaten(area_id: StringName, at_stage: int) -> void:
	guardians_beaten[area_id] = true
	guardian_stages[area_id] = maxi(beaten_stage(area_id), at_stage)


## The deepest stage of area [param area_id] whose guardian the party has beaten; 0 with none.
func beaten_stage(area_id: StringName) -> int:
	return guardian_stages[area_id] if guardian_stages.has(area_id) else 0


## The areas as plain values, for the expedition's state hash.
func hash_parts() -> Array:
	var kept: Array = []
	for id: StringName in Content.area_ids():
		if stages.has(id):
			kept.append([id, stages[id]])
	var parts: Array = [open_ids(), kept, pending_area, pending_stage, stage, arrive_tick]
	if target_chosen:
		parts.append(true)  # only when set, to keep the hash of a run without a journey
	if not guardians_beaten.is_empty():
		# Only when one is beaten, to keep the hash of a run that beats no guardian.
		var ids: Array[StringName] = []
		for id: StringName in Content.area_ids():
			if guardians_beaten.has(id):
				ids.append(id)
		parts.append(["beaten", ids])
		for id: StringName in ids:
			# Only past the area's first guardian, which being in the list says.
			if beaten_stage(id) > Content.area(id).guardian_stage:
				parts.append([id, guardian_stages[id]])
	return parts


## The safe stage (x) and furthest stage (y) of area [param id] for [param run]; Vector2i(1, 0)
## for an area the party has never been in.
func progress(run: Expedition, id: StringName) -> Vector2i:
	if id == run._here.id:
		return Vector2i(run.last_stable_depth, run.deepest_depth)
	return stages.get(id, Vector2i(1, 0))


## While [param run] is JOURNEYING, the stage it will arrive at: the stage asked for, or the
## area's safe stage if that is nearer. Otherwise its depth.
func journey_stage(run: Expedition) -> int:
	if run.state != Expedition.State.JOURNEYING:
		return run.depth
	return mini(stage, progress(run, run.area).x)


## Sets [param run]'s areas up from a save, before [method Arrival.from_save]: it is in
## [param area_id], [param opened] are open and [param others] holds the other areas' stages.
func restore(
	run: Expedition,
	area_id: StringName,
	opened: Array[StringName],
	others: Dictionary[StringName, Vector2i]
) -> void:
	for id: StringName in opened:
		open[id] = true
	stages = others.duplicate()
	_enter(run, area_id)


## The target [param run] will have on arrival: one chosen on the way, or the stage asked for.
func arrival_target(run: Expedition) -> int:
	return run.target_depth if target_chosen else stage


## True if [param run]'s next step sends it on its way: a destination is asked for, and no fight or
## quest is in hand and the party stands.
static func leaves_now(run: Expedition) -> bool:
	if run.travel.pending_area == &"" or run.work.found().y >= 0:
		return false
	return not _BUSY.has(run.state)


## [param run] leaves for the destination asked for: a rest it leaves ends (REST_ENDED), and it is
## on its way from this tick, standing where it was until it arrives. The journey is a rest: fallen
## heroes stand and everyone heals as [constant JOURNEY_SECONDS] of resting would. A new
## destination asked for on the way turns it there and starts the journey again.
func depart(run: Expedition) -> void:
	if run.state == Expedition.State.RESTING:
		run._emit(SimEvent.Kind.REST_ENDED)
	if run.state != Expedition.State.JOURNEYING:
		run._rest_ticks = 0
		run._rest_start.clear()
		for hero: Hero in run._party.heroes:
			run._rest_start[hero.id] = hero.health
	run.area = pending_area
	pending_area = &""
	stage = pending_stage
	target_chosen = false
	arrive_tick = run._tick + Combatant.seconds_to_ticks(JOURNEY_SECONDS)
	run._pending_target = 0
	run.state = Expedition.State.JOURNEYING


## One tick on the way: the heroes heal as resting does, up to [constant JOURNEY_SECONDS] of it in
## all however often the journey restarts, and the party arrives when the time is up.
func journey(run: Expedition) -> void:
	if run._rest_ticks < Combatant.seconds_to_ticks(JOURNEY_SECONDS):
		run._rest_ticks += 1
		RestHealing.heal(run)
	if run._tick >= arrive_tick:
		arrive(run)


## [param run] arrives, alive and its health unchanged, at the start of the stage asked for (or the
## area's safe stage, if that is nearer), with the stage asked for as its target.
func arrive(run: Expedition) -> void:
	var wanted: int = stage
	stages[run._here.id] = Vector2i(run.last_stable_depth, run.deepest_depth)
	_enter(run, run.area)
	run.depth = mini(wanted, run.last_stable_depth)
	run.deepest_depth = maxi(run.deepest_depth, run.depth)
	run._place(Arrival.column(run.labyrinth, run.depth))
	run._restart_depth_count(run._tick)
	run.state = Expedition.State.TRAVELLING
	run._emit(SimEvent.Kind.AREA_CHANGED, -1, -1, Content.area_ids().find(run.area))
	run._emit(SimEvent.Kind.DEPTH_CHANGED, -1, -1, run.depth)
	var target: int = arrival_target(run)
	target_chosen = false
	run._set_target(target)


## Makes [param id] the area [param run] is in, with its labyrinth and stages, and its chambers
## fresh and its caches full.
func _enter(run: Expedition, id: StringName) -> void:
	run.area = id
	run._here = Content.area(id)
	run._labyrinth = labyrinth(id)
	var kept: Vector2i = stages.get(id, Vector2i(1, 1))
	stages.erase(id)
	run.last_stable_depth = maxi(kept.x, 1)
	run.deepest_depth = maxi(kept.y, run.last_stable_depth)
	run.chambers.enter(run._labyrinth, run._here)
	run._fallen.clear()
	run._side.forget(run)
