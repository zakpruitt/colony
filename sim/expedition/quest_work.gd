class_name QuestWork
extends RefCounted
## The work an [Expedition]'s party stands WORKING at: a quest it has walked in to ([QuestWalk])
## or a side path's gate ([SidePathWalk] says when), and who works, since when and for how long.
## Only this class writes what it keeps.

## Each worker past the first shortens a quest's work by this share of one worker's pace.
const HELPER_SHARE: float = 0.35
## Each worker whose class's natural skill the work asks for adds this share of one worker's pace.
const NATURAL_SHARE: float = 0.25

## The walk in to a quest found, before its work.
var walk: QuestWalk = QuestWalk.new()
## The quest being done: its chamber as Vector2i(depth, index), its id, its size, the lead
## worker's hero id, every worker's (lead first), the tick the work began and how many ticks it
## takes. A gate being opened has the last four and no quest.
var _key: Vector2i = Vector2i(0, -1)
var _quest: StringName = &""
var _size: QuestDef.Size = QuestDef.Size.PLAIN
var _worker: int = -1
var _workers: Array[int] = []
var _start: int = 0
var _ticks: int = 0
## The expedition this is the work of, for [method quest], [method worker_id] and
## [method progress], held weakly: it holds this, and a strong reference both ways would keep the
## two alive for ever.
var _run: WeakRef


## The work of [param run], with nothing being worked on.
func _init(run: Expedition) -> void:
	_run = weakref(run)


## The pace [param able] work a job of [param skill_id] at: 1 for one,
## [constant HELPER_SHARE] more for each further one, [constant NATURAL_SHARE] more for each
## whose class's natural skill it is, and [param ranked] more for the skill's rank
## ([method SkillRanks.pace]).
static func pace(able: Array[Hero], skill_id: StringName, ranked: float = 0.0) -> float:
	var whole: float = 1.0 + ranked + HELPER_SHARE * (maxi(able.size(), 1) - 1)
	for hero: Hero in able:
		if hero.def().natural_skill() == skill_id:
			whole += NATURAL_SHARE
	return whole


## The ticks a job takes at that pace (at least 1), a quest's of [param size].
static func work_ticks(
	def: JobDef, at_pace: float, size: QuestDef.Size = QuestDef.Size.PLAIN
) -> int:
	var alone: int = Combatant.seconds_to_ticks(def.work_seconds * QuestDef.SIZE_WORK[size])
	return maxi(roundi(alone / at_pace), 1)


## Everyone working now, lead first; empty when the party is not WORKING.
static func workers(run: Expedition) -> Array[int]:
	if run.state != Expedition.State.WORKING:
		return []
	return run.work._workers.duplicate()


## While WORKING: the quest being done. Otherwise &"".
func quest() -> StringName:
	return _quest if _working() else &""


## While WORKING on a quest: its size, as an int ([enum QuestDef.Size]). Otherwise 0.
func grade() -> int:
	return _size if quest() != &"" else 0


## While WORKING: the lead worker's hero id. Otherwise -1.
func worker_id() -> int:
	return _worker if _working() else -1


## While WORKING: how far the work has gone, from 0 to 1. Otherwise 0.0.
func progress() -> float:
	var run: Expedition = _run.get_ref()
	if run == null or run.state != Expedition.State.WORKING or _ticks <= 0:
		return 0.0
	return clampf(float(run._tick - _start) / _ticks, 0.0, 1.0)


## The chamber of the quest the party is walking to, as Vector2i(depth, index); (0, -1) when none.
func found() -> Vector2i:
	return walk.found


## [param run]'s party reaches [param quest_id] in [param room]: every living hero with its
## microskill starts on it, the lowest id leading; with nobody able, the party walks past, the
## quest waiting for as long as the room would take to refill, and a hazard springs on it.
func meet(run: Expedition, room: LabyrinthChamber, quest_id: StringName) -> void:
	var def: QuestDef = Content.quest(quest_id)
	var quest_index: int = Content.quest_ids().find(quest_id)
	var size: QuestDef.Size = run.chambers.quest_size(run.depth, room.index)
	var fill: ChamberState = run.chambers.record(run.depth, room.index)
	var able: Array[Hero] = run._party.heroes_with_microskill(def.microskill)
	if not able.is_empty():
		run.state = Expedition.State.WORKING
		_key = Vector2i(run.depth, room.index)
		_quest = quest_id
		_size = size
		_worker = able[0].id
		_workers = []
		for hero: Hero in able:
			_workers.append(hero.id)
		_start = run._tick
		var ranked: float = run._party.skills.pace(def.microskill)
		_ticks = work_ticks(def, pace(able, def.microskill, ranked), size)
		tell(run, size, SimEvent.Kind.QUEST_STARTED, _worker, quest_index, _ticks)
		return
	var skill_index: int = Content.microskill_ids().find(def.microskill)
	if def.miss_damage > 0.0:
		tell(run, size, SimEvent.Kind.QUEST_MISSED, -1, quest_index, skill_index, true)
		for hero: Hero in run._party.heroes:
			# Never below 1, and nothing to the dead: a hazard hurts, but cannot wipe the party.
			var lost: int = mini(roundi(def.miss_damage * hero.max_health()), hero.health - 1)
			if lost <= 0:
				continue
			hero.health -= lost
			run._emit(SimEvent.Kind.HIT, -1, hero.id, lost)
		fill.cleared_tick = run._tick
		return
	if not fill.missed:
		fill.missed = true
		fill.missed_tick = run._tick
		tell(run, size, SimEvent.Kind.QUEST_MISSED, -1, quest_index, skill_index)


## One tick of [param run]'s party WORKING: waits out the work, then gives the reward, clears the
## chamber and travels on. On a side path the work is its gate's ([method SidePathWalk.work]).
func step(run: Expedition) -> void:
	if run._tick - _start < _ticks:
		return
	if run.side_path >= 0:
		run._side.work(run)
		return
	var def: QuestDef = Content.quest(_quest)
	var quest_index: int = Content.quest_ids().find(_quest)
	var pay: float = run._party.skills.pay(def.microskill)
	if def.reward != QuestDef.Reward.XP:
		pay *= run.mastery.bonus(run.place)
	var amount: int = roundi(def.reward_at(run.level_at(_key.x), _size) * pay)
	# The event tells what each hero is given: XP with the XP upgrades, gold with the mastery.
	var given: int = (
		run._party.upgrades.xp_of(amount) if def.reward == QuestDef.Reward.XP else amount
	)
	tell(run, _size, SimEvent.Kind.QUEST_DONE, _worker, quest_index, given)
	if def.reward == QuestDef.Reward.XP:
		# Every hero going down learns, standing or fallen (a fallen one stays down), and the bench
		# its share.
		for hero: Hero in run._party.heroes:
			run._give_xp(hero, amount)
		run.bench.teach(amount)
	else:
		run._party.gold += amount
		run._emit(SimEvent.Kind.GOLD_GAINED, _worker, -1, amount)
	ResourceDrops.on_quest(run, _worker, _key.x, _size)
	practise(run, _worker, def.microskill, SkillRanks.SIZE_PRACTICE[_size])
	var fill: ChamberState = run.chambers.record(_key.x, _key.y)
	fill.cleared_tick = run._tick
	fill.missed = false
	_key = Vector2i(0, -1)
	_quest = &""
	_size = QuestDef.Size.PLAIN
	_worker = -1
	_workers = []
	run.state = Expedition.State.TRAVELLING


## Hero [param hero_id] starts opening a gate on tick [param tick], alone, for [param ticks].
func start_gate(hero_id: int, tick: int, ticks: int) -> void:
	_worker = hero_id
	_workers = [hero_id]
	_start = tick
	_ticks = ticks


## Nobody works any more. Returns who led the work.
func stop() -> int:
	var lead: int = _worker
	_worker = -1
	_workers = []
	return lead


## Leaves at most [param ticks_left] ticks of the work still to do, by moving its start back.
func hurry(ticks_left: int) -> void:
	_start -= maxi(_ticks - ticks_left, 0)


## The work as plain values, for the simulation's state hash.
func hash_parts() -> Array:
	return [_key, _quest, _worker, _start, _ticks]


## Everyone working, the quest walked to and a line closed up, as parts of the state hash; nothing
## while there is none, so a run that never meets a quest hashes as it would without them.
func workers_part() -> Array:
	var parts: Array = [["workers", _workers]] if not _workers.is_empty() else []
	return parts + walk.hash_parts()


## The work of [param run]'s party led by hero [param lead] is done: it is [param amount] of
## practice at [param skill_id], and each rank that reaches is told. Asked after the job is paid,
## which is at the rank it began with.
static func practise(run: Expedition, lead: int, skill_id: StringName, amount: int) -> void:
	for rank: int in run._party.skills.train(skill_id, amount):
		var place: int = Content.microskill_ids().find(skill_id)
		run._emit(SimEvent.Kind.SKILL_RANKED, lead, place, rank)


## Tells of a quest of [param size] in [param run], as an event of [param kind] carrying it.
static func tell(
	run: Expedition,
	size: QuestDef.Size,
	kind: SimEvent.Kind,
	source: int,
	target: int,
	amount: int,
	flag: bool = false
) -> void:
	run._emit(kind, source, target, amount, flag)
	var told: SimEvent = run._events.back()
	told.grade = size


## True while the expedition's party is WORKING.
func _working() -> bool:
	var run: Expedition = _run.get_ref()
	return run != null and run.state == Expedition.State.WORKING
