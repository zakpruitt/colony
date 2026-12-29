class_name ReaperBehind
extends DrawerCanvas
## The canvas behind the figures, for what the Reaper's looks have stand there: the moon, the
## scarecrow. It is over the darkness and in the picture of what glows, as its drawer is, draws
## whenever its drawer does ([method ReaperDrawer._draw]), the acts the drawer has, and notes its
## pixels with the drawer's.

var _drawer: ReaperDrawer


## Call once, as [param by] is set up.
func stand_behind(by: ReaperDrawer) -> void:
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
		var look: ReaperLook = act.shown_by as ReaperLook
		if look != null:
			look.draw_behind(act, self)
