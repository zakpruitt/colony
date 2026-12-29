class_name DruidBehind
extends DrawerCanvas
## What a [DruidDrawer] paints behind the fight's figures: a tree and a stag made of light. There
## are two, one over the other. The upper one glows as bright as any; the lower is calm: it does not
## glow, as what glows is laid over everything in front of it, the names and numbers too. Each act
## that shows there is painted by its look ([method DruidLook.draw_behind], [method
## DruidLook.draw_calm]).

## Whether it is the upper one.
var glows: bool
var _drawer: DruidDrawer


func _init(in_the_glow: bool) -> void:
	glows = in_the_glow


## Paints for [param by] from now on, once that is set up.
func stand_behind(by: DruidDrawer) -> void:
	_drawer = by
	_world = by.world()
	name = "Behind" if glows else "Calm"
	z_index = World.SPILT_Z
	z_as_relative = false
	if glows:
		visibility_layer |= WorldGlow.LAYER


## What it paints is of its drawer's picture, for the tests that read that, wherever that and the
## canvas over it, which have painted before it, have nothing.
func _draw() -> void:
	recording = _drawer.recording
	recorded.clear()
	for act: ClassDrawer.Act in _drawer.showing():
		var look: DruidLook = act.shown_by as DruidLook
		if look != null and glows:
			look.draw_behind(act, self)
		elif look != null:
			look.draw_calm(act, self)
	_drawer.recorded.merge(recorded)
