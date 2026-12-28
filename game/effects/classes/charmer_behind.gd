class_name CharmerBehind
extends DrawerCanvas
## The canvas behind the figures, for what of the Charmer's looks goes round them: over the darkness
## and in the picture of what glows, as its drawer is. It draws whenever its drawer does
## ([method CharmerDrawer._draw]), the acts the drawer has, and notes its pixels with the drawer's.

var _drawer: CharmerDrawer


## Call once, as [param by] is set up.
func stand_behind(by: CharmerDrawer) -> void:
	_drawer = by
	_world = by.world()
	name = "Behind"
	z_index = World.SPILT_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER


func _draw() -> void:
	recording = _drawer.recording
	recorded = _drawer.recorded
	for act: ClassDrawer.Act in _drawer._acts:
		var look: CharmerLook = act.shown_by as CharmerLook
		if look != null:
			look.draw_behind(act, self)
