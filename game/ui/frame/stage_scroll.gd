class_name StageScroll
extends RefCounted
## Where a [StageList] is scrolled: the stage of its top row as drawn (fractional while it eases
## to a new one), whether it follows the party or stays where the player put it, and when it goes
## back to following. It reads the list's simulation, the party's stage as the list shows it and
## the row the list flashes, and builds no node. The list moves it on in its own advance.

## The top of the list as drawn: a stage, fractional while it scrolls. Only the scroll moves it.
var top: float = 1.0

var _list: StageList
## True while the list keeps the party's row in view; false while scrolled away.
var _following: bool = true
## The top row while scrolled away.
var _view_top: int = 1
## Seconds since the mouse was last over a list scrolled away.
var _away: float = 0.0


## The scroll of [param list].
func _init(list: StageList) -> void:
	_list = list


## The stage of the top row: the party's stage stays among the [constant StageList.RUNGS] below
## it. While scrolled away, the top row the player scrolled to.
func first() -> int:
	if _list._simulation == null:
		return 1
	if not _following:
		return _view_top
	return maxi(roundi(_list._party_depth()) - StageList.ABOVE, 1)  # the shown stage's


## Scrolls the list by [param rungs] (positive is deeper), from stage 1 at the top down to
## [constant StageList.BELOW_DEEPEST] rows below the furthest stage ever reached, and stops it
## following the party. While following, the first row is the next whole one from the list as
## drawn, so a notch moves it at most one row even while the party is between stages. Scrolling
## back onto exactly the party's own view follows it again.
func by(rungs: int) -> void:
	if _list._simulation == null or rungs == 0:
		return
	var from: int = _view_top
	if _following:
		from = floori(top + 0.01) if rungs > 0 else ceili(top - 0.01)
	_view_top = clampi(from + rungs, 1, _max_top())
	_following = absf(_view_top - _top_for(_list._party_at)) < 0.01
	_away = 0.0
	_list.advance(0.0)


## True while the list keeps the party's row in view, false while scrolled away.
func is_following() -> bool:
	return _following


## Brings the list back to following the party (the arrow's click).
func follow() -> void:
	_following = true
	_away = 0.0


## The mouse came over the list: the [constant StageList.RETURN_SECONDS] back to following the
## party start again once it leaves.
func stay() -> void:
	_away = 0.0


## True when the party's row is above the view, so the arrow toward it points up.
func points_up() -> bool:
	return _follow_top() < _view_top


## The top as drawn put where it keeps the party in view, at once: as the list is set up.
func start() -> void:
	top = _top_for(_list._party_at)


## Moves the top as drawn on toward where it is going by [param delta] seconds. A list scrolled
## away follows the party again after [constant StageList.RETURN_SECONDS] without the mouse over
## it ([param pointer_in] while it is).
func advance(delta: float, pointer_in: bool) -> void:
	if not _following and not pointer_in:
		_away += delta
		if _away >= StageList.RETURN_SECONDS:
			follow()
	# A scrolled list stays where it was put, even when the party's own view comes to
	# the same rows; only the arrow's click and the timer above bring it back.
	if not _following:
		_view_top = clampi(_view_top, 1, _max_top())
	var goal: float = _top_for(_list._party_at) if _following else float(_view_top)
	if absf(goal - top) > StageList.RUNGS:
		top = goal
	else:
		top = lerpf(top, goal, 1.0 - exp(-StageList.SCROLL_RATE * delta))
		if absf(goal - top) < 0.01:
			top = goal


## Puts the row of [param level_depth] on show, scrolling to it at once if it is not, so a row
## the list flashes is on show while it blinks.
func bring(level_depth: int) -> void:
	if _list._simulation == null or level_depth < 1:
		return
	var goal: float = _top_for(_list._party_depth()) if _following else float(_view_top)
	if not _within(level_depth, goal):
		var deepest: int = maxi(_max_top(), level_depth - StageList.RUNGS + 1)
		_view_top = clampi(level_depth - StageList.ABOVE, 1, deepest)
		_following = false
		_away = 0.0
		goal = float(_view_top)
	if not _within(level_depth, top):
		top = goal


## Notes in [param values] what the rows are shown from here: whether the list follows the party
## and the top row it was scrolled to.
func note(values: ShownValues) -> void:
	values.see(_following)
	values.see(_view_top)


## The top row that keeps the party in view, as a whole stage.
func _follow_top() -> int:
	return roundi(_top_for(_list._party_at))


## The deepest top row the list scrolls to: its bottom row [constant StageList.BELOW_DEEPEST]
## below the furthest stage ever reached, never above the party's own view or a flashing row.
func _max_top() -> int:
	var e: Expedition = _list._simulation.expedition
	var deepest: int = maxi(e.deepest_depth, e.depth)
	var most: int = maxi(deepest + StageList.BELOW_DEEPEST - StageList.RUNGS + 1, _follow_top())
	if _list._flash > 0.0:
		most = maxi(most, _list._flash_depth - StageList.RUNGS + 1)
	return maxi(most, 1)


## True when the row of [param depth] lies wholly on the list with [param at_top] at its top.
func _within(depth: int, at_top: float) -> bool:
	return depth >= at_top - 0.01 and depth + 1 <= at_top + StageList.RUNGS + 0.01


## The top of the list that keeps [param party_at] [constant StageList.ABOVE] rows down.
func _top_for(party_at: float) -> float:
	return maxf(party_at - StageList.ABOVE, 1.0)
