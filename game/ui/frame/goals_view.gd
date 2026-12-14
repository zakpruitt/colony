class_name GoalsView
extends FramePiece
## The goals on the sharp layer, under the place plate: one plate with no title, a [GoalRow] per
## goal [Goals] shows, each a button with its own hairline along its foot; a click on one asks
## [method Goals.press]. It only draws what [Goals] decides, and lays itself out each time the
## goals move ([signal Goals.refreshed]), so it is never a frame behind. When they change, a row
## whose goal stays eases from where it was to its new place over [constant MOVE_SECONDS], and
## the plate's height with them; a new row is at its place at once, and after a stall
## ([method catch_up]) every row is. Nothing is drawn again unless a row's place, a row's
## showing or the plate's size changes; a row whose arrow blinks is drawn again as the blink
## turns, and only then. The plate is as wide as the place plate above it ([method match_width]).

## Seconds a row takes to move to its new place.
const MOVE_SECONDS: float = 0.15
## Space between the plate's edge and its rows, in UI pixels: the border.
const PAD: float = 1.0
## Space between the last row's hairline and the plate's border.
const FOOT: float = 1.0
## The plate's least width; it grows to hold its longest goal.
const MIN_WIDTH: float = 230.0
## The last sentence of every row's tooltip: the key that hides the goals.
const TIP: String = "%s hides or shows the goals."

## One row per goal slot, top to bottom; a slot with no goal is hidden.
var rows: Array[GoalRow] = []

var _goals: Goals
## The half of the blink the rows were last drawn at.
var _dim: bool = false
## Each slot's goal, by its key, as last laid out ("" for none).
var _keys: Array[String] = []
## Each slot's move: from where, to where, and how long it has run.
var _from: Array[float] = []
var _to: Array[float] = []
var _age: Array[float] = []
## Each slot's key and top as a refresh found them, before it moved anything; NAN for none.
var _was_keys: Array[String] = []
var _was: Array[float] = []
## The plate's height's move, the same way.
var _height_from: float = 0.0
var _height_to: float = 0.0
var _height_age: float = MOVE_SECONDS
## Set by [method catch_up] and cleared by the next [method advance]: a change heard between the
## two (the rest of a stall's frame) is at its place at once. One heard earlier in that frame has
## started a move, which [method catch_up] itself ends.
var _snap: bool = false
## The width the goals need, and the width the column asks of the plate (the wider is shown).
var _needed: float = MIN_WIDTH
var _column: float = 0.0


func _init() -> void:
	name = "GoalsView"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i: int in Goals.MOST:
		var row := GoalRow.new()
		row.name = "Goal%d" % i
		row.visible = false
		add_child(row)
		rows.append(row)
		_keys.append("")
		_from.append(0.0)
		_to.append(0.0)
		_age.append(MOVE_SECONDS)
		_was_keys.append("")
		_was.append(NAN)


## Call once: the view shows [param goals] and sends its rows' clicks to it.
func setup(goals: Goals) -> void:
	_goals = goals
	for i: int in rows.size():
		rows[i].pressed.connect(_on_pressed.bind(i))
	goals.refreshed.connect(refresh)
	goals.progressed.connect(_on_progressed)
	refresh()


## Moves the rows on toward their places, and draws again the rows whose arrow blinks when the
## blink turns.
func advance(delta: float) -> void:
	_snap = false
	if _moving():
		_move(delta)
	var dim: bool = FramePiece.blink_dim()
	if dim == _dim:
		return
	_dim = dim
	if not is_visible_in_tree():
		return
	for row: GoalRow in rows:
		if row.visible and row.blinks():
			row.queue_redraw()


## Puts every row and the plate's height at their places at once.
func catch_up() -> void:
	_snap = true
	if _moving():
		_move(MOVE_SECONDS)


## Shows the goals as [Goals] has them now and sizes the plate to hold them; a row whose goal
## was showing starts its move from where it stands.
func refresh() -> void:
	if _goals == null:
		return
	var was_shown: bool = visible
	visible = _goals.is_shown()
	var at_once: bool = _snap or not was_shown or not is_inside_tree()
	_needed = MIN_WIDTH
	for i: int in _goals.count():
		_needed = maxf(_needed, GoalRow.needed_width(_goals.goal_at(i)) + PAD * 2.0)
	var width: float = maxf(_needed, _column)
	for i: int in rows.size():
		var stood: bool = rows[i].visible and not _keys[i].is_empty()
		_was_keys[i] = _keys[i]
		_was[i] = rows[i].position.y if stood else NAN
	var y: float = PAD
	for i: int in rows.size():
		var row: GoalRow = rows[i]
		var goal: Goals.Goal = _goals.goal_at(i)
		row.visible = goal != null
		if goal == null:
			_keys[i] = ""
			continue
		row.show_goal(goal, width - PAD * 2.0)
		if _keys[i] != goal.key or _to[i] != y:
			var from: float = _stood_at(goal.key, y)
			_from[i] = y if at_once else from
			_to[i] = y
			_age[i] = 0.0 if _from[i] != y else MOVE_SECONDS
			_keys[i] = goal.key
		var top: float = _place(_from[i], _to[i], _age[i])
		if row.position != Vector2(PAD, top):
			row.position = Vector2(PAD, top)
		y += row.size.y
	if _goals.count() == 0:
		y += GoalRow.HEIGHT
	var height: float = y + FOOT + PAD
	if height != _height_to:
		_height_from = height if at_once or size.y <= 0.0 else size.y
		_height_to = height
		_height_age = 0.0 if _height_from != height else MOVE_SECONDS
	var shape := Vector2(width, _place(_height_from, _height_to, _height_age))
	if size != shape:
		size = shape


## The width the goals need to show on one line each, in UI pixels.
func needed_width() -> float:
	return _needed


## The plate is at least [param width] wide, so the left column has one edge; laid out again
## only on a change.
func match_width(width: float) -> void:
	if width == _column:
		return
	_column = width
	refresh()


## The tooltip of row [param index]: how to get there, then what a click does (none for a
## finished goal).
func tip(index: int) -> String:
	if _goals == null:
		return ""
	var click: String = _goals.action(index)
	var how: String = _goals.hint(index)
	var said: String = how if click.is_empty() else how + " " + click
	return said + " " + TIP % KeyBook.label(&"goals")


## Each goal's row says how to get there, what a click does, and the key that hides the goals
## ([method tip]).
func add_tips(tips: UiTip) -> void:
	for i: int in rows.size():
		tips.attach(rows[i], tip.bind(i))


## True while a row or the plate's height has not reached its place.
func _moving() -> bool:
	if _height_age < MOVE_SECONDS:
		return true
	for i: int in rows.size():
		if _age[i] < MOVE_SECONDS:
			return true
	return false


## Runs the moves on by [param delta] seconds; a row or the plate is touched only when it
## moves a whole pixel.
func _move(delta: float) -> void:
	for i: int in rows.size():
		if _age[i] >= MOVE_SECONDS:
			continue
		_age[i] = minf(_age[i] + delta, MOVE_SECONDS)
		var top: float = _place(_from[i], _to[i], _age[i])
		if rows[i].position.y != top:
			rows[i].position.y = top
	_height_age = minf(_height_age + delta, MOVE_SECONDS)
	var height: float = _place(_height_from, _height_to, _height_age)
	if size.y != height:
		size.y = height


## Where the row of [param key] stood before this refresh moved anything; [param otherwise] for
## a goal that was not showing.
func _stood_at(key: String, otherwise: float) -> float:
	for i: int in _was_keys.size():
		if _was_keys[i] == key and not is_nan(_was[i]):
			return _was[i]
	return otherwise


## Where a move from [param from] to [param to] stands after [param age] seconds: easing out,
## in whole pixels.
static func _place(from: float, to: float, age: float) -> float:
	var t: float = clampf(age / MOVE_SECONDS, 0.0, 1.0)
	return roundf(lerpf(from, to, 1.0 - (1.0 - t) * (1.0 - t)))


func _on_pressed(index: int) -> void:
	_goals.press(index)


## The line of row [param index] moved on: drawn again on a whole pixel, nothing laid out.
func _on_progressed(index: int) -> void:
	rows[index].progress_moved()
