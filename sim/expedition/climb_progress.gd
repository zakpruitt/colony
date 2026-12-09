class_name ClimbProgress
extends RefCounted
## Reads of a party changing stage, for the view's crossing: where it is going and how
## far it has come. Reading changes nothing, and nothing here is in the state hash. Kept apart
## from [Expedition] so it stays under gdlint's limits.


## While [param run] is CLIMBING, the stage it is on its way to; otherwise its depth.
static func stage_to(run: Expedition) -> int:
	if run.state != Expedition.State.CLIMBING:
		return run.depth
	return run.depth + run._climb_direction


## The stage [param run] is likeliest to stand on next, for a view that makes it ready: the one
## it climbs to, the one it will be revived on, or the next one toward its target. Its own depth
## where it means to stay (a wipe is not waited for: making a stage it seldom goes to costs more
## than it saves), and on a journey, which leads to another area.
static func stage_ahead(run: Expedition) -> int:
	match run.state:
		Expedition.State.CLIMBING:
			return stage_to(run)
		Expedition.State.JOURNEYING:
			return run.depth
		Expedition.State.REVIVING:
			return run.last_stable_depth
	if run.depth != run.target_depth and not run.is_holding():
		return run.depth + signi(run.target_depth - run.depth)
	return run.depth


## The least seconds of game time before [param run] starts for [method stage_ahead]: what is
## left of its walk to the way there at its speed, with no fight or work on the way. 0.0 once it
## climbs or is being revived, and INF where it is going to no other stage or is on a side path.
static func seconds_to_leave(run: Expedition) -> float:
	if run.state == Expedition.State.CLIMBING or run.state == Expedition.State.REVIVING:
		return 0.0
	if stage_ahead(run) == run.depth or run.side_path >= 0:
		return INF  # on a side path its place is not one along the stage's course
	var speed: float = Expedition.PARTY_SPEED * run._upgrade(UpgradeDef.Stat.TRAVEL_SPEED)
	return absf(PartyPlaces.walk_goal(run, false) - run.x) / speed


## While [param run] is CLIMBING, how far it has come, from 0 to 1; otherwise 0.0.
static func share(run: Expedition) -> float:
	if run.state != Expedition.State.CLIMBING:
		return 0.0
	var span: float = run._climb_to_y - run._climb_from_y
	if is_zero_approx(span):
		return 0.0
	return clampf((run._climb_y - run._climb_from_y) / span, 0.0, 1.0)
