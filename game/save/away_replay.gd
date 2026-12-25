class_name AwayReplay
extends RefCounted
## Plays the time the game was closed, or asleep, through the real simulation, a slice at a time,
## and counts what happened in an [AwayReport]. Only the number of ticks differs from
## watching: every tick is [method Simulation.step], and its events are drained and counted
## rather than shown.

## The simulation being replayed.
var simulation: Simulation
## Ticks the time away comes to, and ticks stepped so far.
var total_ticks: int
var done_ticks: int = 0
## What happened; complete once [method is_done].
var report: AwayReport

## Where [method fraction] starts from: the ticks done when time was last added.
var _done_before: int = 0
var _levels_before: Dictionary[int, int] = {}
## The depth of the deepest guardian slain so far, or -1.
var _deepest_guardian_depth: int = -1
## The area the events counted so far are in.
var _area: StringName = &""
## Seconds of real time away last given: what [method extend] adds to.
var _given: float = 0.0
## The session's counts, kept up with the events of a sleep with the game open; null for none.
var _tally: Tally
var _streak: DefeatNote.Streak
## Quests missed for want of each microskill (by its position in
## [method Content.microskill_ids]), in the order each was first missed.
var _missed_by_skill: Dictionary[int, int] = {}
## Gates passed with nobody able to open them (by position in [method Content.gate_ids]), in the
## order each kind was first passed.
var _sealed_by_gate: Dictionary[int, int] = {}
## The resources the party had already held when the replay began.
var _gathered_before: Dictionary[StringName, bool] = {}


## A replay of [param seconds] of real time away on [param sim], from its current state: that
## long at the pace, in ticks.
func _init(sim: Simulation, seconds: float) -> void:
	simulation = sim
	total_ticks = GamePace.ticks_in(seconds)
	_given = seconds
	_area = sim.expedition.place
	report = AwayReport.new()
	report.seconds = seconds
	report.depth_before = sim.expedition.depth
	report.depth_after = sim.expedition.depth
	report.area_before = sim.expedition.place
	report.area_after = sim.expedition.place
	for hero: Hero in sim.party.heroes:
		_levels_before[hero.id] = hero.level
		report.levels_gained[hero.id] = 0
	for id: StringName in Content.resource_ids():
		if sim.camp.has_gathered(id):
			_gathered_before[id] = true
	sim.drain_events()


## Adds [param seconds] of real time away to a replay that is done, told in the same report. What
## was played in between is not counted, but for the levels and the places, which are told from
## before the first of it to after the last.
func add(seconds: float) -> void:
	_done_before = done_ticks
	total_ticks += GamePace.ticks_in(seconds)
	report.seconds += seconds
	_given = seconds
	_area = simulation.expedition.place
	simulation.drain_events()


## Makes the time away being played longer by [param seconds] of real time that passed meanwhile;
## with what was given last it comes to at most [param cap].
func extend(seconds: float, cap: float) -> void:
	var whole: float = maxf(minf(_given + seconds, cap), _given)
	total_ticks += GamePace.ticks_in(whole) - GamePace.ticks_in(_given)
	report.seconds += whole - _given
	_given = whole


## From now on [param tally] and [param streak] count what is played too.
func count_with(tally: Tally, streak: DefeatNote.Streak) -> void:
	_tally = tally
	_streak = streak


## Steps the simulation until [param budget_usec] of real time is spent or the replay is
## done, then brings the report up to date. Returns true when the replay is done.
func run(budget_usec: int) -> bool:
	var start: int = Time.get_ticks_usec()
	while done_ticks < total_ticks and Time.get_ticks_usec() - start < budget_usec:
		simulation.step()
		done_ticks += 1
		var events: Array[SimEvent] = simulation.drain_events()
		for event: SimEvent in events:
			if _tally != null:
				_tally.observe(event)
			match event.kind:
				SimEvent.Kind.AREA_CHANGED:
					_area = AreaNews.area_at(event.amount)
				SimEvent.Kind.DIED:
					if event.source_id >= Expedition.FIRST_MONSTER_ID:
						report.kills += 1
				SimEvent.Kind.GOLD_GAINED:
					report.gold_gained += event.amount  # earned, whatever auto-buy spent
				SimEvent.Kind.CHAMPION_SLAIN:
					report.champions_slain += 1
				SimEvent.Kind.GUARDIAN_SLAIN:
					_count_guardian(event.amount)
				SimEvent.Kind.QUEST_DONE:
					_count_quest(event)
				SimEvent.Kind.SKILL_RANKED:
					report.skill_ranks.append(Vector2i(event.target_id, event.amount))
				SimEvent.Kind.QUEST_MISSED:
					report.quests_missed += 1
					var missed: int = _missed_by_skill.get(event.amount, 0)
					_missed_by_skill[event.amount] = missed + 1
				SimEvent.Kind.CACHE_OPENED:
					report.caches_opened += 1
				SimEvent.Kind.GATE_SEALED:
					var passed: int = _sealed_by_gate.get(event.target_id, 0)
					_sealed_by_gate[event.target_id] = passed + 1
				SimEvent.Kind.MICROSKILL_LEARNED:
					report.microskills_learned.append(Vector2i(event.source_id, event.target_id))
				SimEvent.Kind.PARTY_WIPED:
					report.wipes += 1
					report.wipes_out_of_time += 1 if event.flag else 0
					if _streak != null:
						_streak.lost(_area, _guardian_that_won(events))
				SimEvent.Kind.UPGRADE_BOUGHT:
					report.upgrades_bought += 1
				SimEvent.Kind.TRIP_ENDED:
					report.trips_ended += 1
					_count_find(event.source_id)
				SimEvent.Kind.BATCH_FIRED:
					_count_batch(event)
				SimEvent.Kind.DRAUGHT_SPENT:
					var spent: DraughtDef = DraughtWords.of_event(event)
					if spent != null:
						report.draughts_spent.append(spent.id)
				SimEvent.Kind.REQUEST_DONE:
					report.requests_done += 1
				SimEvent.Kind.PET_FOUND:
					report.pets_found.append(Vector2i(event.target_id, event.amount))
				SimEvent.Kind.MASTERY_GAINED:
					var areas: Array[StringName] = Content.area_ids()
					if event.target_id >= 0 and event.target_id < areas.size():
						report.mastery_ranks[areas[event.target_id]] = event.amount
				SimEvent.Kind.RESOURCE_GAINED:
					var ids: Array[StringName] = Content.resource_ids()
					if event.target_id >= 0 and event.target_id < ids.size():
						var id: StringName = ids[event.target_id]
						report.resources_gained[id] = (
							report.resources_gained.get(id, 0) + event.amount
						)
						if not _gathered_before.has(id) and not report.resources_first.has(id):
							report.resources_first.append(id)
	_update_report()
	return is_done()


## True once every tick of the time away has been stepped.
func is_done() -> bool:
	return done_ticks >= total_ticks


## How far through the time last given the replay is, from 0 to 1.
func fraction() -> float:
	if total_ticks <= _done_before:
		return 1.0
	return float(done_ticks - _done_before) / float(total_ticks - _done_before)


func _update_report() -> void:
	report.depth_after = simulation.expedition.depth
	report.area_after = simulation.expedition.place
	for hero: Hero in simulation.party.heroes:
		report.levels_gained[hero.id] = hero.level - _levels_before.get(hero.id, hero.level)
	report.most_needed_microskill = _most_needed()
	var gates: Array[StringName] = Content.gate_ids()
	var sealed: int = _most_of(_sealed_by_gate)
	if sealed >= 0 and sealed < gates.size():
		report.most_sealed_gate = gates[sealed]
		report.gates_sealed = _sealed_by_gate[sealed]
	if is_done():
		_note_waiting()


## Counts the guardian slain on stage [param stage] of the area the events are in, and names it in
## the report unless one further on fell before it; of two as far on, the later.
func _count_guardian(stage: int) -> void:
	report.guardians_slain += 1
	if stage >= _deepest_guardian_depth:
		_deepest_guardian_depth = stage
		report.deepest_guardian = EncounterRoll.guardian_at(Content.area(_area), stage)
	if _streak != null:
		_streak.won(_area, stage)


## The stage of the guardian that beat the party, from [param events], a tick's; 0 when it was
## beaten by anything else. A loss to a guardian makes the party wary of it on the same tick.
static func _guardian_that_won(events: Array[SimEvent]) -> int:
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.WARY_BEGAN:
			return event.amount
	return 0


## Counts the quest done that [param event] tells of, and keeps it as the best find when it is of a
## larger size than the one kept, or of the same size and pays gold where that paid XP, or more.
func _count_quest(event: SimEvent) -> void:
	report.quests_done += 1
	report.quests_fine += int(event.grade == QuestDef.Size.FINE)
	report.quests_grand += int(event.grade == QuestDef.Size.GRAND)
	var ids: Array[StringName] = Content.quest_ids()
	if event.target_id < 0 or event.target_id >= ids.size():
		return
	var best: Vector3i = report.best_find
	var worth: Array[int] = [event.grade, _in_gold(event.target_id), event.amount]
	if best.x < 0 or worth > ([best.y, _in_gold(best.x), best.z] as Array[int]):
		report.best_find = Vector3i(event.target_id, event.grade, event.amount)


## 1 when the quest at [param place] in [method Content.quest_ids] pays gold, 0 when XP.
static func _in_gold(place: int) -> int:
	var quest: QuestDef = Content.quest(Content.quest_ids()[place])
	return int(quest.reward == QuestDef.Reward.GOLD)


## Counts a batch made by the workshop whose place in [method Content.workshop_ids] is
## [param event]'s source.
func _count_batch(event: SimEvent) -> void:
	var ids: Array[StringName] = Content.workshop_ids()
	if event.source_id < 0 or event.source_id >= ids.size():
		return
	var id: StringName = ids[event.source_id]
	report.batches_made[id] = report.batches_made.get(id, 0) + 1
	report.material_made[id] = report.material_made.get(id, 0) + event.amount


## Notes in the report what hero [param hero_id]'s trip found as it ended, if anything: it waits
## with the hero, uncollected, on the tick it ends.
func _count_find(hero_id: int) -> void:
	var find: StringName = simulation.gathering.find_of(hero_id)
	var hero: Hero = simulation.party.hero(hero_id)
	if find == &"" or hero == null:
		return
	var area: int = Content.area_ids().find(simulation.gathering.area_of(hero_id))
	var found := Vector3i(
		Content.hero_class_ids().find(hero.class_id), Content.find_ids().find(find), area
	)
	report.finds.append(found)


## Notes in the report what waits for the player as the replay ends: of the works, those the Camp
## counts ([method CampWaits.work_waits]).
func _note_waiting() -> void:
	report.buildable_workshops.clear()
	report.idle_workshops.clear()
	for id: StringName in Content.workshop_ids():
		if not CampWaits.work_waits(simulation, id):
			continue
		if simulation.works.level(id) == 0:
			report.buildable_workshops.append(id)
		else:
			report.idle_workshops.append(id)
	report.stages_payable.clear()
	for id: StringName in Content.great_work_ids():
		if CampWaits.work_waits(simulation, id):
			report.stages_payable[id] = simulation.works.stage(id)
	report.draught_waits = CampWaits.work_waits(simulation, DraughtsPanel.ID)
	report.talent_points = PartyLevels.unspent(simulation.party)
	report.trader_here = simulation.trader.is_here()


## The microskill the missed quests needed most often, or &"" if none was missed. A tie goes
## to the one missed first.
func _most_needed() -> StringName:
	var best: int = _most_of(_missed_by_skill)
	var ids: Array[StringName] = Content.microskill_ids()
	if best < 0 or best >= ids.size():
		return &""
	return ids[best]


## The key of [param counts] with the highest count, the first counted on a tie; -1 for none.
static func _most_of(counts: Dictionary[int, int]) -> int:
	var best: int = -1
	var best_count: int = 0
	for key: int in counts:
		if counts[key] > best_count:
			best = key
			best_count = counts[key]
	return best
