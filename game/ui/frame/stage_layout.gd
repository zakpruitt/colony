class_name StageLayout
extends RefCounted
## Where things are on a [StageList], in the list's own coordinates: each row as drawn now, the
## marks on a row, the arrow back to the party, and the row under a point. A place that moves
## with the scroll asks the list's [StageScroll], which asks nothing of this. It reads the list's
## size and what its rows show, and builds no node.

var _list: StageList
var _scroll: StageScroll


## The places on [param list], scrolled by [param scroll].
func _init(list: StageList, scroll: StageScroll) -> void:
	_list = list
	_scroll = scroll


## The rectangle of the row at [param depth] as drawn now. It may lie outside the panel for a
## stage not on show.
func rung_rect(depth: int) -> Rect2:
	var y: float = StageList.RUNGS_TOP + (depth - _scroll.top) * StageList.PITCH
	return Rect2(0.0, y, StageList.WIDTH, StageList.PITCH)


## The stage of the row at [param at], or 0 for none.
func depth_at(at: Vector2) -> int:
	var bottom: float = StageList.RUNGS_TOP + StageList.RUNGS * StageList.PITCH
	if at.x < 0.0 or at.x >= StageList.WIDTH or at.y < StageList.RUNGS_TOP or at.y >= bottom:
		return 0
	var depth: int = floori(_scroll.top + (at.y - StageList.RUNGS_TOP) / StageList.PITCH)
	return depth if depth >= 1 else 0


## Where [param mark] is drawn on the row at [param depth] now, or an empty rectangle when that
## row does not carry it: &"target" and &"party" are the frames round its number
## ([constant StageList.MARK_BOXES]), &"diamond" the box the party's diamond is drawn in at either
## height of its bob (on the party's row), &"name" the guardian's name.
func mark_rect(depth: int, mark: StringName) -> Rect2:
	if _list._simulation == null:
		return Rect2()
	var shown: Array[StringName] = _list.marks(depth)
	if mark == &"name":
		return _name_rect(depth) if shown.has(&"guardian") else Rect2()
	if not shown.has(&"party" if mark == &"diamond" else mark):
		return Rect2()
	if mark == &"diamond":
		var at: Vector2 = _list._marker_at()
		return Rect2(at.x - 6.0, StageList.RUNGS_TOP + at.y - 6.0, 13.0, 12.0)
	if not StageList.MARK_BOXES.has(mark):
		return Rect2()
	var box: Rect2 = StageList.MARK_BOXES[mark]
	var top: float = floorf(rung_rect(depth).position.y)
	return Rect2(box.position + Vector2(0.0, top), box.size)


## The arrow toward the party's row while scrolled away: at the right of the caption's row when
## the party is above the rows, on the panel's bottom edge when below, so it never covers the
## party's diamond in the top or bottom row. Empty while following.
func arrow_rect() -> Rect2:
	if _scroll.is_following() or _list._simulation == null:
		return Rect2()
	var size: Vector2 = StageList.ARROW_SIZE
	var x: float = floorf((StageList.RAIL_LEFT + StageList.RAIL_RIGHT + 1.0 - size.x) / 2.0)
	var y: float = _list.size.y - size.y
	if _scroll.points_up():
		# In the caption's row, right of the area's name, clear of the rows and so of the diamond.
		x = StageList.WIDTH - StageList.PADDING - size.x
		y = floorf((StageList.CAPTION_HEIGHT - size.y) / 2.0)
	return Rect2(Vector2(x, y), size)


## Where the guardian's name on the row at [param depth] is drawn.
func _name_rect(depth: int) -> Rect2:
	var row: float = floorf(rung_rect(depth).position.y)
	var width: float = FrameInk.of(_list.ladder.guardian_name(depth))
	return Rect2(StageList.NAME_X, row + _list._text_y(), width, UiText.LINE_HEIGHT)
