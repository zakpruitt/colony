class_name LamplighterBehind
extends DrawerCanvas
## The canvas behind the figures, for the light the Lamplighter's looks have stand there: over the
## darkness and in the picture of what glows, as its drawer is. It draws whenever its drawer does
## ([method LamplighterDrawer._draw]), the acts the drawer has, and notes its pixels with the
## drawer's.

var _drawer: LamplighterDrawer


## Call once, as [param by] is set up.
func stand_behind(by: LamplighterDrawer) -> void:
	_drawer = by
	_world = by.world()
	name = "Behind"
	z_index = World.SPILT_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER


## Lays [param ink] in [param colour], its own middle at [param at], in one stroke.
func lay(ink: PixelInk, at: Vector2i, colour: Color) -> void:
	draw_set_transform(Vector2(at))
	ink.draw_in(self, colour)
	draw_set_transform(Vector2.ZERO)
	if recording:
		for pixel: Vector2 in ink.pixels():
			recorded[at + Vector2i(pixel)] = colour


func _draw() -> void:
	recording = _drawer.recording
	recorded = _drawer.recorded
	for act: ClassDrawer.Act in _drawer._acts:
		var look: LamplighterLook = act.shown_by as LamplighterLook
		if look != null:
			look.draw_behind(act, self)
