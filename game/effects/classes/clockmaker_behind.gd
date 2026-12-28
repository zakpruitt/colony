class_name ClockmakerBehind
extends DrawerCanvas
## The canvas behind the figures, for the clock faces of the Clockmaker's looks: over the darkness
## and in the picture of what glows, as its drawer is. It draws whenever its drawer does
## ([method ClockmakerDrawer._draw]), the acts the drawer has, and notes its pixels with the
## drawer's.

var _drawer: ClockmakerDrawer


## Call once, as [param by] is set up.
func stand_behind(by: ClockmakerDrawer) -> void:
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
		var look: ClockmakerLook = act.shown_by as ClockmakerLook
		if look != null:
			look.draw_behind(act, self)
