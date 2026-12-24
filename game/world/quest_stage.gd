class_name QuestStage
extends RefCounted
## Who stands where while the party works a quest: every worker
## ([method QuestWork.workers]) at its own spot by the prop, facing it, and every other living
## hero clear of the prop and the workers, sat down and facing the prop once it has stopped.
##
## The lead stands [constant QuestProps.WORK_GAP] short of the prop on the side the party came
## from, the second as far past it on the far side, a third and a fourth [constant BEHIND]
## pixels further out behind the lead and the second. Those who watch line up behind the lead in the
## party's order, [constant WATCH_GAP] apart, or past the workers on the far side where the room
## ends first. A gate is not a quest: its one opener is [QuestProps]' to place.
##
## Made by [World], which calls [method update] each frame before it moves the heroes, chains
## [method goal_for] in its [code]_follow[/code] as it chains [method CampView.goal_for], and
## reads [method sits] and [method facing_of] as it poses them. Everything comes from the
## simulation's state, so a catch-up needs nothing more; the stage is worked out again only when
## the work changes (its chamber, its quest, its lead or who is alive), not every frame.

## Pixels a third or a fourth worker stands behind the lead or the second.
const BEHIND: float = 7.0
## Pixels between a watching hero and the worker or watcher before it, and between one and the end
## of the room's floor.
const WATCH_GAP: float = 14.0
const WALL_GAP: float = 8.0

var _world: World
var _simulation: Simulation
## True while the party works a quest in a chamber (not a gate).
var _working: bool = false
## The prop's foot, while working.
var _prop: Vector2 = Vector2.ZERO
## The workers, lead first, and each one's spot.
var _workers: Array[int] = []
var _spots: Dictionary[int, Vector2] = {}
## The living heroes who watch, and each one's place.
var _watching: Dictionary[int, Vector2] = {}
## What the stage was worked out for: the area, the chamber, the quest, the lead and the living
## heroes (a bit per party slot); the quest is &"" while none is worked.
var _for_key: Vector2i = Vector2i(0, -1)
var _for_quest: StringName = &""
var _for_lead: int = -1
var _for_living: int = 0
var _for_area: StringName = &""


func setup(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation


## Reads the simulation's state for this frame: who works, where each stands, who watches.
## Cheap when nothing has changed: it compares a few numbers and returns.
func update() -> void:
	var run: Expedition = _simulation.expedition
	var quest: StringName = run.work.quest()
	var key: Vector2i = _world.quest_props.party_chamber() if quest != &"" else Vector2i(0, -1)
	var lead: int = run.work.worker_id() if quest != &"" else -1
	var living: int = 0
	var heroes: Array[Hero] = _simulation.party.heroes
	for i: int in heroes.size():
		if heroes[i].is_alive():
			living |= 1 << i
	var area: StringName = _world.labyrinth_view.area
	var same_work: bool = key == _for_key and quest == _for_quest and lead == _for_lead
	if same_work and living == _for_living and area == _for_area:
		return
	_for_area = area
	_for_key = key
	_for_quest = quest
	_for_lead = lead
	_for_living = living
	_spots.clear()
	_watching.clear()
	_workers.clear()
	_working = quest != &"" and key.y >= 0
	if not _working:
		return
	_prop = _world.quest_props.at(key.x, key.y).spot()
	_workers.assign(QuestWork.workers(run))
	var back: int = -PartyPlaces.world_facing(run)
	var walls: Vector2 = QuestProps.floor_span(_world.labyrinth_view, key.x, key.y)
	# How far out from the prop each side is taken. With nobody at work on the far side, a watcher
	# there keeps as clear of the prop itself.
	var out: Dictionary[int, float] = {back: QuestProps.WORK_GAP, -back: QuestProps.WORK_GAP}
	var on: Dictionary[int, int] = {back: 0, -back: 0}
	for i: int in _workers.size():
		var side: int = back if i % 2 == 0 else -back
		if not _is_clear(_prop.x + side * (QuestProps.WORK_GAP + BEHIND * on[side]), walls):
			side = -side
		var gap: float = QuestProps.WORK_GAP + BEHIND * on[side]
		on[side] += 1
		out[side] = gap
		_spots[_workers[i]] = Vector2(_prop.x + side * gap, _prop.y)
	_seat_watchers(walls, back, out)


## True where a hero at [param x] stands clear of both [param walls].
func _is_clear(x: float, walls: Vector2) -> bool:
	return x >= walls.x + WALL_GAP and x <= walls.y - WALL_GAP


## Gives every living hero who does not work its place on [param walls] (the room's left and
## right walls), the first of them nearest the prop; [param back] is the side the party came from,
## [param out] how far out from the prop the workers take each side.
func _seat_watchers(walls: Vector2, back: int, out: Dictionary[int, float]) -> void:
	for hero: Hero in _simulation.party.heroes:
		if not hero.is_alive() or _spots.has(hero.id):
			continue
		var side: int = back
		var x: float = _prop.x + side * (out[side] + WATCH_GAP)
		if not _is_clear(x, walls):
			side = -back
			x = _prop.x + side * (out[side] + WATCH_GAP)
		out[side] += WATCH_GAP
		_watching[hero.id] = Vector2(x, _prop.y)


## Where hero [param id] stands this frame: its work spot or its place to watch from while the
## party works a quest, [param goal] otherwise.
func goal_for(id: int, goal: Vector2) -> Vector2:
	if _spots.has(id):
		return _spots[id]
	return _watching.get(id, goal)


## True for a living hero who watches the work: it sits once it has stopped.
func sits(id: int) -> bool:
	return _watching.has(id)


## The way hero [param id] faces while the party works a quest (toward the prop: 1 right, -1
## left), or [param otherwise].
func facing_of(id: int, otherwise: int) -> int:
	if _spots.has(id):
		return 1 if _prop.x > _spots[id].x else -1
	if _watching.has(id):
		var sprite: CharacterSprite = _world.character(id)
		if sprite != null:
			return 1 if _prop.x >= sprite.position.x else -1
	return otherwise


## The workers of the quest being worked, lead first; empty when none is.
func workers() -> Array[int]:
	return _workers


## True while the party works a quest (not a gate).
func is_working() -> bool:
	return _working
