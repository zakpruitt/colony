class_name AbilityNode
extends Control
## One node of a four-ability hero's Talents tab ([HeroAbilitiesTab]): an ability at the head of
## its cluster, or one of its augments branching under it.
##
## A node is its picture in a [UiIcon] frame and is as big as that frame: a head's 52x52 and square,
## its picture at three times, with the ability's name centred under it on one line in bold ([member
## name_label], outside the node's own rect), an augment's 36x36 with cut corners, its picture at
## twice, and no words (its words are on its card). Four states ([enum State]), each the frame's
## ([UiIcon]'s states, told apart by more than colour): taken (the picture whole, the border the
## class's colour and a wash of it inside), open (the hero can take it now: a [code]gold[/code]
## border that blinks), open with no point to spend (a [code]soft[/code] border) and closed (the
## picture dark, a padlock). A head's name is the class's colour once the ability is known,
## [code]soft[/code] before.
##
## Over the frame a ring can stand ([method set_asked], [method bought]): [code]gold_hot[/code]
## while the tab asks whether to take the node, and on a buy the tab asked for, from
## [code]gold_hot[/code] to the frame's resting colour over [constant BOUGHT_SECONDS]. The node
## reads nothing itself: its tab sets its state and runs it on.

## A left click on the node.
signal clicked(node_id: StringName)
## The second left click of a double click on the node, after its [signal clicked].
signal double_clicked(node_id: StringName)

## How a node stands for the hero.
enum State { TAKEN, OPEN, OPEN_NO_POINT, CLOSED }

## Seconds a node bought flashes its frame, from [code]gold_hot[/code] to its resting colour.
const BOUGHT_SECONDS: float = 0.4
## The ring's colour while the node is asked about, and at the start of a flash.
const HOT: StringName = &"gold_hot"
## UI pixels between a head's frame and its name.
const NAME_GAP: float = 4.0
## How many times its own size a head's picture is drawn at.
const HEAD_TIMES: int = 3

## The node's id: the ability's for a head, [code]<ability id>.<augment id>[/code] for an augment.
var node_id: StringName
## True for an ability's head, false for an augment.
var head: bool = false
## The node's frame and picture.
var icon: UiIcon
## A head's name under its frame (null for an augment).
var name_label: Label
## The colour the ring over the frame was last painted in; clear when none was.
var ring_painted: Color = Color(0, 0, 0, 0)

var _state: State = State.CLOSED
## The name of the hero's class's colour: a taken node's border and wash, a known head's name.
var _tint: StringName = UiColours.BONE
## Seconds left of the flash of a node just bought.
var _bought: float = 0.0
var _asked: bool = false
var _focus: float = 0.0
## The ring, drawn over the frame.
var _ring: Control


## A node for [param id] showing picture [param picture_id]: a head named [param title] when
## [param is_head], else an augment; [param tint] is its hero's class's UI colour.
func _init(
	id: StringName,
	picture_id: StringName,
	title: String,
	is_head: bool,
	tint: StringName = UiColours.BONE
) -> void:
	node_id = id
	head = is_head
	_tint = tint
	name = "Node_%s" % id
	mouse_filter = Control.MOUSE_FILTER_PASS  # the wheel goes on to the window's scroll
	var shape: UiIcon.Shape = UiIcon.Shape.SQUARE if head else UiIcon.Shape.CUT
	icon = UiIcon.new(picture_id, true, shape, HEAD_TIMES if head else 2)
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.clicked.connect(_on_clicked)
	icon.double_clicked.connect(_on_double_clicked)
	add_child(icon)
	size = icon.size
	custom_minimum_size = size
	_ring = Control.new()
	_ring.name = "Ring"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.size = size
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	if head:
		name_label = WindowText.label("Name", title, UiColours.SOFT, true)
		name_label.mouse_filter = Control.MOUSE_FILTER_PASS  # its card shows under the pointer
		var ink: float = UiText.width(title, true) - UiText.SPACING
		name_label.position = Vector2(floorf((size.x - ink) / 2.0), size.y + NAME_GAP)
		add_child(name_label)
	_apply()


## Shows the node in [param shown] state.
func show_state(shown: State) -> void:
	if shown == _state:
		return
	_state = shown
	_apply()


## How the node stands now.
func state() -> State:
	return _state


## True while the node calls for a click: it is open and the hero has a point to spend.
func is_pulsing() -> bool:
	return _state == State.OPEN


## Rings the frame in [code]gold_hot[/code] while [param asked]: the tab asks whether to take it.
func set_asked(asked: bool) -> void:
	if asked != _asked:
		_asked = asked
		_ring.queue_redraw()


## The node was just bought: its frame flashes from [code]gold_hot[/code] to its resting colour
## over [constant BOUGHT_SECONDS].
func bought() -> void:
	_bought = BOUGHT_SECONDS
	_ring.queue_redraw()


## Locate this branch on arrival from the Hero page.
func spotlight() -> void:
	_focus = 0.6
	_ring.queue_redraw()


## Ends a flash at once: the frame at its resting colour, as when the tab hides mid-flash.
func settle() -> void:
	if _bought > 0.0 or _focus > 0.0:
		_focus = 0.0
		_bought = 0.0
		_ring.queue_redraw()


## Runs the flash of a node bought on by [param delta] seconds, and an open node's blink on the
## frame's clock with everything else on screen that blinks.
func advance(delta: float) -> void:
	icon.advance(delta)
	if _focus > 0.0:
		_focus = maxf(0, _focus - delta)
		_ring.queue_redraw()
	if _bought > 0.0:
		_bought -= delta
		if _bought <= 0.0001:
			_bought = 0.0
		_ring.queue_redraw()


## The name of the colour of the frame's edge now: [code]gold_hot[/code] while asked about, else
## the frame's own ([method UiIcon.frame_colour]).
func frame_colour() -> StringName:
	return HOT if _asked else icon.frame_colour()


## The frame, in the node's own pixels: where the lines to the node end.
func mark_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size)


## The name of the colour a taken node is lit in: its hero's class's.
func fill_colour() -> StringName:
	return _tint


## True when the node shows a padlock (it is closed).
func has_lock() -> bool:
	return icon.has_lock()


func _on_clicked() -> void:
	clicked.emit(node_id)


func _on_double_clicked() -> void:
	double_clicked.emit(node_id)


## The ring over the frame while asked about or flashing: one pixel along the frame's edge.
func _draw_ring() -> void:
	ring_painted = Color(0, 0, 0, 0)
	_badge()
	var colour: Color
	if _focus > 0.0:
		var outer := Rect2(Vector2.ZERO, size).grow(roundf(2 + 10 * _focus))
		_ring.draw_rect(outer, UiColours.over(UiColours.BONE, _focus * 1.6), false, 1)
	if _bought > 0.0:
		_rays()
	if _asked:
		colour = UiColours.colour(HOT)
	elif _bought > 0.0:
		var rest: Color = UiColours.colour(icon.frame_colour())
		colour = rest.lerp(UiColours.colour(HOT), _bought / BOUGHT_SECONDS)
	else:
		return
	var middle: Vector2 = size / 2.0
	var points: PackedVector2Array = icon.outline()
	for i: int in points.size():
		points[i] += (middle - points[i]).sign() * 0.5
	points.append(points[0])
	_ring.draw_polyline(points, colour, 1.0)
	ring_painted = colour


## A learned node seals with a tick. The open ones carry a plus even on the
## dim half of the blink, and a locked one has the icon's own padlock.
func _draw() -> void:
	var edge: Color = UiColours.colour(UiColours.EDGE)
	var ink: Color = UiColours.colour(_tint if _state == State.TAKEN else UiColours.FAINT)
	var mid: Vector2 = size / 2
	if head:
		for side: int in [-1, 1]:
			var before: float = mid.x + side * 34.0
			for j: int in 3:
				var width: int = 13 - 4 * j
				var x: float = before if side > 0 else before - width
				draw_rect(Rect2(x, mid.y - 4 + j * 4, width, 2), ink if j == 0 else edge)
		draw_rect(Rect2(-3, -3, size.x + 6, size.y + 6), edge, false, 1)
	else:
		for side: int in [-1, 1]:
			var x: float = mid.x + side * 20.0
			draw_rect(Rect2(x, mid.y - 6, 1, 12), edge)
			draw_rect(Rect2(x + side, mid.y - 2, 1, 4), ink)


func _badge() -> void:
	if _state != State.TAKEN and _state != State.OPEN:
		return
	var p: Vector2 = size - Vector2(5, 5)
	var ink: Color = UiColours.colour(_tint if _state == State.TAKEN else UiColours.GOLD)
	for j: int in range(-6, 7):
		var span: int = mini(6, 10 - absi(j))
		_ring.draw_rect(Rect2(p.x - span, p.y + j, span * 2 + 1, 1), ink)
	var dark: Color = UiColours.colour(UiColours.FILL)
	if _state == State.TAKEN:
		for j: int in 3:
			_ring.draw_rect(Rect2(p.x - 4 + j, p.y + j, 2, 2), dark)
		for j: int in 6:
			_ring.draw_rect(Rect2(p.x - 2 + j, p.y + 2 - j, 2, 2), dark)
	else:
		_ring.draw_rect(Rect2(p.x - 3, p.y - 1, 7, 3), dark)
		_ring.draw_rect(Rect2(p.x - 1, p.y - 3, 3, 7), dark)


func _rays() -> void:
	var t: float = 1.0 - _bought / BOUGHT_SECONDS
	var light: Color = UiColours.colour(_tint).lerp(UiColours.colour(HOT), 1.0 - t)
	for i: int in 8:
		var direction := Vector2.RIGHT.rotated(TAU * i / 8.0)
		var reach: float = (size.x / 2 + 2) / maxf(absf(direction.x), absf(direction.y))
		var tip: Vector2 = size / 2 + direction * (reach + 14 * t * (2 - t))
		var tail: Vector2 = tip - direction * (8 * (1 - t))
		_ring.draw_line(tail.round(), tip.round(), light, 2)


## Shows the state on the frame, and on a head's name.
func _apply() -> void:
	queue_redraw()
	_ring.queue_redraw()
	match _state:
		State.TAKEN:
			icon.tint = _tint
			icon.show_state(UiIcon.State.OWNED)
		State.OPEN:
			icon.tint = &""
			icon.show_state(UiIcon.State.READY)
		State.OPEN_NO_POINT:
			icon.tint = &""
			icon.show_state(UiIcon.State.OWNED)
		State.CLOSED:
			icon.tint = &""
			icon.show_state(UiIcon.State.CLOSED)
	if name_label != null:
		WindowText.set_colour(name_label, _tint if _state == State.TAKEN else UiColours.SOFT)
