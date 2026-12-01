extends MainFixture
## Spec 123: the Deepglow glow. Headless Godot draws nothing, so these read the tree: what is
## drawn in the picture of what glows, where that picture is added, and where a Deepglow
## character stands among the world's layers. The look is Zak's.

## The made-up Deepglow figure the showcase's glow moment shows.
const FIGURE: String = "res://assets/sprites/dev/deepglow_figure.png"
const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"
const KNIGHT: int = 1
## Seconds of quiet after which nothing is left on the effects layer (specs 010 and 024).
const QUIET_SECONDS: float = 5.0

# --- Helpers -------------------------------------------------------------------


## True when [param item] is drawn in the glow's picture: it and every canvas item above it are on
## [constant WorldGlow.LAYER] (a parent off the layer hides its children from the picture).
static func _in_glow(item: CanvasItem) -> bool:
	var node: Node = item
	while node is CanvasItem:
		if (node as CanvasItem).visibility_layer & WorldGlow.LAYER == 0:
			return false
		node = node.get_parent()
	return true


## The z [param item] is drawn at, its parents' added while it is relative to them.
static func _absolute_z(item: CanvasItem) -> int:
	var z: int = 0
	var node: Node = item
	while node is CanvasItem:
		var canvas_item: CanvasItem = node
		z += canvas_item.z_index
		if not canvas_item.z_as_relative:
			break
		node = node.get_parent()
	return z


## The made-up Deepglow figure, standing among [param world]'s characters.
func _figure(world: World) -> CharacterSprite:
	var figure: CharacterSprite = CharacterSprite.create(FIGURE)
	world.get_node("Characters").add_child(figure)
	return figure


## The canvas layer [param glow] adds its picture on, or null.
static func _added_layer(glow: WorldGlow) -> CanvasLayer:
	var found: Array[Node] = glow.find_children("*", "CanvasLayer", true, false)
	return found[0] as CanvasLayer if found.size() == 1 else null


## The node that draws the veil in the glow picture: one of [param world]'s, with the veil's own
## material, or null.
static func _veil_in_picture(world: World) -> Node2D:
	var veil: CanvasItem = world.ambience.find_child("Veil", true, false) as CanvasItem
	if veil == null:
		return null
	for child: Node in world.get_children():
		if child is Node2D and child != veil and (child as Node2D).material == veil.material:
			return child as Node2D
	return null


## Every made-up Deepglow figure among [param world]'s characters (the heroes are Deepglow too).
static func _deepglow_characters(world: World) -> Array[CharacterSprite]:
	var found: Array[CharacterSprite] = []
	for child: Node in world.get_node("Characters").get_children():
		var sheet: Texture2D = SpriteBounds.sheet_of(child)
		if child is CharacterSprite and sheet != null and sheet.resource_path == FIGURE:
			found.append(child)
	return found


## A master-palette monster standing among [param world]'s characters.
static func _old_sprite(world: World) -> CharacterSprite:
	var monster: CharacterSprite = CharacterSprite.for_monster(&"skeleton")
	world.get_node("Characters").add_child(monster)
	return monster


# --- R1 ------------------------------------------------------------------------


func test_r1_the_world_has_a_glow_under_the_ui() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	var glow: WorldGlow = main.world.glow
	assert_not_null(glow, "the world has a glow")
	if glow == null:
		return
	var emission: SubViewport = glow.emission_viewport()
	assert_not_null(emission, "with a picture of what glows")
	if emission == null:
		return
	assert_eq(emission.size, Vector2i(640, 360), "the world's size")
	assert_same(emission.world_2d, main.world_viewport.world_2d, "the world's own canvas")
	assert_eq(emission.canvas_cull_mask, WorldGlow.LAYER, "holding only what glows")
	assert_true(emission.transparent_bg, "over nothing")
	var added: CanvasLayer = _added_layer(glow)
	assert_not_null(added, "the blurred picture is added on a layer of its own")
	if added == null:
		return
	assert_same(added.get_viewport(), main.world_viewport, "over the world, in its viewport")
	assert_same(main.hud_layer.custom_viewport, main.world_viewport, "where the HUD draws too")
	assert_lt(added.layer, main.hud_layer.layer, "under the HUD's layer")
	assert_ne(
		main.ui.get_viewport(), main.world_viewport, "the UI layer is over the world's picture"
	)
	assert_lt(added.layer, main.ui.layer, "and under the UI layer")
	var sprites: Array[Node] = added.find_children("*", "Sprite2D", true, false)
	assert_eq(sprites.size(), 1, "one picture is added")
	if sprites.size() != 1:
		return
	var adding: ShaderMaterial = (sprites[0] as Sprite2D).material as ShaderMaterial
	assert_not_null(adding, "through a shader")
	if adding != null:
		var narrow: float = adding.get_shader_parameter(&"narrow")
		var wide: float = adding.get_shader_parameter(&"wide")
		assert_eq(narrow, WorldGlow.NARROW, "the narrow strength")
		assert_eq(wide, WorldGlow.WIDE, "the wide strength")


# --- R2 ------------------------------------------------------------------------


func test_r2_effects_glow_and_text_tiles_and_old_sprites_do_not() -> void:
	var main: Main = _main()
	var world: World = main.world
	var spark := FxParticle.new()
	spark.kind = &"spark"
	assert_true(world.fx.add(spark, &"combat"), "a spark is made")
	var number := FxText.new()
	number.kind = &"damage"
	number.text = "12"
	assert_true(world.fx.add(number, &"combat"), "a damage number is made")
	var bolt: Bolt = Bolt.launch(Vector2(100, 100), Vector2(200, 100), 0.5, 0.0, false, KNIGHT)
	world.effects_layer.add_child(bolt)
	assert_true(_in_glow(spark), "a spark glows")
	assert_true(_in_glow(bolt), "a bolt glows")
	assert_false(_in_glow(number), "a damage number does not")

	var tiles: Array[Node] = world.labyrinth_view.find_children("*", "TileMapLayer", true, false)
	assert_false(tiles.is_empty(), "the labyrinth has tile layers")
	for layer: Node in tiles:
		assert_false(_in_glow(layer as CanvasItem), "a tile layer does not glow")
	assert_false(_in_glow(world.side_props), "nor the side paths' props")
	assert_false(_in_glow(world.quest_props), "nor the quests' props")
	assert_false(_in_glow(world.camp), "nor the camp")
	var darkness: Node = world.ambience.find_child("Darkness", true, false)
	assert_not_null(darkness, "the ambience has its darkness")
	if darkness != null:
		assert_false(_in_glow(darkness as CanvasItem), "the darkness does not glow")
		var lamps: Node = darkness.find_child("LampGlow", true, false)
		assert_not_null(lamps, "the darkness adds the lamps' light back")
		if lamps != null:
			assert_false(_in_glow(lamps as CanvasItem), "which does not glow")
	var blocker: Node2D = _veil_in_picture(world)
	assert_not_null(blocker, "the veil is in the glow picture, as a blocker")
	if blocker != null:
		assert_eq(blocker.visibility_layer, WorldGlow.LAYER, "on the glow's layer alone")
		var drawn_by_world: int = main.world_viewport.canvas_cull_mask & WorldGlow.LAYER
		assert_eq(drawn_by_world, 0, "which the world's viewport does not draw: no veil twice")

	var old: CharacterSprite = _old_sprite(world)
	assert_false(old.is_deepglow(), "a skeleton is a master-palette sheet")
	for part: Node in old.find_children("*", "Sprite2D", true, false):
		assert_false(_in_glow(part as CanvasItem), "and does not glow: %s" % part.name)
	var figure: CharacterSprite = _figure(world)
	assert_true(figure.is_deepglow(), "the made-up figure's sheet is a Deepglow sheet")
	var parts: Array[Node] = figure.find_children("*", "Sprite2D", true, false)
	assert_eq(parts.size(), 4, "it has the knight's four parts")
	for part: Node in parts:
		assert_true(_in_glow(part as CanvasItem), "and glows: %s" % part.name)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_deepglow_character_is_over_the_darkness_under_the_veil() -> void:
	var main: Main = _main()
	var world: World = main.world
	assert_gt(World.DEEPGLOW_Z, Ambience.DARKNESS_Z, "over the darkness")
	assert_gt(World.DEEPGLOW_Z, AmbienceLevel.GLOW_Z, "and the lamps' glow")
	assert_lt(World.DEEPGLOW_Z, AmbienceDarkness.VEIL_Z, "under the veil")
	var figure: CharacterSprite = _figure(world)
	assert_eq(_absolute_z(figure), World.DEEPGLOW_Z, "a Deepglow character is drawn there")
	for part: Node in figure.find_children("*", "Sprite2D", true, false):
		assert_eq(_absolute_z(part as CanvasItem), World.DEEPGLOW_Z, "every part of it")
	var old: CharacterSprite = _old_sprite(world)
	assert_eq(old.z_index, 0, "a master-palette skeleton is where it was")
	assert_true(old.z_as_relative, "relative to the characters")
	assert_lt(_absolute_z(old), Ambience.DARKNESS_Z, "under the darkness")

	# In an unseen room, the veil is over the figure in the glow picture too.
	var view: Rect2 = main.world_viewport.canvas_transform.affine_inverse() * Rect2(0, 0, 640, 360)
	var hidden: Vector2 = Vector2.INF
	for y: int in range(int(view.position.y) + 8, int(view.end.y) - 8, 8):
		for x: int in range(int(view.position.x) + 8, int(view.end.x) - 8, 8):
			if hidden == Vector2.INF and world.ambience.hides(Vector2(x, y)):
				hidden = Vector2(x, y)
	assert_ne(hidden, Vector2.INF, "the view holds a place the party has not seen")
	if hidden == Vector2.INF:
		return
	figure.position = hidden
	await wait_process_frames(2)
	var blocker: Node2D = _veil_in_picture(world)
	assert_not_null(blocker, "the veil is in the glow picture")
	if blocker == null:
		return
	assert_true(blocker.visible, "showing while the veil shows")
	assert_true(_in_glow(blocker), "drawn there")
	assert_gt(_absolute_z(blocker), _absolute_z(figure), "over the hidden figure")
	assert_lt(_absolute_z(blocker), World.EFFECTS_Z, "under the effects")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_glow_follows_the_camera() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	await wait_process_frames(2)
	var glow: WorldGlow = main.world.glow
	assert_not_null(glow, "the world has a glow")
	if glow == null or glow.emission_viewport() == null:
		return
	var emission: SubViewport = glow.emission_viewport()
	var camera: WorldCamera = main.world.camera
	var moved: int = 0
	for i: int in 8:
		var before: Transform2D = main.world_viewport.canvas_transform
		var jump: Vector2 = Vector2(48, 24) if i % 2 == 0 else Vector2(-48, -24)
		camera.snap_to(camera.position + jump)
		await get_tree().process_frame
		var shown: Transform2D = main.world_viewport.canvas_transform
		if shown != before:
			moved += 1
		assert_eq(emission.canvas_transform, shown, "frame %d: the glow is where the world is" % i)
	assert_gt(moved, 4, "the camera moved")


# --- R5 ------------------------------------------------------------------------


func test_r5_nothing_is_left_glowing() -> void:
	var main: Main = _main()
	var world: World = main.world
	var glowing_seen: bool = false
	var fought: bool = false
	var frames: int = 0
	while frames < LIMIT_TICKS_5_MIN:
		frames += 1
		main.simulation.step()
		world.sync(1.0 / Simulation.TICKS_PER_SECOND)
		main.effects.advance(1.0 / Simulation.TICKS_PER_SECOND)
		for child: Node in world.effects_layer.get_children():
			if _in_glow(child as CanvasItem):
				glowing_seen = true
		var fighting: bool = main.simulation.expedition.state == Expedition.State.FIGHTING
		fought = fought or fighting
		if fought and not fighting:
			break
	assert_true(fought, "a fight was fought")
	assert_true(glowing_seen, "and its effects glowed")
	var quiet: float = 0.0
	while quiet < QUIET_SECONDS:
		world.sync(STEP)
		main.effects.advance(STEP)
		quiet += STEP
	await wait_physics_frames(2)
	for child: Node in world.effects_layer.get_children():
		assert_false(_in_glow(child as CanvasItem), "left glowing: %s" % child.name)
	assert_eq(world.effects_layer.get_child_count(), 0, "the effects layer is empty")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_showcase_has_a_glow_moment() -> void:
	assert_has(Showcase.names(), &"glow", "the showcase has a glow moment")
	var showcase: Showcase = (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var world: World = showcase.main.world
	showcase.skip_to(&"glow")
	var together: int = 0
	while showcase.moment() == &"glow" and showcase.elapsed < 60.0:
		showcase.advance(STEP)
		var figures: Array[CharacterSprite] = _deepglow_characters(world)
		assert_lt(figures.size(), 2, "one made-up figure at most")
		var knight: CharacterSprite = world.character(KNIGHT)
		if figures.size() == 1 and knight != null and knight.visible and figures[0].visible:
			if figures[0].position.distance_to(knight.position) <= 2.0 * LabyrinthView.TILE:
				together += 1
	var seen: bool = showcase.evidence.get(&"glow", false)
	assert_true(seen, "a spell landed while they stood there")
	assert_gt(together, 30, "the made-up figure stood beside the knight")
	showcase.advance(STEP)
	assert_eq(_deepglow_characters(world).size(), 0, "and is gone once the moment is over")
