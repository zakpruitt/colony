class_name EnforcerDrawer
extends ClassDrawer
## The looks of the Enforcer's abilities.


func _init() -> void:
	_book_asks_middles = true
	for id: StringName in [&"slap_shot", &"into_the_boards", &"drop_the_gloves", &"hat_trick"]:
		add_look(id, EnforcerLook.new(self))


func class_id() -> StringName:
	return &"enforcer"
