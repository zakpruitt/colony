class_name PlaceWords
extends RefCounted
## What the place panel and the countdown at its foot say of the party: the area it is in, what it
## is doing and why ([method status_text]), and the road to stable ([method stable_text],
## [method stable_progress]). [Hud] calls [method follow] every frame and hands the words to the two
## pieces; they are made again only when what they say has changed.

## How many times the words have been made: a frame where nothing changed adds none.
var worded: int = 0
## The words as last made: the area's name, the status line, the road's two parts (the note, and
## what happens next) and why the road stands as it does, for its tooltip.
var area: String = ""
var status: String = ""
var road: PackedStringArray = PackedStringArray(["", ""])
var reason: String = ""
## How far the road's line has filled, from 0 to 1.
var filled: float = 0.0

var _simulation: Simulation
## What the words were last made from.
var _worded_from: ShownValues = ShownValues.new()
## What the road's fill was last worked out from, and the game seconds its note counts, or -1.0
## while it counts none.
var _filled_from: ShownValues = ShownValues.new()
var _left: float = -1.0
## The line while a quest is worked, and the quest and size it names: made once a quest.
var _working: String = ""
var _working_quest: QuestDef
var _working_grade: int = 0


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## Brings the road's fill up to date, and the words where what they say has changed.
func follow() -> void:
	if not _follow_road() or not _has_changed():
		return
	worded += 1
	area = PlaceText.area_name(_simulation.expedition.place)
	status = status_text()
	road = _road_parts()
	reason = road_reason()


## What the party is doing and why, as the place panel shows it: "Heading on to stage 5",
## "Fighting 3 monsters", "Resting, 64% health", "On the way to The Claypits 3" and so on (the
## area's name names the area the stages are in); on a side path "Exploring a side path", or
## what is being done to its gate ("Picking a lock").
func status_text() -> String:
	var e: Expedition = _simulation.expedition
	var line: String = HudFrame.STATE_WORDS.get(e.state, "")
	match e.state:
		Expedition.State.TRAVELLING:
			line = "Hunting on stage %d" % e.depth
			if e.is_holding():
				var held: int = e.depth if e.target_depth > e.depth else e.depth - 1
				line = (
					"Holding at the %s" % Content.monster(e.chambers.guardian_of(held)).display_name
				)
			elif e.target_depth > e.depth:
				line = "Heading on to stage %d" % e.target_depth
			elif e.target_depth < e.depth:
				line = "Heading back to stage %d" % e.target_depth
			if e.side_path >= 0:
				line = SidePathWords.EXPLORING
		Expedition.State.FIGHTING:
			line = _fight_text(e.battle)
		Expedition.State.RESTING:
			line = "Resting, %d%% health" % _party_health_percent()
		Expedition.State.CLIMBING:
			var to: int = ClimbProgress.stage_to(e)  # on or back, never down or up
			line = ("Going on to stage %d" if to > e.depth else "Going back to stage %d") % to
		Expedition.State.REVIVING:
			line = (
				"Out of time! Regrouping"
				if e.last_wipe.is_out_of_time()
				else "Chased home! Regrouping"
			)
		Expedition.State.WORKING:
			var quest: QuestDef = Content.quest(e.work.quest())
			if quest != null:
				line = _working_text(quest, e.work.grade())
			elif e.side_path >= 0:
				var path: SidePath = e.labyrinth.level(e.depth).side_paths[e.side_path]
				line = SidePathWords.working(Content.gate(path.gate))
		Expedition.State.JOURNEYING:
			line = "On the way to " + PlaceText.of(e.area, e.travel.journey_stage(e))
	return line


## The road to stable: "Stable in m:ss" while the party must still hold
## this depth, "Further in m:ss" while auto-push counts down to the next, "Stable" otherwise, or
## "Holding" where a guardian keeps the party, followed by what happens next (", then stage N",
## ", staying on stage N", ", Orders (O) to go in"). Empty on a journey and while reviving.
func stable_text() -> String:
	var parts: PackedStringArray = _road_parts()
	return parts[0] if parts[1].is_empty() else "%s, %s" % [parts[0], parts[1]]


## How far the bar beside the note has filled, from 0 to 1: toward stable on this depth, or, once
## it is stable, toward auto-push's next push.
func stable_progress() -> float:
	var e: Expedition = _simulation.expedition
	if e.stable_seconds <= 0.0:
		return 1.0
	var left: float = e.seconds_to_push() if _pushing() else e.seconds_to_stable()
	return clampf(1.0 - left / e.stable_seconds, 0.0, 1.0)


## Why the road to stable stands as it does, for its tooltip: a party that stays where it is, or
## will once the stage is stable, has the reason of one already held.
func road_reason() -> String:
	var e: Expedition = _simulation.expedition
	if not _will_stay():
		return HudFrame.road_reason(e)
	var ordered: bool = e.guardian_order == Expedition.GuardianOrder.HOLD
	return HudFrame.holding_tip() if ordered else StageGoals.wary_hint()


# --- What has changed ----------------------------------------------------------


## Works out how far the road's line has filled and the seconds its note counts, on a tick or a
## command: they move with every tick, the words with few. False in a frame where neither came, when
## nothing the place shows can have moved.
func _follow_road() -> bool:
	var e: Expedition = _simulation.expedition
	_filled_from.begin()
	_filled_from.see(_simulation.tick)
	_filled_from.see(e.state)
	_filled_from.see(e.depth)
	_filled_from.see(e.target_depth)
	_filled_from.see(e.last_stable_depth)
	_filled_from.see(e.auto_push)
	_filled_from.see(e.guardian_order)
	_filled_from.see(e.stable_seconds)
	if not _filled_from.changed():
		return false
	filled = stable_progress()
	_left = -1.0
	if e.depth > e.last_stable_depth:
		_left = e.seconds_to_stable()
	elif _pushing():
		_left = e.seconds_to_push()
	return true


## True when anything the status line and the road to stable are made from has changed since they
## were last made. A count is seen by its whole real seconds and the party's health by its whole
## percentage, as they are shown, and the tick not at all. Asked only when [method _follow_road]
## says a tick or a command came: much of this is worked out to be seen.
func _has_changed() -> bool:
	var e: Expedition = _simulation.expedition
	_worded_from.begin()
	_worded_from.see(e.state)
	_worded_from.see(e.place)
	_worded_from.see(e.area)
	_worded_from.see(e.travel.journey_stage(e))
	_worded_from.see(e.depth)
	_worded_from.see(ClimbProgress.stage_to(e))
	_worded_from.see(e.target_depth)
	_worded_from.see(e.last_stable_depth)
	_worded_from.see(e.auto_push)
	_worded_from.see(e.guardian_order)
	var holding: bool = e.is_holding()
	_worded_from.see(holding)
	_worded_from.see(_will_stay())
	var counts: bool = _left >= 0.0 and not holding and e.state != Expedition.State.REVIVING
	_worded_from.see(ceili(GamePace.real(_left)) if counts else -1)
	_worded_from.see(e.side_path)
	_worded_from.see(e.work.quest())
	_worded_from.see(e.work.grade())
	_worded_from.see(e.last_wipe.is_out_of_time())
	var resting: bool = e.state == Expedition.State.RESTING
	_worded_from.see(_party_health_percent() if resting else -1)
	_worded_from.see(e.battle != null)
	_worded_from.see(_alive_monsters(e.battle))
	var guardian: Combatant = CombatEffects.battle_guardian(_simulation)
	_worded_from.see(guardian.def_id if guardian != null and guardian.is_alive() else &"")
	return _worded_from.changed()


# --- The road ------------------------------------------------------------------


## The road to stable's two parts: the note ("Stable in m:ss" while this depth is not yet stable,
## "Further in m:ss" while auto-push counts down to the next, "Stable", or "Holding" where a
## guardian keeps the party) and what happens next at the target ("then stage N", "staying on stage
## N", "Orders (O) to go in", or ""): a stage not yet stable whose own guardian the party keeps from
## is not left for the next. Both empty on a journey and while reviving.
func _road_parts() -> PackedStringArray:
	var e: Expedition = _simulation.expedition
	if e.is_holding() or _stays_here():
		return PackedStringArray(["Holding", HudFrame.holding_next()])
	if e.state == Expedition.State.REVIVING or e.state == Expedition.State.JOURNEYING:
		return PackedStringArray(["", ""])
	var at_target: bool = e.depth == e.target_depth
	var next: String = "then stage %d" % (e.depth + 1) if at_target and e.auto_push else ""
	if e.depth > e.last_stable_depth:
		if _will_stay():
			next = HudFrame.holding_next()
		return PackedStringArray(
			["Stable in " + UiFormat.clock(GamePace.real(e.seconds_to_stable())), next]
		)
	if _pushing():
		return PackedStringArray(
			["Further in " + UiFormat.clock(GamePace.real(e.seconds_to_push())), next]
		)
	if at_target and not e.auto_push:
		next = "staying on stage %d" % e.depth
	return PackedStringArray(["Stable", next])


## True while this depth is stable and auto-push is counting down to a next the party will go to.
func _pushing() -> bool:
	return _push_counts() and not _stays_here()


## True while auto-push is counting down on this depth, whose own guardian the party keeps from:
## the target will rise and the party will stay. Never on a journey.
func _stays_here() -> bool:
	return _push_counts() and _will_stay()


## True while auto-push is on at this depth, stable yet or not, whose own guardian the party keeps
## from. Never on a journey.
func _will_stay() -> bool:
	var e: Expedition = _simulation.expedition
	if e.state == Expedition.State.JOURNEYING or not e.auto_push or e.depth != e.target_depth:
		return false
	return e.wariness.keeps_from(e, e.depth)


## True while this depth is stable and auto-push is counting down on it.
func _push_counts() -> bool:
	var e: Expedition = _simulation.expedition
	return (
		e.auto_push
		and e.depth == e.target_depth
		and e.depth <= e.last_stable_depth
		and e.state != Expedition.State.REVIVING
	)


# --- The status line -----------------------------------------------------------


func _fight_text(battle: Battle) -> String:
	if battle == null:
		return HudFrame.STATE_WORDS[Expedition.State.FIGHTING]
	var guardian: Combatant = CombatEffects.battle_guardian(_simulation)
	if guardian != null and guardian.is_alive():
		return "Fighting the %s" % Content.monster(guardian.def_id).display_name
	var alive: int = _alive_monsters(battle)
	return "Fighting %d monster%s" % [alive, "" if alive == 1 else "s"]


## "Working: grand Locked Chest": what the place panel says while [param quest] of size
## [param grade] is worked. It is asked every tick, so it is kept until either changes.
func _working_text(quest: QuestDef, grade: int) -> String:
	if quest != _working_quest or grade != _working_grade:
		_working_quest = quest
		_working_grade = grade
		_working = "Working: %s" % Journal.sized(quest.display_name, grade)
	return _working


## How many of [param battle]'s monsters are alive; 0 with no battle.
func _alive_monsters(battle: Battle) -> int:
	var alive: int = 0
	if battle == null:
		return alive
	for monster: Combatant in battle.monsters:
		if monster.is_alive():
			alive += 1
	return alive


## The party's health together, as a whole percentage of its most.
func _party_health_percent() -> int:
	var health: int = 0
	var most: int = 0
	for hero: Hero in _simulation.party.heroes:
		health += hero.health
		most += hero.max_health()
	return floori(100.0 * health / maxi(most, 1))
