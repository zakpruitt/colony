class_name SpriteLoans
extends RefCounted
## What a [CharacterSprite] lends to whoever draws a move of its hero: its companion
## ([method HeroCompanion.take]), a pose of its figure ([method CharacterSprite.hold_pose]) and the
## figure whole, a monster's as well: not drawn ([method hide_figure]), or squeezed about its feet
## ([method squeeze]).
##
## All are lent for a frame. Whoever needs one asks for it in every frame in which it does, of the
## sprite that [method World.character] has then: one may be freed, or made again, between two
## frames. In the first frame in which nobody asks it is back, whatever ended the move, so a drawer
## that is cut short has nothing to undo. Of two who ask for a pose, or squeeze it, the last has it.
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
var _squeezes: bool = false
## True while the figure isn't drawn.
var _hidden: bool = false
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


## The figure is drawn at [param share] of its width and of its height in this frame, its feet
## where they are. A fallen one is always whole.
func squeeze(share: Vector2) -> void:
	if _sprite.is_dead():
		return
	_squeezes = true
	_squeeze_to(share)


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
	if not _squeezes:
		_squeeze_to(Vector2.ONE)
	_pose = false
	_companion = false
	_hides = false
	_squeezes = false


func _make_whole() -> void:
	if _hidden:
		_show_figure(true)
	_squeeze_to(Vector2.ONE)


func _squeeze_to(share: Vector2) -> void:
	if share != squeezed:
		squeezed = share
		_repose.call()


## Shows the figure and what hangs on it, or none of it.
func _show_figure(seen: bool) -> void:
	_hidden = not seen
	(_sprite.get_node("Mirror") as Node2D).visible = seen
	for hung: CanvasItem in [_sprite.look.ribbon, _sprite.look.sparks, _sprite.monster]:
		if hung != null:
			hung.visible = seen
