class_name CharmerLook
extends AbilityLook
## The look of one of the Charmer's abilities: what [CharmerDrawer] hands the ability's events and
## acts to.

var drawer: CharmerDrawer


func _init(by: CharmerDrawer) -> void:
	drawer = by


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass
