class_name WindowFigure
extends RefCounted
## A figure of the game's ([CharacterSprite]) shown in a window. The world draws one above its
## darkness and gives it its time; in a window it keeps the window's order, its ribbon first so it
## trails behind, and takes no time of its own: whoever shows it moves it and what hangs on it
## ([method extras_of]), only while open, so a closed window costs nothing. Static functions only.


## The figure of [param sheet], made but not added anywhere; null when there is no such sheet.
static func create(sheet: String) -> CharacterSprite:
	if not ResourceLoader.exists(sheet):
		return null
	var figure: CharacterSprite = CharacterSprite.create(sheet)
	if figure == null:
		return null
	keep_order(figure)
	for child: Node in figure.get_children():
		if child is HeroCloth:
			keep_order(child as HeroCloth)
			figure.move_child(child, 0)
	figure.process_mode = Node.PROCESS_MODE_DISABLED
	return figure


## Has [param item], which the world draws above its darkness, drawn in its window's order.
static func keep_order(item: CanvasItem) -> void:
	item.z_index = 0
	item.z_as_relative = true


## Shows [param figure] at [param scale] UI pixels to a sheet pixel, the pattern of its material and
## its sparks with it.
static func scale_to(figure: CharacterSprite, scale: float) -> void:
	figure.scale = Vector2(scale, scale)
	HeroMaterial.scale_to(figure, scale)
	for child: Node in figure.get_children():
		if child is HeroSparks:
			var look: ShaderMaterial = (child as HeroSparks).material as ShaderMaterial
			look.set_shader_parameter(HeroMaterial.PIXEL, scale)


## What hangs on [param figure] and moves with it: its blinks and a drone ([HeroLife]), its sparks
## ([HeroSparks]) and its ribbon ([HeroCloth]). Ask once, as it is made.
static func extras_of(figure: CharacterSprite) -> Array[Node]:
	var found: Array[Node] = figure.get_children()
	var mirror: Node = figure.get_node_or_null(^"Mirror")
	if mirror != null:
		found.append_array(mirror.get_children())
	return found.filter(
		func(node: Node) -> bool: return node is HeroLife or node is HeroSparks or node is HeroCloth
	)


## Moves [param extras] on by [param delta] seconds, as their figure is moved.
static func advance_extras(extras: Array[Node], delta: float) -> void:
	for extra: Node in extras:
		if extra is HeroLife:
			(extra as HeroLife).advance(delta)
		elif extra is HeroSparks:
			(extra as HeroSparks).advance(delta)
		elif extra is HeroCloth:
			(extra as HeroCloth).step(delta)
