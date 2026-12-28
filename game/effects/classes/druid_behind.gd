class_name DruidBehind
extends DrawerCanvas
## What a [DruidDrawer] paints behind the fight's figures: a tree and a stag made of light, their
## glow as bright as any. Each act that shows there is painted by its look
## ([method DruidLook.draw_behind]).

var _drawer: DruidDrawer


## Paints for [param by] from now on, once that is set up.
func stand_behind(by: DruidDrawer) -> void:
	_drawer = by
	_world = by.world()
	name = "Behind"
	z_index = World.SPILT_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER


## What it paints is of its drawer's picture, for the tests that read that, wherever the drawer has
## painted nothing over it.
func _draw() -> void:
	recording = _drawer.recording
	recorded.clear()
	for act: ClassDrawer.Act in _drawer.showing():
		var look: DruidLook = act.shown_by as DruidLook
		if look != null:
			look.draw_behind(act, self)
	_drawer.recorded.merge(recorded)
