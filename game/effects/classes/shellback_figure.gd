class_name ShellbackFigure
extends RefCounted
## The Shellback's figure while an ability has it: how it goes into its shell and comes out of it,
## its eyes first and last of all, and where its shell and its feet are. The shell itself is a
## [ShellbackShell], which a look paints.
##
## All of it is lent a frame at a time ([SpriteLoans]), so it is to be asked in every frame; one
## nobody asks in stands there as it is.

const BARE: StringName = &"bare"
## Where the middle of its shell is on the Shellback's sheet, and the part of the figure it is on.
const ON_SHEET := Vector2(21.5, 20.5)
const ARM: NodePath = ^"Mirror/Rig/arm"
## Going in: the shares of the way there by which its eyes are in and from which the rest of it
## follows, and how much of its width and height is left then, all of it behind the shell.
const EYES_IN: float = 0.45
const REST_FROM: float = 0.3
const IN_IT := Vector2(0.25, 0.35)
## Coming out: how much of it is there at first, the seconds until it is whole, and those from which
## and until which its eyes come.
const FIRST_OUT := Vector2(0.7, 0.45)
const WHOLE_IN: float = 0.16
const EYES_FROM: float = 0.12
const EYES_OUT: float = 0.4


## The figure of [param sprite] is [param share] (0 to 1) of the way into its shell, which the look
## paints: the eyes first, then the rest of it. To be asked in every frame of it.
static func go_in(sprite: CharacterSprite, share: float) -> void:
	sprite.hold_pose(BARE)
	if sprite.companion != null:
		sprite.companion.take()
	_have_eyes_in(sprite, minf(share / EYES_IN, 1.0))
	var rest: float = clampf((share - REST_FROM) / (1.0 - REST_FROM), 0.0, 1.0)
	sprite.loans.squeeze(Vector2.ONE.lerp(IN_IT, rest * rest))


## The figure of [param sprite] is in its shell in this frame, and nothing of it is seen.
static func keep_in(sprite: CharacterSprite) -> void:
	sprite.loans.hide_figure()
	_have_eyes_in(sprite, 1.0)


## The figure of [param sprite] is out of its shell since [param since] seconds: it springs up, and
## its eyes come last. True once all of it is there.
static func come_out(sprite: CharacterSprite, since: float) -> bool:
	var eyes: float = clampf((since - EYES_FROM) / (EYES_OUT - EYES_FROM), 0.0, 1.0)
	_have_eyes_in(sprite, 1.0 - minf(ShellbackLook.back_out(eyes), 1.0))
	var share: float = clampf(since / WHOLE_IN, 0.0, 1.0)
	if share < 1.0:
		sprite.loans.squeeze(FIRST_OUT.lerp(Vector2.ONE, ShellbackLook.back_out(share)))
	return since >= EYES_OUT


## The eyes of [param sprite] are [param share] of the way in, in this frame, if they move of
## themselves on it.
static func _have_eyes_in(sprite: CharacterSprite, share: float) -> void:
	var eyes := sprite.companion as ShellbackCompanion
	if eyes != null:
		eyes.draw_in(share)


## Where the middle of the shell on the arm of [param sprite] is.
static func on_arm(sprite: CharacterSprite) -> Vector2:
	var arm := sprite.get_node(ARM) as Sprite2D
	return sprite.position + arm.global_transform * (arm.offset + ON_SHEET) - sprite.global_position


## Where the feet of [param sprite] are, as a blow or its own strike has moved it.
static func feet_of(sprite: CharacterSprite) -> Vector2:
	return sprite.position + Vector2(sprite.seat.rig_shift().x, minf(sprite.moves.shift.y, 0.0))
