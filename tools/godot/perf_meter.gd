class_name PerfMeter
extends Node
## Measures where each frame's script time goes, from outside the game, for
## `python tools/dev.py perf`. Put it in the tree before the scene it measures.
##
## It turns off the processing of every node whose script is the game's and calls each one's
## `_process` itself, first in the frame and in the order the engine would (by
## [member Node.process_priority], then tree order), with a clock around each call. The world's
## and the HUD's are played step by step ([PerfSteps]). Every listener of
## Each listener of the world's events ([member World.listeners]) is kept in its place, for its
## kinds, wrapped in a clock; a probe on [signal World.sim_event] counts the events. Each canvas
## item's [signal CanvasItem.draw] reads the clock too: a `_draw` is
## the time from its item's signal to the next one, or to the end of the frame's redraws (a
## tween's step, which the engine runs after them), so it is an estimate, and an item drawn in
## its notification rather than its `_draw` (a [Label]) lands on the item drawn before it.

## Frames left out of the figures at the start, while the scene settles.
const SKIP_FRAMES: int = 30
## The most slow frames listed.
const MAX_SLOW: int = 50
## The frame rate the run is held to, as a played game's display holds it.
const FPS: int = 60

## The names of the two bodies played step by step.
const WORLD_BODY: String = "World.sync"
const HUD_BODY: String = "Hud.advance"

## The names of the bodies whose copies are stale ([method PerfSteps.stale]): each is timed as
## one whole and its steps are left out.
var stale_bodies: PackedStringArray = []
## The steps of the two largest parts, played here.
var steps: PerfSteps = PerfSteps.new()
## A frame whose script time is over this, in milliseconds, is listed.
var slow_ms: float = 8.0

var _world: World
var _driver: SimDriver
var _effects: CombatEffects
var _hud: Hud
## The nodes whose `_process` this calls, in the order it calls them.
var _managed: Array[Node] = []
var _pending: Array[Node] = []
## Nodes of the game's that turned their own processing off, called again once they turn it on.
var _resting: Array[Node] = []
var _order_due: bool = false
## The game's listeners, in order, the clocked stand-in heard in the place of each, and each one's
## part by event kind ("event:<script>.<method>:<kind>"), made as it is wired.
var _originals: Array[Callable] = []
var _wired: Array[Callable] = []
var _listener_labels: Array[PackedStringArray] = []
var _kind_names: PackedStringArray = []
## Each script's draw part, made once ("draw:<script>").
var _draw_labels: Dictionary = {}
var _draw_label: String = ""
var _draw_at: int = 0
## The frame being played: part -> microseconds, draw part -> calls, event kind -> count.
var _frame: Dictionary[String, int] = {}
var _frame_draws: Dictionary[String, int] = {}
var _frame_events: Dictionary[String, int] = {}
var _step_frame: Dictionary[String, int] = {}
var _frame_number: int = 0
## The whole run, over the frames counted.
var _counted: int = 0
var _total: Dictionary[String, int] = {}
var _worst: Dictionary[String, int] = {}
var _calls: Dictionary[String, int] = {}
var _step_total: Dictionary[String, int] = {}
var _step_worst: Dictionary[String, int] = {}
var _script_total: int = 0
var _script_worst: int = 0
var _slow: Array[Dictionary] = []
var _slow_count: int = 0


func _init() -> void:
	name = "PerfMeter"
	process_priority = -1_000_000
	for kind: String in SimEvent.Kind.keys():
		_kind_names.append(kind)


func _enter_tree() -> void:
	var tree: SceneTree = get_tree()
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
		tree.process_frame.connect(_on_frame_begun)
		create_tween().tween_method(_on_redraws_done, 0.0, 1.0, 1.0e9)


func _process(delta: float) -> void:
	_close_draw()
	Engine.max_fps = FPS
	_adopt()
	if _world != null:
		_wire_listeners()
	var resting: Array[Node] = []
	for node: Node in _managed:
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		# On while it runs, so a node that turns its own processing off is seen to.
		node.set_process(true)
		_play(node, delta)
		if not node.is_processing():
			resting.append(node)
		node.set_process(false)
	for node: Node in resting:
		_managed.erase(node)
		_resting.append(node)
	_managed.assign(_managed.filter(func(node: Node) -> bool: return is_instance_valid(node)))


## Calls [param node]'s `_process` for [param delta], timed as its part, the world's and the
## HUD's step by step unless their copies are stale.
func _play(node: Node, delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	if node == _world:
		var heard: int = steps.listener_usec
		var whole_only: bool = stale_bodies.has(WORLD_BODY)
		if whole_only:
			_world.sync(delta)
		else:
			steps.world_sync(_world, delta)
		var whole: int = Time.get_ticks_usec() - started
		_add(WORLD_BODY, whole - (steps.listener_usec - heard))
		if not whole_only:
			_add_steps(WORLD_BODY, steps.world_steps)
	elif node == _hud:
		var whole_only: bool = stale_bodies.has(HUD_BODY)
		if whole_only:
			_hud.advance(delta)
		else:
			steps.hud_advance(_hud, delta)
		_add("process:hud.gd", Time.get_ticks_usec() - started)
		if not whole_only:
			_add_steps(HUD_BODY, steps.hud_steps)
	else:
		node.call(&"_process", delta)
		_add(_process_label(node), Time.get_ticks_usec() - started)


## The run so far as one dictionary, the parts and steps by average, largest first.
func report() -> Dictionary:
	var frames: int = maxi(_counted, 1)
	var parts: Dictionary = {}
	for part: String in _sorted(_total):
		var row: Dictionary = {
			"avg_ms": _ms(_total[part], frames), "worst_ms": _ms(_worst[part], 1)
		}
		if _calls.has(part):
			row["calls"] = snappedf(float(_calls[part]) / frames, 0.01)
		parts[part] = row
	var bodies: Dictionary = {}
	for body_name: String in [WORLD_BODY, HUD_BODY]:
		if not stale_bodies.has(body_name):
			bodies[body_name] = {}
	for key: String in _sorted(_step_total):
		var body: Dictionary = bodies[key.get_slice("|", 0)]
		body[key.get_slice("|", 1)] = {
			"avg_ms": _ms(_step_total[key], frames), "worst_ms": _ms(_step_worst[key], 1)
		}
	var slow: Array[Dictionary] = []
	slow.assign(_slow)
	slow.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["frame"] < b["frame"])
	return {
		"frames": _counted,
		"script_ms": _ms(_script_total, frames),
		"worst_script_ms": _ms(_script_worst, 1),
		"parts": parts,
		"steps": bodies,
		"stale": Array(stale_bodies),
		"slow_ms": slow_ms,
		"slow_count": _slow_count,
		"slow": slow,
	}


func _on_node_added(node: Node) -> void:
	var item: CanvasItem = node as CanvasItem
	if item != null and not item.draw.is_connected(_on_drawn):
		item.draw.connect(_on_drawn.bind(_draw_label_of(item)))
	_pending.append(node)


## The draw part of [param item], worked out once a script: what a node costs as it is added is
## the game's, not the meter's.
func _draw_label_of(item: CanvasItem) -> String:
	var key: Variant = item.get_script()
	if key == null:
		key = item.get_class()
	if not _draw_labels.has(key):
		_draw_labels[key] = "draw:" + PerfSteps.script_of(item)
	var label: String = _draw_labels[key]
	return label


## Takes over each new node of the game's that processes, and remembers the three the frame's
## largest parts are called on.
func _adopt() -> void:
	for node: Node in _managed:
		if is_instance_valid(node) and node.is_processing():
			node.set_process(false)  # turned on again by the game: still called from here
	for node: Node in _resting.duplicate():
		if not is_instance_valid(node):
			_resting.erase(node)
		elif node.is_processing():  # turned on again by the game
			_resting.erase(node)
			_pending.append(node)
	for node: Node in _pending:
		if not is_instance_valid(node) or not node.is_inside_tree() or _managed.has(node):
			continue
		if not _is_game_script(node) or not node.is_processing():
			continue
		node.set_process(false)
		_managed.append(node)
		_order_due = true
		if node is World:
			_world = node
		elif node is SimDriver:
			_driver = node
		elif node is CombatEffects:
			_effects = node
		elif node is Hud:
			_hud = node
	_pending.clear()
	if _order_due:
		_order_due = false
		_managed.sort_custom(_runs_before)


func _runs_before(a: Node, b: Node) -> bool:
	if a.process_priority != b.process_priority:
		return a.process_priority < b.process_priority
	return b.is_greater_than(a)


func _is_game_script(node: Node) -> bool:
	return node.has_method(&"_process") and PerfSteps.script_of(node).ends_with(".gd")


func _process_label(node: Node) -> String:
	if node == _driver:
		return "driver"
	if node == _effects:
		return "effects"
	return "process:" + PerfSteps.script_of(node)


## Puts each listener of the world's events in a clock, keeping its place and its kinds; done
## again whenever the listeners change. A probe on the signal counts the events.
func _wire_listeners() -> void:
	var told: Signal = _world.sim_event
	if not told.is_connected(_on_event_told):
		told.connect(_on_event_told)
	var home: WorldListeners = _world.listeners
	var now: Array[Callable] = home.listeners()
	if now == _wired:
		return
	var originals: Array[Callable] = []
	var kinds: Array[Array] = []
	for listener: Callable in now:
		var index: int = _wired.find(listener)
		originals.append(_originals[index] if index >= 0 else listener)
		kinds.append(home.kinds_of(listener))
	for listener: Callable in now:
		home.stop(listener)
	_originals = originals
	_wired.clear()
	_listener_labels.clear()
	for index: int in originals.size():
		var original: Callable = originals[index]
		var name_of: String = (
			"%s.%s" % [PerfSteps.script_of(original.get_object()), original.get_method()]
		)
		var labels: PackedStringArray = []
		for kind: String in _kind_names:
			labels.append("event:%s:%s" % [name_of, kind])
		_listener_labels.append(labels)
		var clocked: Callable = _clocked(original, index)
		_wired.append(clocked)
		var heard: Array[SimEvent.Kind] = []
		heard.assign(kinds[index])
		home.hear(clocked, heard)


## [param listener], timed as its part for each event it hears.
func _clocked(listener: Callable, index: int) -> Callable:
	return func(event: SimEvent) -> void:
		if not listener.is_valid():
			return  # its object was freed: the game would have dropped it
		var started: int = Time.get_ticks_usec()
		listener.call(event)
		var used: int = Time.get_ticks_usec() - started
		_add(_listener_labels[index][event.kind], used)
		steps.listener_usec += used


func _on_event_told(event: SimEvent) -> void:
	var kind: String = _kind_names[event.kind]
	_frame_events[kind] = _frame_events.get(kind, 0) + 1


func _on_drawn(label: String) -> void:
	_close_draw()
	_draw_label = label
	_frame_draws[_draw_label] = _frame_draws.get(_draw_label, 0) + 1
	_draw_at = Time.get_ticks_usec()


func _close_draw() -> void:
	if _draw_label.is_empty():
		return
	_add(_draw_label, Time.get_ticks_usec() - _draw_at)
	_draw_label = ""


func _on_frame_begun() -> void:
	_close_draw()
	_frame.clear()
	_frame_draws.clear()
	_frame_events.clear()
	_step_frame.clear()


func _on_redraws_done(_value: float) -> void:
	_close_draw()
	_frame_number += 1
	if _frame_number <= SKIP_FRAMES or _world == null:
		return
	_counted += 1
	var script_usec: int = 0
	for part: String in _frame:
		var used: int = _frame[part]
		script_usec += used
		_total[part] = _total.get(part, 0) + used
		var worst: int = _worst.get(part, 0)
		_worst[part] = maxi(worst, used)
	for key: String in _step_frame:
		_step_total[key] = _step_total.get(key, 0) + _step_frame[key]
		var step_worst: int = _step_worst.get(key, 0)
		_step_worst[key] = maxi(step_worst, _step_frame[key])
	for part: String in _frame_draws:
		_calls[part] = _calls.get(part, 0) + _frame_draws[part]
	_script_total += script_usec
	_script_worst = maxi(_script_worst, script_usec)
	if script_usec > slow_ms * 1000.0:
		_note_slow(script_usec)


## Lists the frame just played, keeping the [constant MAX_SLOW] slowest.
func _note_slow(script_usec: int) -> void:
	_slow_count += 1
	var top: Array[Dictionary] = []
	for part: String in _sorted(_frame).slice(0, 3):
		top.append({"part": part, "ms": _ms(_frame[part], 1)})
	(
		_slow
		. append(
			{
				"frame": _frame_number,
				"ms": _ms(script_usec, 1),
				"top": top,
				"events": _frame_events.duplicate(),
			}
		)
	)
	if _slow.size() > MAX_SLOW:
		_slow.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] > b["ms"])
		_slow.resize(MAX_SLOW)


func _add(part: String, usec: int) -> void:
	_frame[part] = _frame.get(part, 0) + usec


func _add_steps(body: String, timed: Dictionary[String, int]) -> void:
	for step: String in timed:
		var key: String = body + "|" + step
		var used: int = timed[step]
		_step_frame[key] = _step_frame.get(key, 0) + used


static func _ms(usec: int, frames: int) -> float:
	return snappedf(usec / 1000.0 / frames, 0.0001)


static func _sorted(table: Dictionary[String, int]) -> Array[String]:
	var keys: Array[String] = []
	keys.assign(table.keys())
	keys.sort_custom(func(a: String, b: String) -> bool: return table[a] > table[b])
	return keys
