class_name SpriteLoans
extends RefCounted
## What a [CharacterSprite] lends to whoever draws a move of its hero: its companion
## ([method HeroCompanion.take]), a pose of its figure ([method CharacterSprite.hold_pose]) and the
## figure whole, a monster's as well: not drawn ([method hide_figure]), carried off by something
## that has it inside ([method carry_off]), squeezed about its feet ([method squeeze]), or drawn
## away from its place and turned over ([method move_figure]).
##
## All are lent for a frame. Whoever needs one asks for it in every frame in which it does, of the
## sprite that [method World.character] has then: one may be freed, or made again, between two
## frames. In the first frame in which nobody asks it is back, whatever ended the move, so a drawer
## that is cut short has nothing to undo. Of two who ask for a pose, squeeze it or move it, the last
## has it.
##
## A frame ends for it as the sprite moves on ([method CharacterSprite.advance]), which the [World]
## has it do after its drawers. A frame that leaves the sprite as it is (a hit-stop, a hero lying
## fallen) ends as its [HeroLife] moves on, which it does in every one; for a monster, which has
## none, a hit-stop is all one frame.

## The middle of the feet's row, about which a figure is squeezed, from its sprite's place.
const FEET := Vector2(0.5, 1.0)

## How much of its width and of its height the figure is drawn at.
var squeezed: Vector2 = Vector2.ONE

var _sprite: CharacterSprite
## Poses the sprite for its clocks as they stand.
var _repose: Callable
## What has been asked for in this frame.
var _pose: bool = false
var _companion: bool = false
var _hides: bool = false
var _carried: bool = false
var _squeezes: bool = false
var _moves: bool = false
## True while the figure isn't drawn, and while it is drawn away from its place: how far, in pixels,
## and turned by how much.
var _hidden: bool = false
var _moved: bool = false
var _by: Vector2 = Vector2.ZERO
var _turned: float = 0.0
## Where it is while something has it inside, in the world's pixels; empty while it is in its place.
var _inside: Rect2 = Rect2()
## True from the sprite's end of a frame until its life has moved on.
var _ended: bool = false


func _init(sprite: CharacterSprite, repose: Callable) -> void:
	_sprite = sprite
	_repose = repose


## Its figure is asked to hold a pose in this frame.
func ask_pose() -> void:
	_pose = true


## Its companion is asked for in this frame.
func ask_companion() -> void:
	_companion = true


## The figure isn't drawn in this frame, nor anything that hangs on it: its companion, its ribbon,
## what it sheds. The marks over it and a champion's stay, and it stands where it stood. A fallen
## one is always seen.
func hide_figure() -> void:
	if _sprite.is_dead():
		return
	_hides = true
	if not _hidden:
		_show_figure(false)


## The figure isn't drawn in this frame ([method hide_figure]), and nobody is where it stands:
## something has it inside, within [param box] in the world's pixels. No mark hangs over its place
## then, nor a champion's, nor a name, and a blow on it is drawn where it is ([method seen_at]).
func carry_off(box: Rect2) -> void:
	if _sprite.is_dead():
		return
	hide_figure()
	_carried = true
	_inside = box


## Whether something has the figure inside, away from its place ([method carry_off]), in this frame
## or, until somebody has asked in it, in the last.
func is_away() -> bool:
	return _inside.has_area()


## Where [param at], a point on the figure's body as it stands, is to be seen: there, or while
## something has it inside at the same share of the way across and down that.
func seen_at(at: Vector2) -> Vector2:
	if not is_away():
		return at
	var body: Rect2 = SpriteBounds.body_rect(_sprite)
	var share: Vector2 = (at - body.position) / body.size.max(Vector2.ONE)
	return (_inside.position + share.clamp(Vector2.ZERO, Vector2.ONE) * _inside.size).round()


## The figure is drawn at [param share] of its width and of its height in this frame, its feet
## where they are. A fallen one is always whole.
func squeeze(share: Vector2) -> void:
	if _sprite.is_dead():
		return
	_squeezes = true
	_squeeze_to(share)


## The figure is drawn [param by] pixels from its place in this frame, turned over backwards by
## [param turned] radians about its feet (forwards below 0) and lifted as far as keeps all of it
## over the row they stand on: a quarter turn lays it on its back. One that floats turns where it
## floats. Its place, its marks and what it has shed stay. A fallen one lies as it fell.
func move_figure(by: Vector2, turned: float = 0.0) -> void:
	if _sprite.is_dead():
		return
	_moves = true
	_move_to(by, turned)


## Its sprite has turned round, which puts its Mirror back: a figure that was moved in this frame is
## moved as far again, turned over backwards from the way it faces now.
func turn_round() -> void:
	if _moved:
		_move_to(_by, _turned)


## Whether anybody has the sprite, or something of it, in this frame: what has been asked for in it
## so far. Whoever draws a move only while nobody else has its hero asks this, once the drawers
## have moved on and before asking for anything itself.
func is_lent() -> bool:
	return _pose or _companion or _hides or _squeezes or _moves


## How far a figure squeezed about its rig's corner is moved for its feet to stay where they are.
func foothold() -> Vector2:
	return FEET * (Vector2.ONE - squeezed)


## The figure is its own at once, whole and in no pose: its sprite falls, or goes out of sight.
func let_go() -> void:
	_sprite.hold_pose(&"")
	_make_whole()


## The frame ends as the sprite moves on: what nobody has asked for in it is back.
func end_frame() -> void:
	_ended = true
	_take_back()


## The frame ends as the sprite's life moves on, unless the sprite has ended it.
func end_still_frame() -> void:
	if not _ended:
		_take_back()
	_ended = false


func _take_back() -> void:
	if not _pose and not _sprite.look.pose.is_empty():
		_sprite.hold_pose(&"")
	if not _companion and _sprite.companion != null:
		_sprite.companion.give_back()
	if not _hides and _hidden:
		_show_figure(true)
	if not _carried:
		_inside = Rect2()
	if not _squeezes:
		_squeeze_to(Vector2.ONE)
	if not _moves and _moved:
		_move_to(Vector2.ZERO, 0.0)
	_pose = false
	_companion = false
	_hides = false
	_carried = false
	_squeezes = false
	_moves = false


func _make_whole() -> void:
	_inside = Rect2()
	if _hidden:
		_show_figure(true)
	if _moved:
		_move_to(Vector2.ZERO, 0.0)
	_squeeze_to(Vector2.ONE)


func _squeeze_to(share: Vector2) -> void:
	if share != squeezed:
		squeezed = share
		_repose.call()


## Draws the figure [param by] pixels from its place, turned [param turned] radians. All that hangs
## on it goes by its Mirror, which is turned about the middle of the feet's row.
func _move_to(by: Vector2, turned: float) -> void:
	_moved = by != Vector2.ZERO or turned != 0.0
	_by = by
	_turned = turned
	var mirror := _sprite.get_node("Mirror") as Node2D
	var rest := Vector2(0.0 if mirror.scale.x > 0.0 else 1.0, 0.0)
	var feet: Vector2 = FEET - Vector2(0.0, SpriteBounds.hover(_sprite))
	var box: Rect2i = SpriteBounds.box_of(_sprite)
	var under: float = FEET.x - box.position.x if turned > 0.0 else box.end.x - FEET.x
	var lift := Vector2(0.0, -under * absf(sin(turned)))
	mirror.rotation = -mirror.scale.x * turned
	mirror.position = (feet + lift + by - (feet - rest).rotated(mirror.rotation)).round()
	if _sprite.monster != null:
		_sprite.monster.queue_redraw()  # what its script draws, it draws where the Mirror is


## Shows the figure and what hangs on it, or none of it.
func _show_figure(seen: bool) -> void:
	_hidden = not seen
	(_sprite.get_node("Mirror") as Node2D).visible = seen
	for hung: CanvasItem in [_sprite.look.ribbon, _sprite.look.sparks, _sprite.monster]:
		if hung != null:
			hung.visible = seen
