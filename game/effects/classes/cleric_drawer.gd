class_name ClericDrawer
extends ClassDrawer
## The looks of the Cleric's abilities. It takes none yet: each is drawn by the shared effects
## until its look is a function here and its id is in [method abilities].


func class_id() -> StringName:
	return &"cleric"
