class_name Chambers
extends RefCounted
## What an [Expedition] remembers of the chambers of each area, and the questions about a chamber
## of the area the party is in: whether monsters wait in it, which, its quest and that one's size,
## and its stage's guardian.
##
## It keeps a record ([ChamberState]) of each chamber the party has fought in or met a quest in,
## and the monsters rolled ahead for a visit nobody has fought yet. Only stepping changes them,
## through [method record] and [method fill]: reading a chamber ([method kept] too) never makes or
## touches a record.
## It is handed what its answers depend on: the area and its labyrinth ([method enter]), the
## expedition's stream, and, as the expedition steps, [member tick] and [member fought].

## The tick the expedition last stepped to. Set by [Expedition] alone.
var tick: int = 0
## The chamber a fight is going on in, as Vector2i(depth, index); index -1 while there is none.
## Set by [Expedition] alone.
var fought: Vector2i = Vector2i(0, -1)

## The records of every area the party has been in, by area id. Not saved: a loaded game starts
## every chamber fresh.
var _by_area: Dictionary[StringName, Dictionary] = {}
## Those of the area the party is in: chambers it has fought in or met a quest in, by
## Vector2i(depth, index).
var _records: Dictionary[Vector2i, ChamberState] = {}
## Monsters rolled for a visit no one has fought yet, by Vector3i(depth, index, visit). Not state:
## a roll depends only on the seed and those three numbers, so this only saves rolling twice, and
## hands the view and the battle the same objects. Not in the hash.
var _rolled: Dictionary[Vector3i, Array] = {}
var _labyrinth: Labyrinth
var _area: AreaDef
var _rng: SimRng


## The chambers of [param area], whose levels are [param labyrinth], with none remembered;
## [param rng] is the expedition's stream, which monsters and quests are rolled from.
func _init(labyrinth: Labyrinth, area: AreaDef, rng: SimRng) -> void:
	_rng = rng
	enter(labyrinth, area)


## The party comes into [param area], whose levels are [param labyrinth]: its chambers are as the
## party left them, time having gone on, or all fresh where it has never been.
func enter(labyrinth: Labyrinth, area: AreaDef) -> void:
	_labyrinth = labyrinth
	_area = area
	if not _by_area.has(area.id):
		var fresh: Dictionary[Vector2i, ChamberState] = {}
		_by_area[area.id] = fresh
	_records = _by_area[area.id]
	_rolled.clear()


## True if this chamber currently holds monsters waiting for the party.
func is_populated(level_depth: int, chamber_index: int) -> bool:
	if not _exists(level_depth, chamber_index):
		return false
	var level: LabyrinthLevel = _labyrinth.level(level_depth)
	if ChamberRules.always_empty(_labyrinth, _area, level, chamber_index):
		return false
	var key := Vector2i(level_depth, chamber_index)
	if fought == key:
		return false
	var held: ChamberState = _records.get(key, null)
	if held != null and held.cleared_tick >= 0 and tick < held.refill_tick():
		return false
	return _quest_on_visit(level_depth, chamber_index, ChamberRules.visit_now(held, tick)) == &""


## The monsters waiting in this chamber (empty if it is not populated).
## They stand on the chamber's floor row. Asking changes nothing in the game.
func monsters_in(level_depth: int, chamber_index: int) -> Array[Combatant]:
	if not is_populated(level_depth, chamber_index):
		return []
	var held: ChamberState = _records.get(Vector2i(level_depth, chamber_index), null)
	if held != null and held.cleared_tick < 0 and not held.monsters.is_empty():
		return held.monsters.duplicate()  # survivors of a wipe
	var waiting: Array[Combatant] = []
	waiting.assign(_rolled_for(level_depth, chamber_index, ChamberRules.visit_now(held, tick)))
	return waiting


## The id of the quest that chamber holds on its current visit, or &"". Like the monsters,
## it depends only on the seed, depth, chamber and visit, and asking changes nothing in the game.
func quest_in(level_depth: int, chamber_index: int) -> StringName:
	if not _exists(level_depth, chamber_index):
		return &""
	var held: ChamberState = _records.get(Vector2i(level_depth, chamber_index), null)
	if held != null and held.cleared_tick >= 0 and tick < held.refill_tick():
		return &""
	return _quest_on_visit(level_depth, chamber_index, ChamberRules.visit_now(held, tick))


## Where the quest of that chamber stands, as a distance along the stage's course.
func quest_place(level_depth: int, chamber_index: int) -> float:
	return QuestPlaces.distance(_labyrinth.level(level_depth), chamber_index)


## The size of the quest that chamber holds on its current visit; PLAIN when it holds none.
## Asking changes nothing in the game.
func quest_size(level_depth: int, chamber_index: int) -> QuestDef.Size:
	if quest_in(level_depth, chamber_index) == &"":
		return QuestDef.Size.PLAIN
	var held: ChamberState = _records.get(Vector2i(level_depth, chamber_index), null)
	var visit: int = ChamberRules.visit_now(held, tick)
	return ChamberRules.size_on_visit(_area, _rng, level_depth, chamber_index, visit)


## The id of the guardian that holds that stage's way down in the area the party is in, or &"" if
## the stage has none (see [method EncounterRoll.guardian_at]).
func guardian_of(level_depth: int) -> StringName:
	return EncounterRoll.guardian_at(_area, level_depth)


## True if the guardian of that depth waits in its chamber (not beaten, not being fought).
func guardian_alive(level_depth: int) -> bool:
	if level_depth < 1 or guardian_of(level_depth) == &"":
		return false
	var room: int = ChamberRules.way_on_room(_labyrinth.level(level_depth).course)
	return room >= 0 and is_populated(level_depth, room)


## The chamber's record, made or refilled if its time has come, with its monsters made.
## Called only when the party meets them, never by a read.
func fill(level_depth: int, chamber_index: int) -> ChamberState:
	var held: ChamberState = record(level_depth, chamber_index)
	if held.cleared_tick < 0 and held.monsters.is_empty():
		held.monsters.assign(_rolled_for(level_depth, chamber_index, held.visit))
	# From here the record holds them; a later visit rolls its own.
	_rolled.erase(Vector3i(level_depth, chamber_index, held.visit))
	return held


## The chamber's record, made if there is none and moved on to its next visit if its time to
## refill has come. Called only by stepping, never by a read.
func record(level_depth: int, chamber_index: int) -> ChamberState:
	var key := Vector2i(level_depth, chamber_index)
	var held: ChamberState = _records.get(key, null)
	if held == null:
		held = _new_record(level_depth, chamber_index)
		_records[key] = held
	if held.cleared_tick >= 0 and tick >= held.refill_tick():
		held.visit += 1
		held.cleared_tick = -1
		held.monsters = []
		held.missed = false
	return held


## The chamber's record as it is kept, not moved on even if its time to refill has come; for a
## chamber not remembered, a new record that nothing keeps. Asking makes and moves nothing.
func kept(level_depth: int, chamber_index: int) -> ChamberState:
	var held: ChamberState = _records.get(Vector2i(level_depth, chamber_index), null)
	return held if held != null else _new_record(level_depth, chamber_index)


## The records as plain values, in the order of their keys, for the simulation's state hash: those
## of the area the party is in, then each other area's that has any.
func hash_parts() -> Array:
	var parts: Array = _parts_of(_records)
	for id: StringName in Content.area_ids():
		if id != _area.id and _by_area.has(id) and not _by_area[id].is_empty():
			parts.append([id, _parts_of(_by_area[id])])
	return parts


static func _parts_of(records: Dictionary[Vector2i, ChamberState]) -> Array:
	var parts: Array = []
	var keys: Array[Vector2i] = []
	keys.assign(records.keys())
	keys.sort()
	for key: Vector2i in keys:
		var held: ChamberState = records[key]
		var monsters: Array = EncounterRoll.hash_parts(held.monsters)
		parts.append([key, held.visit, held.cleared_tick, held.missed, monsters])
	return parts


## A record of that chamber holding its first monsters, kept nowhere.
func _new_record(level_depth: int, chamber_index: int) -> ChamberState:
	var made := ChamberState.new(level_depth)  # refills by the stage number
	made.guardian = ChamberRules.is_guardians(_labyrinth, _area, level_depth, chamber_index)
	return made


## True if that chamber is on the map of the area the party is in.
func _exists(level_depth: int, chamber_index: int) -> bool:
	if level_depth < 1 or chamber_index < 0:
		return false
	return chamber_index < _labyrinth.level(level_depth).chambers.size()


## The monsters of that visit, rolled once and kept until the party meets them.
func _rolled_for(level_depth: int, chamber_index: int, visit: int) -> Array:
	var key := Vector3i(level_depth, chamber_index, visit)
	if not _rolled.has(key):
		_rolled[key] = ChamberRules.monsters_of(
			_labyrinth, _area, _rng, level_depth, chamber_index, visit
		)
	return _rolled[key]


## The quest that chamber holds on [param visit] (see [method ChamberRules.quest_on_visit]).
func _quest_on_visit(level_depth: int, chamber_index: int, visit: int) -> StringName:
	return ChamberRules.quest_on_visit(_labyrinth, _area, _rng, level_depth, chamber_index, visit)
