class_name SpriteLoans
extends RefCounted
## What a [CharacterSprite] lends to whoever draws a move of its hero: its companion
## ([method HeroCompanion.take]) and a pose of its figure ([method CharacterSprite.hold_pose]).
##
## Both are lent for a frame. Whoever needs one asks for it in every frame in which it does, of the
## sprite that [method World.character] has then: one may be freed, or made again, between two
## frames. In the first frame in which nobody asks it is back, whatever ended the move, so a drawer
## that is cut short has nothing to undo. Of two who ask for a pose the last has it.
##
## A frame ends for it as the sprite moves on ([method CharacterSprite.advance]), which the [World]
## has it do after its drawers. A frame that leaves the sprite as it is (a hit-stop, a hero lying
## fallen) ends as its [HeroLife] moves on, which it does in every one.

var _sprite: CharacterSprite
## What has been asked for in this frame.
var _pose: bool = false
var _companion: bool = false
## True from the sprite's end of a frame until its life has moved on.
var _ended: bool = false


func _init(sprite: CharacterSprite) -> void:
	_sprite = sprite


## Its figure is asked to hold a pose in this frame.
func ask_pose() -> void:
	_pose = true


## Its companion is asked for in this frame.
func ask_companion() -> void:
	_companion = true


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
	_pose = false
	_companion = false
