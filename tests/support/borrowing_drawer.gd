class_name BorrowingDrawer
extends ClassDrawer
## A drawer of the Charmer's moves that is cut short like any other: in each frame that an act of
## its lasts it borrows its hero's snake and has it hold the pose the act is named for
## ([SpriteLoans]), and it gives neither back.


func class_id() -> StringName:
	return &"charmer"


func _tick(act: Act, _delta: float) -> void:
	var sprite: CharacterSprite = _world.character(act.source)
	if sprite != null:
		sprite.companion.take()
		sprite.hold_pose(act.look)
