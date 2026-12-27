class_name StageGoals
extends RefCounted
## The goals about the way down: beating the next guardian ([method next_guardian]) and reaching the
## next stage ([method next_stage]). [Goals] places them among the others, and has them say what
## they are read from ([method show_to]).

## A guardian's goal shows once its depth is at most this many levels below the deepest depth.
const GUARDIAN_WITHIN: int = 3

## Whether the goal of the next stage counted down to a push at the last [method show_to]: its bar
## then moves with every tick ([method push_share]).
var counts: bool = false

var _simulation: Simulation
## The seconds to the next push last asked for, and the tick they were asked on.
var _push_left_kept: float = 0.0
var _push_left_at: int = -1
## The stage whose guardian's room decides whether it is beaten (x), and that room (y), at the
## last read; x is 0 for none.
var _guardian_room: Vector2i = Vector2i.ZERO


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## The goal of beating the next guardian: the next one not yet beaten, when its depth is close
## enough to the deepest depth, or null. Its count is the party's level against the one it is
## balanced for; at that level with talent points unspent, the points, which are then what the party
## lacks, and a click opens the first hero with any (not under a Hold order, where the way on is the
## order). One past the area's first names its stage, as the same guardian stands on every one of
## them.
func next_guardian() -> Goals.Goal:
	_watch_guardian()
	var e: Expedition = _simulation.expedition
	var depth: int = _next_guardian_depth()
	if depth <= 0 or depth - e.deepest_depth > GUARDIAN_WITHIN:
		return null
	var area: AreaDef = Content.area(e.place)
	var who: String = _guardian_name(depth)
	var called: String = who if depth <= area.guardian_stage else "%s on stage %d" % [who, depth]
	var lowest: int = PartyLevels.lowest(_simulation.party)
	var wanted: int = guardian_level(area, depth)
	var goal := Goals.Goal.new(
		"guardian/%s/%d" % [e.place, depth],
		Goals.Kind.GUARDIAN,
		"Beat the %s" % called,
		clampf(float(lowest) / float(maxi(wanted, 1)), 0.0, 1.0),
		"level %d of about %d" % [lowest, wanted],
		"Heroes near level %d can win: fights, training and upgrades get them there." % wanted
	)
	# The Hold order keeps the party from the guardian on its depth (or the one above).
	if e.is_holding() and (depth == e.depth or depth == e.depth - 1):
		goal.hint = holding_hint()
	# Wary of it after a loss: until when by the wall clock, or until which level.
	if e.wariness.is_wary() and e.wariness.stage == depth:
		var left: float = GamePace.real(e.wariness.seconds_left(_simulation.tick))
		goal.sentence = "%s: next try in %s" % [called, _time_left(left)]
		var ends_at: int = e.wariness.ends_at_level()
		if ends_at <= Hero.LEVEL_CAP:
			goal.sentence += ", or at level %d" % ends_at
		goal.hint = wary_hint()
	if lowest >= wanted:
		_say_talents(goal, lowest, e.guardian_order != Expedition.GuardianOrder.HOLD)
	goal.target = depth
	goal.area = e.place
	goal.done = "Goal: beat the %s" % called
	return goal


## The goal of reaching the depth below the deepest yet. At the deepest depth its bar counts down to
## auto-push's next push, reads "on the way" once the target is below, and "Auto is off" when
## nothing will take the party deeper. While the party keeps away from its stage's guardian, whose
## defeat the next stage waits for, it counts nothing and names the guardian, from the loss on: also
## while the party is down. Else, on a journey or down, the party is neither held nor heading on: it
## reads the stage reached.
func next_stage() -> Goals.Goal:
	var e: Expedition = _simulation.expedition
	var next: int = e.deepest_depth + 1
	var fraction: float = clampf(float(e.depth) / float(next), 0.0, 1.0)
	var detail_text: String = "stage %d of %d" % [e.depth, next]
	var how: String = "The party works its way back on, a stable stage at a time."
	var kept: bool = _keeps_away()
	# At the deepest depth the bar follows the timer that decides what comes next.
	if kept:
		detail_text = "after the " + _guardian_name(e.depth)
		var held: bool = e.guardian_order == Expedition.GuardianOrder.HOLD
		how = holding_hint() if held else wary_hint()
	elif e.depth >= e.deepest_depth and e.target_depth > e.depth and _is_going_on():
		fraction = 1.0
		detail_text = "on the way"
		how = "The party is heading on to its target."
	elif _counting():
		var left: float = e.seconds_to_push()
		fraction = _share_run(left, fraction)
		detail_text = "in " + _time_left(GamePace.real(left))
		how = "Hold this stage until it is stable, and the party moves on by itself."
	elif e.depth >= e.deepest_depth and not e.auto_push:
		fraction = 0.0
		detail_text = "Auto is off"
	if not kept and not e.auto_push and e.target_depth < next:
		how = "Raise the target or turn Auto on, and the party heads on."
	var place: String = PlaceText.here(_simulation, next)
	var goal := Goals.Goal.new(
		"depth/%s/%d" % [e.place, next],
		Goals.Kind.DEPTH,
		"Reach " + place,
		fraction,
		detail_text,
		how
	)
	goal.target = next
	goal.area = e.place
	goal.done = "Goal: reached " + place
	return goal


## True once the guardian of [param depth] is beaten: the party has been below it, has beaten it
## before (a load fills its chamber again, and so does time), or its chamber
## holds nobody and no fight with it is going on.
func is_beaten(depth: int) -> bool:
	var e: Expedition = _simulation.expedition
	if e.deepest_depth > depth:
		return true
	if e.deepest_depth < depth:
		return false
	if e.travel.beaten_stage(e.place) >= depth:
		return true
	var level: LabyrinthLevel = _simulation.labyrinth.level(depth)
	var room: int = ChamberRules.way_on_room(level.course)
	if room < 0:
		return false
	var shaft: LabyrinthChamber = level.chambers[room]
	if e.battle != null and e.depth == depth and e.chamber() == shaft:
		return false
	return not e.chambers.is_populated(depth, shaft.index)


## How far the count to the next push has run, 0 to 1; [param otherwise] when the simulation has no
## stable time.
func push_share(otherwise: float) -> float:
	return _share_run(_push_left(), otherwise)


## Has [param values] see all that these goals are read from. The count to a push goes by its whole
## real seconds, and a guardian by whether it still stands in its room.
func show_to(values: ShownValues) -> void:
	var e: Expedition = _simulation.expedition
	var kept: bool = _keeps_away()
	counts = not kept and _counting()
	values.see(ceili(GamePace.real(_push_left())) if counts else -1)
	values.see(e.is_holding())
	values.see(ceili(GamePace.real(e.wariness.seconds_left(_simulation.tick))))
	values.see(e.wariness.ends_at_level())
	values.see(kept)
	values.see(e.battle != null)
	if _guardian_room.x > 0:
		values.see(e.chambers.is_populated(_guardian_room.x, _guardian_room.y))
	values.see(e.place)
	values.see(e.state)
	values.see(e.depth)
	values.see(e.target_depth)
	values.see(e.deepest_depth)
	values.see(e.auto_push)
	values.see(e.guardian_order)
	values.see(e.stable_seconds)


## The level the guardian of [param area]'s [param stage] is balanced for: the area's
## [member AreaDef.guardian_level], and a level more for each stage past its first guardian.
static func guardian_level(area: AreaDef, stage: int) -> int:
	return mini(area.guardian_level + stage - area.guardian_stage, Hero.LEVEL_CAP)


## The guardian goal's hint while the party holds back from it.
static func holding_hint() -> String:
	return (
		"The party is holding back on the Hold order: Orders (%s) sends it in."
		% KeyBook.label(UiRoot.ORDERS)
	)


## The guardian goal's hint while the party keeps from the guardian that beat it.
static func wary_hint() -> String:
	return (
		"Beaten, the party hunts here and grows before it goes back: Orders (%s) sends it now."
		% KeyBook.label(UiRoot.ORDERS)
	)


## The name of the guardian of stage [param depth].
func _guardian_name(depth: int) -> String:
	var def: MonsterDef = Content.monster(_simulation.expedition.chambers.guardian_of(depth))
	return def.display_name if def != null else "guardian"


## Has [param goal], a guardian the party's lowest level [param lowest] is enough for, count what
## else it lacks: its unspent talent points, if it has any; with [param sends] its hint and its
## click are theirs too.
func _say_talents(goal: Goals.Goal, lowest: int, sends: bool) -> void:
	var points: int = PartyLevels.unspent(_simulation.party)
	goal.detail = "level %d" % lowest
	if points <= 0:
		return
	goal.detail = "%d talent%s to spend" % [points, "" if points == 1 else "s"]
	var taken: int = 0
	for hero: Hero in _simulation.party.heroes:
		taken += hero.talents().size()
		if sends and goal.hero_id < 0 and hero.talent_points() > 0:
			goal.hero_id = hero.id
	goal.progress = float(taken) / float(taken + points)
	if sends:
		goal.hint = "The heroes' level is high enough: talents are what they lack."


## The depth of the first guardian at or below the deepest depth that has never been beaten, or
## 0 if there is none within reach of the tracker.
func _next_guardian_depth() -> int:
	var e: Expedition = _simulation.expedition
	var first: int = maxi(e.deepest_depth, Expedition.GUARDIAN_EVERY)
	first = ceili(float(first) / Expedition.GUARDIAN_EVERY) * Expedition.GUARDIAN_EVERY
	for depth: int in range(
		first, e.deepest_depth + GUARDIAN_WITHIN + 1, Expedition.GUARDIAN_EVERY
	):
		if e.chambers.guardian_of(depth) != &"" and not is_beaten(depth):
			return depth
	return 0


## [param seconds] left of a goal's wait: a countdown of seconds, or from an hour on its hours.
static func _time_left(seconds: float) -> String:
	return UiFormat.clock(seconds) if seconds < 3600.0 else UiFormat.duration(seconds, true)


## True while auto-push's next push is coming, which the goal of reaching the next stage counts
## down to unless the party keeps away from a guardian ([method _keeps_away]).
func _counting() -> bool:
	var e: Expedition = _simulation.expedition
	var held: bool = e.depth >= e.deepest_depth and e.depth == e.target_depth
	return held and e.auto_push and _is_going_on()


## True while the party, not on a journey, keeps away from the living guardian of the stage it is
## on, by the Hold order or as that guardian beat it.
func _keeps_away() -> bool:
	var e: Expedition = _simulation.expedition
	return e.state != Expedition.State.JOURNEYING and e.wariness.keeps_from(e, e.depth)


## False while the party is on a journey or reviving, when no push is coming.
func _is_going_on() -> bool:
	var state: Expedition.State = _simulation.expedition.state
	return state != Expedition.State.JOURNEYING and state != Expedition.State.REVIVING


## Seconds to the next push, asked of the simulation once a tick: the answer moves only with
## the tick, and asking builds a list.
func _push_left() -> float:
	if _push_left_at != _simulation.tick:
		_push_left_at = _simulation.tick
		_push_left_kept = _simulation.expedition.seconds_to_push()
	return _push_left_kept


## How far a count to a push with [param left] seconds of it to go has run, 0 to 1;
## [param otherwise] when the simulation has no stable time.
func _share_run(left: float, otherwise: float) -> float:
	var whole: float = _simulation.expedition.stable_seconds
	return clampf(1.0 - left / whole, 0.0, 1.0) if whole > 0.0 else otherwise


## Notes the room whose guardian decides the guardian's goal: the one of the furthest stage
## reached, when a guardian holds it.
func _watch_guardian() -> void:
	var e: Expedition = _simulation.expedition
	_guardian_room = Vector2i.ZERO
	if e.chambers.guardian_of(e.deepest_depth) == &"":
		return
	var room: int = ChamberRules.way_on_room(_simulation.labyrinth.level(e.deepest_depth).course)
	if room >= 0:
		_guardian_room = Vector2i(e.deepest_depth, room)
