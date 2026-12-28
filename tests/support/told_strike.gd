class_name ToldStrike
extends HeroStrike
## A strike of the Knight's that paints nothing and writes down what it is told.

## The name of each hook called, in order.
var told: Array[StringName] = []
## How many frames it borrowed in, and was placed in.
var borrowed: int = 0
var placed: int = 0


func class_id() -> StringName:
	return &"knight"


func _began() -> void:
	told.append(_began.get_method())


func _threw() -> void:
	told.append(_threw.get_method())


func _struck(_event: SimEvent) -> void:
	told.append(_struck.get_method())


func _lost() -> void:
	told.append(_lost.get_method())


func _borrow(_sprite: CharacterSprite) -> void:
	borrowed += 1


func _place() -> void:
	super()
	placed += 1
