class_name TakingNothing
extends ClassDrawer
## A drawer that takes none of its class's abilities: a test puts it in that class's drawer's
## place ([method ClassDrawers.put]), so the shared effects draw the class's abilities as they
## draw one no drawer takes. Every class has a drawer that takes its four, so a test that needs
## such an ability makes one this way.

var _class: StringName


func _init(of_class: StringName) -> void:
	_class = of_class


func class_id() -> StringName:
	return _class


func abilities() -> Array[StringName]:
	return []
