extends ColonyTest
## Spec 217, tips that keep up: a short rest before a tip shows, none at all while one is showing
## or has just hidden, and nothing else about a tip changed. Each is tried three ways: a tip that
## follows the mouse moved by [method UiTip.point_at], the same tip moved by real mouse motion, and
## a window's tip, which hears its controls' own entering and leaving (headless Godot sends no
## control those, so the test sends them as the GUI would).

enum Way { POINT, FOLLOW, WINDOW }

const FRAME: float = 1.0 / 60.0
const AWAY: Vector2 = Vector2(-100, -100)

## The tip tried, and its controls: the first inside a stand-in window, the second beside it.
var _tip: UiTip
var _holder: Control
var _window: Control
var _first: Control
var _second: Control
## The control a window's tip was last told the pointer entered.
var _under: Control


func before_each() -> void:
	super()
	mouse_move(AWAY)
	_holder = Control.new()
	_holder.theme = UiTheme.theme()
	_holder.size = Vector2(400, 300)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over the test runner's own window, which would take the mouse.
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child_autofree(layer)
	layer.add_child(_holder)
	_window = Control.new()
	_window.size = _holder.size
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_window)
	_first = _spot(_window, Vector2(100, 150))
	_second = _spot(_holder, Vector2(200, 150))


func after_each() -> void:
	mouse_move(AWAY)
	super()


func _spot(parent: Control, at: Vector2) -> Control:
	var spot := Control.new()
	spot.position = at
	spot.size = Vector2(20, 20)
	parent.add_child(spot)
	return spot


## A tip for [param way] over the two controls, moved only by the test.
func _make_tip(way: Way) -> UiTip:
	_tip = UiTip.new()
	_under = null
	_tip.follows_mouse = way != Way.WINDOW
	_holder.add_child(_tip)
	_tip.set_process(false)
	_tip.attach(_first, "First.")
	_tip.attach(_second, "Second.", "Two")
	return _tip


## Puts the pointer on [param control] ([constant UiTip.NOWHERE] for none) the [param way] way.
func _onto(way: Way, control: Control) -> void:
	var at: Vector2 = AWAY if control == null else control.get_global_rect().get_center()
	if way == Way.POINT:
		_tip.point_at(UiTip.NOWHERE if control == null else at)
	elif way == Way.FOLLOW:
		mouse_move(at)
	else:
		mouse_move(at)
		if _under != null:
			_under.mouse_exited.emit()
		_under = control
		if control != null:
			control.mouse_entered.emit()


## Shows [param control]'s tip from cold and lets it fade in whole.
func _shown_whole(way: Way, control: Control) -> void:
	_onto(way, control)
	_tip.advance(UiTip.DELAY + FRAME)
	_tip.advance(UiTip.FADE_SECONDS)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_short_rest() -> void:
	assert_eq(UiTip.DELAY, 0.12, "the rest")
	assert_eq(UiTip.FADE_SECONDS, 0.05, "the fade")
	for way: Way in Way.values():
		var named: String = Way.keys()[way]
		_make_tip(way)
		_onto(way, _second)
		_tip.advance(0.10)
		assert_false(_tip.visible, "%s: 0.10 s: still resting" % named)
		_tip.advance(0.03)
		assert_true(_tip.visible, "%s: 0.13 s: showing" % named)
		assert_eq(_tip.shown_text(), "Second.", "%s: its words" % named)
		assert_lt(_tip.modulate.a, 1.0, "%s: fading in" % named)
		_tip.advance(0.05)
		assert_almost_eq(_tip.modulate.a, 1.0, 0.001, "%s: whole 0.05 s later" % named)
		_onto(way, null)
		_tip.queue_free()


# --- R2 ------------------------------------------------------------------------


func test_r2_warm_no_rest() -> void:
	for way: Way in Way.values():
		var named: String = Way.keys()[way]
		_make_tip(way)
		_shown_whole(way, _first)
		assert_eq(_tip.shown_text(), "First.", "%s: setup: the first shows" % named)
		_onto(way, _second)
		_tip.advance(FRAME)
		assert_true(_tip.visible, "%s: from a showing tip: the next frame" % named)
		assert_eq(_tip.shown_text(), "Second.", "%s: the second's words" % named)
		assert_eq(_tip.modulate.a, 1.0, "%s: whole, no fade" % named)
		_onto(way, null)
		_tip.advance(0.4)
		assert_false(_tip.visible, "%s: hidden off every control" % named)
		_onto(way, _first)
		_tip.advance(FRAME)
		assert_eq(_tip.shown_text(), "First.", "%s: 0.4 s away: still at once" % named)
		assert_eq(_tip.modulate.a, 1.0, "%s: 0.4 s away: whole" % named)
		_onto(way, null)
		_tip.advance(0.6)
		_onto(way, _second)
		_tip.advance(FRAME)
		assert_false(_tip.visible, "%s: 0.6 s away: it rests again" % named)
		_tip.advance(UiTip.DELAY)
		assert_true(_tip.visible, "%s: after its rest" % named)
		_tip.advance(UiTip.FADE_SECONDS)
		# A click on the tip's control, or a notch of the wheel, changes nothing: still warm.
		var on_second: Vector2 = _second.get_global_rect().get_center()
		mouse_button(on_second, true)
		mouse_button(on_second, false)
		_onto(way, _first)
		_tip.advance(FRAME)
		assert_eq(_tip.shown_text(), "First.", "%s: after a click: at once" % named)
		assert_eq(_tip.modulate.a, 1.0, "%s: after a click: whole" % named)
		_tip.advance(UiTip.DELAY + UiTip.FADE_SECONDS)  # shown whichever way it came
		var on_first: Vector2 = _first.get_global_rect().get_center()
		mouse_button(on_first, true, MOUSE_BUTTON_WHEEL_DOWN)
		mouse_button(on_first, false, MOUSE_BUTTON_WHEEL_DOWN)
		_onto(way, _second)
		_tip.advance(FRAME)
		assert_eq(_tip.shown_text(), "Second.", "%s: after a wheel notch: at once" % named)
		assert_eq(_tip.modulate.a, 1.0, "%s: after a wheel notch: whole" % named)
		_onto(way, _first)
		_tip.advance(FRAME)
		assert_eq(_tip.shown_text(), "First.", "%s: setup: the first shows, warm" % named)
		# The first's window closes under the pointer, and the pointer moves on before a frame
		# passes (the GUI tells a window's tip first that the hidden control was left).
		_window.visible = false
		_onto(way, _second)
		_tip.advance(FRAME)
		assert_false(_tip.visible, "%s: after its window closed: it rests again" % named)
		_tip.advance(UiTip.DELAY)
		assert_eq(_tip.shown_text(), "Second.", "%s: after a close: after its rest" % named)
		_window.visible = true
		_onto(way, null)
		_tip.advance(1.0)
		_tip.queue_free()


# --- R3 ------------------------------------------------------------------------


func test_r3_nothing_else_changes() -> void:
	# Where a warm tip stands is where it stands cold.
	_make_tip(Way.POINT)
	_shown_whole(Way.POINT, _second)
	var cold_at: Vector2 = _tip.position
	_onto(Way.POINT, _first)
	_tip.advance(UiTip.FADE_SECONDS)
	_onto(Way.POINT, _second)
	_tip.advance(FRAME)
	assert_eq(_tip.shown_title(), "Two", "setup: shown warm")
	assert_eq(_tip.position, cold_at, "a warm tip stands where a cold one does")
	_onto(Way.POINT, null)
	_tip.queue_free()
	# Something in front of the second control: a window over it.
	var front := Control.new()
	front.position = _second.position - Vector2(10, 10)
	front.size = Vector2(40, 40)
	_holder.add_child(front)
	# A window's tip hears nothing from a control under another (the GUI's own business), and
	# point_at is the pointer's place already found: the mouse's motion asks covered.
	for way: Way in [Way.FOLLOW]:
		var named: String = Way.keys()[way]
		_make_tip(way)
		_tip.covered = func(at: Vector2) -> bool: return front.get_global_rect().has_point(at)
		_holder.move_child(front, -1)
		_shown_whole(way, _first)
		assert_true(_tip.visible, "%s: setup: warm" % named)
		mouse_move(_second.get_global_rect().get_center())
		_tip.advance(FRAME)
		assert_false(_tip.visible, "%s: under a window: hidden at once" % named)
		_tip.advance(1.0)
		assert_false(_tip.visible, "%s: and stays hidden" % named)
		_onto(way, null)
		_tip.queue_free()
	front.queue_free()
	await _check_a_still_tip_draws_nothing()


func _check_a_still_tip_draws_nothing() -> void:
	_make_tip(Way.POINT)
	_shown_whole(Way.POINT, _first)
	_onto(Way.POINT, _second)
	_tip.advance(FRAME)
	assert_eq(_tip.modulate.a, 1.0, "setup: shown warm, whole")
	_tip.set_process(true)
	await get_tree().process_frame
	await get_tree().process_frame
	var draws: Array[int] = [0]
	var count: Callable = func() -> void: draws[0] += 1
	var items: Array[Node] = [_tip]
	items.append_array(_tip.find_children("*", "CanvasItem", true, false))
	for item: Node in items:
		(item as CanvasItem).draw.connect(count)
	for frame: int in 60:
		await get_tree().process_frame
	assert_true(_tip.visible, "still showing")
	assert_eq(draws[0], 0, "a still tip draws nothing over 60 frames")
