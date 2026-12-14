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
	return Rect2(0.0, y, _list.width(), StageList.PITCH)


## The stage of the row at [param at], or 0 for none.
func depth_at(at: Vector2) -> int:
	var bottom: float = StageList.RUNGS_TOP + StageList.RUNGS * StageList.PITCH
	if at.x < 0.0 or at.x >= _list.width() or at.y < StageList.RUNGS_TOP or at.y >= bottom:
		return 0
	var depth: int = floori(_scroll.top + (at.y - StageList.RUNGS_TOP) / StageList.PITCH)
	return depth if depth >= 1 else 0


## Where [param mark] is drawn on the row at [param depth] now, or an empty rectangle when that
## row does not carry it: &"target" the target's arrow before its number, &"party" the party's
## number, &"diamond" the box the party's diamond is drawn in at either height of its bob (on the
## spine of the party's row), &"name" the guardian's name as shown.
func mark_rect(depth: int, mark: StringName) -> Rect2:
	if _list._simulation == null:
		return Rect2()
	var shown: Array[StringName] = _list.marks(depth)
	var carried: StringName = &"guardian" if mark == &"name" else mark
	if not shown.has(&"party" if mark == &"diamond" else carried):
		return Rect2()
	var row: float = floorf(rung_rect(depth).position.y)
	var found := Rect2()
	match mark:
		&"name":
			found = _name_rect(depth)
		&"diamond":
			var at: Vector2 = _list._marker_at()
			found = Rect2(at.x - 6.0, StageList.RUNGS_TOP + at.y - 6.0, 13.0, 12.0)
		&"target":
			var dangerous: bool = _list.risk(depth) == DepthLadder.Risk.DANGEROUS
			var middle: float = row + floorf(StageList.PITCH / 2.0)
			found = Rect2(_list._arrow_x(depth, dangerous), middle - 4.0, 5.0, 9.0)
		&"party":
			var width: float = FrameInk.of(str(depth), true)
			var y: float = row + _list._text_y()
			found = Rect2(StageList.NUMBER_RIGHT - width, y, width, UiText.LINE_HEIGHT)
	return found


## The arrow toward the party's row while scrolled away, at the list's right end: on its top edge
## when the party is above the rows, on its bottom edge when below, clear of the diamond and the
## numbers. A long guardian's name on the row beside it may run under its box: [method on_arrow]
## gives such a point to the name. Empty while following.
func arrow_rect() -> Rect2:
	if _scroll.is_following() or _list._simulation == null:
		return Rect2()
	var size: Vector2 = StageList.ARROW_SIZE
	var x: float = _list.width() - StageList.PADDING - size.x
	var y: float = 0.0 if _scroll.points_up() else _list.size.y - size.y
	return Rect2(Vector2(x, y), size)


## True when [param at] is on the arrow back to the party: in its box and not on the guardian's
## name of the row under it, which a point on both belongs to.
func on_arrow(at: Vector2) -> bool:
	if not arrow_rect().has_point(at):
		return false
	var depth: int = depth_at(at)
	return depth == 0 or not mark_rect(depth, &"name").has_point(at)


## Where the guardian's name on the row at [param depth] is drawn, as far as its words (cut short
## when long) ink.
func _name_rect(depth: int) -> Rect2:
	var row: float = floorf(rung_rect(depth).position.y)
	var width: float = FrameInk.of(_list._shown_name(depth))
	return Rect2(StageList.NAME_X, row + _list._text_y(), width, UiText.LINE_HEIGHT)
