class_name CampPan
extends RefCounted
## How the player looks along a [CampScene] wider than its view: a drag, the wheel, the arrows at
## its edges and [method CampScene.show_spot]. It keeps where the pan is going and moves
## [member CampScene.pan] there in [method advance], and only there: the wheel and the arrows ease
## it over [constant EASE_SECONDS], a drag takes it at once. The pan is a whole sprite pixel, held
## to [method room].
##
## Every box of the scene that answers a click hands its mouse events to [method hear] with what
## a click on it does. With no room to pan a press picks at once and nothing else is heard; with
## room, a press and release closer than [constant DRAG_FROM] picks, and one moved further drags.

## UI pixels the mouse moves, held, before a press is a drag.
const DRAG_FROM: float = 4.0
## Sprite pixels a notch of the wheel pans, and a press of an arrow.
const NOTCH: float = 48.0
const ARROW_STEP: float = 160.0
## Seconds an ease of the wheel or an arrow takes.
const EASE_SECONDS: float = 0.2
## Sprite pixels inside each edge of the view a spot stands at to be well in view.
const WELL_IN: float = 24.0
## The arrows' tip.
const ARROW_TIP: String = "More of the Camp"

var _scene: CampScene
## Where the pan is going, and where an ease set out from.
var _to: float = 0.0
var _from: float = 0.0
## Seconds of an ease gone, or less than 0 while none runs.
var _gone: float = -1.0
## True when a drag moved the goal: the next advance takes it at once.
var _jump: bool = false
## The left button held on the scene: where, in the scene's UI pixels, at what pan, whether it
## has moved far enough to drag, and what its release picks.
var _held: bool = false
var _held_at: Vector2 = Vector2.ZERO
var _held_pan: float = 0.0
var _dragging: bool = false
var _pick: Callable = Callable()


func _init(scene: CampScene) -> void:
	_scene = scene


## The pan's greatest value: how far the camp reaches past the view's right edge at pan 0.
func room() -> float:
	var view: float = _scene.size.x / CampScene.SCALE
	return maxf(0.0, floorf(_scene.reach - view / 2.0))


## Where the pan is going: the pan itself at rest.
func goal() -> float:
	return _to


## True while the camp does not stand still: an ease is under way, or a drag not let go.
func is_moving() -> bool:
	return _gone >= 0.0 or _dragging


## Eases the pan to [param to], held to the range; nothing when it is there already.
func ease_to(to: float) -> void:
	var held: float = clampf(roundf(to), 0.0, room())
	if held == _to and (_gone >= 0.0 or held == _scene.pan):
		return
	_to = held
	_from = _scene.pan
	_jump = false
	_gone = 0.0 if _to != _scene.pan else -1.0


## Eases the pan so [param spot] stands in the view's middle. The pan stays where it is, an ease
## under way with it, when the spot stands [constant WELL_IN] or more inside each edge already, or
## [param half] sprite pixels if more: half the room of what stands there.
func show_spot(spot: StringName, half: float = 0.0) -> void:
	var view: float = _scene.size.x / CampScene.SCALE
	var at: float = floorf(_scene.size.x / 2.0) / CampScene.SCALE + CampSpots.at(spot) - _scene.pan
	var inside: float = maxf(WELL_IN, half)
	var seen: bool = at >= inside and at <= view - inside
	ease_to(_scene.pan if seen else float(CampSpots.at(spot)))


## Holds the pan and its goal to the range as it is now, the room having changed. True when the
## pan moved.
func hold() -> bool:
	var most: float = room()
	_to = clampf(_to, 0.0, most)
	_from = clampf(_from, 0.0, most)
	if _scene.pan <= most:
		return false
	_scene.pan = most
	return true


## Puts the pan at 0 at once, every ease and drag forgotten. True when the pan moved.
func rest_at_start() -> bool:
	_to = 0.0
	_gone = -1.0
	_jump = false
	_held = false
	_dragging = false
	_pick = Callable()
	if _scene.pan == 0.0:
		return false
	_scene.pan = 0.0
	return true


## Moves the pan on by [param delta] seconds. True when it moved.
func advance(delta: float) -> bool:
	if _jump:
		_jump = false
		return _move_to(_to)
	if _gone < 0.0:
		return false
	_gone += delta
	var share: float = minf(_gone / EASE_SECONDS, 1.0)
	if share >= 1.0:
		_gone = -1.0
	var eased: float = 1.0 - pow(1.0 - share, 3.0)
	return _move_to(roundf(lerpf(_from, _to, eased)))


## Hears a mouse event on [param from], the scene or one of its boxes; [param pick] is what a
## click there does (none on the scene itself). True when it was heard: the caller accepts it.
func hear(event: InputEvent, from: Control, pick: Callable) -> bool:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if room() <= 0.0:
		var click: bool = button != null and button.pressed
		if not click or button.button_index != MOUSE_BUTTON_LEFT or not pick.is_valid():
			return false
		pick.call()
		return true
	if button != null:
		return _hear_button(button, from, pick)
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	return motion != null and _held and _hear_motion(motion, from)


## A move of the mouse while a press is held drags; one with the left button up says the
## release went elsewhere, and the press is forgotten.
func _hear_motion(motion: InputEventMouseMotion, from: Control) -> bool:
	if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		_held = false
		_dragging = false
		_pick = Callable()
		return false
	var moved: Vector2 = _in_scene(from, motion.position) - _held_at
	if not _dragging and moved.length() <= DRAG_FROM:
		return true
	_dragging = true
	_to = clampf(_held_pan - roundf(moved.x / CampScene.SCALE), 0.0, room())
	_gone = -1.0
	_jump = _to != _scene.pan
	return true


func _hear_button(button: InputEventMouseButton, from: Control, pick: Callable) -> bool:
	match button.button_index:
		MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
			if button.pressed:
				ease_to(_to + NOTCH)
			return true
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
			if button.pressed:
				ease_to(_to - NOTCH)
			return true
		MOUSE_BUTTON_LEFT:
			if button.pressed:
				_held = true
				_dragging = false
				_held_at = _in_scene(from, button.position)
				_held_pan = _scene.pan
				_pick = pick
				return true
			if not _held:
				return false
			var picked: Callable = _pick if not _dragging else Callable()
			_held = false
			_dragging = false
			_pick = Callable()
			if picked.is_valid():
				picked.call()
			return true
	return false


## [param at], a point in [param from]'s own pixels, in the scene's: a box moves with the pan,
## the scene does not.
func _in_scene(from: Control, at: Vector2) -> Vector2:
	return _scene.get_global_transform().affine_inverse() * (from.get_global_transform() * at)


func _move_to(value: float) -> bool:
	if value == _scene.pan:
		return false
	_scene.pan = value
	return true
