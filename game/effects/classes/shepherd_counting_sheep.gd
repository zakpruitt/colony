class_name ShepherdCountingSheep
extends ShepherdLook
## Counting Sheep: a stand-in. Tufts fly from the crook as it is used, and from whoever it reaches.

const ID: StringName = &"counting_sheep"


func used(event: SimEvent, _ability: AbilityDef) -> void:
	drawer.begin(&"used", event, ShepherdTufts.LAST)


func landed(event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	drawer.keep(drawer.begin(&"landed", event, 0.5), _those_reached())


func draw(act: ClassDrawer.Act) -> void:
	var some := drawer.shape_of(act) as Some
	if some == null:
		ShepherdTufts.draw(drawer, paints, crook_of(act), act.age, 8, 90.0, act.salt)
		return
	for i: int in some.who.size():
		var at: Vector2 = some.at[i] - Vector2(0.0, 12.0)
		ShepherdTufts.draw(drawer, paints, at, act.age, 5, 60.0, act.salt + i)
