class_name WorldGlow
extends Node
## The picture of what glows, blurred and added over the world.
##
## [method emission_viewport] draws the world's own canvas a second time, through the same camera,
## but culls it to [constant LAYER]: it holds only what is on that layer, every effect on
## [member World.effects_layer] but its text ([FxText]), and every Deepglow character
## ([method SpriteLook.is_deepglow]). A canvas item is drawn there only when it and every
## canvas item above it are on the layer, so the [World], its Characters and its effects layer
## are on both layers, and what must not glow stays on layer 1 alone.
##
## The veil blocks the glow of what it hides. The veil itself hangs under the darkness, which must
## stay out of the picture, so a stand-in of it is drawn there instead: a node of the [World] on
## [constant LAYER] alone (which the world's viewport does not draw), at the veil's z (over a
## Deepglow character, under the effects), with the veil's own material over the view. It draws
## black where the veil does, so it adds no light, and a hidden character has no halo.
##
## That picture is blurred narrow (about 2 world pixels) and wide (about 9, at a quarter of the
## size) in four passes, one SubViewport each, and the two blurs are added over the world by a
## sprite on a canvas layer of the world's viewport ([constant ADD_LAYER]): under the HUD's layer,
## which draws there too, and under the UI layer, which is over the world's viewport.
##
## All in the same frame: a viewport is drawn after the viewports inside it, so each pass is the
## parent of the one it reads and the glow is inside the world's viewport. The picture's canvas
## transform is the world viewport's, copied once the world has moved its camera.
##
## It hears no event and keeps nothing but its nodes: a catch-up has nothing here to clear.

## The canvas visibility layer of what glows.
const LAYER: int = 2
## The strengths the narrow and the wide blur are added with.
const NARROW: float = 0.9
const WIDE: float = 1.0
## The light added to a pixel, by its brightest channel: as it is up to [constant KNEE], then less
## and less of it, never as much as [constant LIMIT]. One thing's glow stays under the knee; many
## at one place would add up to white and hide the figures in it.
const KNEE: float = 0.4
const LIMIT: float = 0.62
## The world's viewport's size, and the wide blur's, in pixels.
const SIZE: Vector2i = Vector2i(640, 360)
const WIDE_SIZE: Vector2i = SIZE / 4
## Each blur's sigma, in world pixels.
const NARROW_SIGMA: float = 2.0
const WIDE_SIGMA: float = 9.0
## The canvas layer the glow is added on, in the world's viewport: over the world (layer 0), under
## the HUD's.
const ADD_LAYER: int = 1
## After the [World] (1) and its ambience (2), so the camera has moved this frame.
const FOLLOW_PRIORITY: int = 10
## How far past the view's edges the veil's stand-in reaches, in pixels.
const BLOCK_MARGIN: float = 32.0
const BLUR: Shader = preload("res://game/world/glow_blur.gdshader")
const ADD: Shader = preload("res://game/world/glow_add.gdshader")

var _world: World
var _world_viewport: SubViewport
var _emission: SubViewport
## The veil, and its stand-in in the picture with the part of the world it covers.
var _veil: Node2D
var _blocker: Node2D
var _cover: Rect2


## Builds the glow of [param world], which is drawn in [param world_viewport]; this node is to be
## inside that viewport already.
func setup(world: World, world_viewport: SubViewport) -> void:
	_world = world
	_world_viewport = world_viewport
	process_priority = FOLLOW_PRIORITY
	world.visibility_layer |= LAYER
	(world.get_node("Characters") as CanvasItem).visibility_layer |= LAYER
	world.effects_layer.visibility_layer |= LAYER
	world.effects_layer.child_entered_tree.connect(_on_effect_added)
	for effect: Node in world.effects_layer.get_children():
		_on_effect_added(effect)
	world_viewport.canvas_cull_mask &= ~LAYER  # what is on this layer alone is for the picture
	_veil = world.ambience.find_child("Veil", true, false) as Node2D
	if _veil != null:
		_blocker = Node2D.new()
		_blocker.name = "GlowVeil"
		_blocker.z_index = AmbienceDarkness.VEIL_Z
		_blocker.z_as_relative = false
		_blocker.visibility_layer = LAYER
		_blocker.material = _veil.material
		_blocker.draw.connect(_draw_blocker)
		world.add_child(_blocker)

	var wide_v: SubViewport = _pass("WideV", WIDE_SIZE, self)
	var wide_h: SubViewport = _pass("WideH", WIDE_SIZE, wide_v)
	var narrow_v: SubViewport = _pass("NarrowV", SIZE, wide_h)
	var narrow_h: SubViewport = _pass("NarrowH", SIZE, narrow_v)
	_emission = SubViewport.new()
	_emission.name = "Emission"
	_emission.size = SIZE
	_emission.world_2d = world_viewport.world_2d
	_emission.canvas_cull_mask = LAYER
	_emission.transparent_bg = true
	_emission.disable_3d = true
	_emission.snap_2d_transforms_to_pixel = world_viewport.snap_2d_transforms_to_pixel
	_emission.snap_2d_vertices_to_pixel = world_viewport.snap_2d_vertices_to_pixel
	_emission.canvas_item_default_texture_filter = world_viewport.canvas_item_default_texture_filter
	_emission.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	narrow_h.add_child(_emission)
	_blur(narrow_h, _emission.get_texture(), SIZE, Vector2.RIGHT, NARROW_SIGMA, true)
	_blur(narrow_v, narrow_h.get_texture(), SIZE, Vector2.DOWN, NARROW_SIGMA, false)
	_blur(wide_h, narrow_v.get_texture(), SIZE, Vector2.RIGHT, WIDE_SIGMA, false)
	var wide_texels: float = WIDE_SIGMA * float(WIDE_SIZE.y) / float(SIZE.y)
	_blur(wide_v, wide_h.get_texture(), WIDE_SIZE, Vector2.DOWN, wide_texels, false)

	var layer := CanvasLayer.new()
	layer.name = "GlowAdded"
	layer.layer = ADD_LAYER
	add_child(layer)
	var picture := Sprite2D.new()
	picture.name = "Glow"
	picture.texture = narrow_v.get_texture()
	picture.centered = false
	var adding := ShaderMaterial.new()
	adding.shader = ADD
	adding.set_shader_parameter(&"narrow_tex", narrow_v.get_texture())
	adding.set_shader_parameter(&"wide_tex", wide_v.get_texture())
	adding.set_shader_parameter(&"narrow", NARROW)
	adding.set_shader_parameter(&"wide", WIDE)
	adding.set_shader_parameter(&"knee", KNEE)
	adding.set_shader_parameter(&"limit", LIMIT)
	picture.material = adding
	layer.add_child(picture)
	_follow()


## The viewport that draws only what glows, before it is blurred.
func emission_viewport() -> SubViewport:
	return _emission


func _process(_delta: float) -> void:
	_follow()


## Puts the picture of what glows where the world is this frame. The camera hands the world's
## viewport its new transform only as the frame's transforms are flushed, after every
## [code]_process[/code]: it is asked to hand it over now.
func _follow() -> void:
	if _emission == null or _world.camera == null:
		return
	_world.camera.force_update_scroll()
	_emission.canvas_transform = _world_viewport.canvas_transform
	_block()


## Shows the veil's stand-in while the veil shows, over the whole view and a margin. It is drawn
## again only when the part of the world it covers moves.
func _block() -> void:
	if _blocker == null:
		return
	_blocker.visible = _veil.is_visible_in_tree()
	if not _blocker.visible:
		return
	_blocker.global_transform = _veil.global_transform
	var view: Rect2 = (
		_emission.canvas_transform.affine_inverse() * Rect2(Vector2.ZERO, Vector2(SIZE))
	)
	var cover: Rect2 = _blocker.global_transform.affine_inverse() * view.grow(BLOCK_MARGIN)
	if cover != _cover:
		_cover = cover
		_blocker.queue_redraw()


func _draw_blocker() -> void:
	_blocker.draw_rect(_cover, Color.WHITE)


## A new effect glows, unless it is text: numbers, callouts and words keep sharp edges.
func _on_effect_added(effect: Node) -> void:
	if effect is CanvasItem and not effect is FxText:
		(effect as CanvasItem).visibility_layer |= LAYER


## A blur pass of [param size] pixels named [param pass_name], inside [param parent], so it is
## drawn before the parent reads it.
static func _pass(pass_name: String, size: Vector2i, parent: Node) -> SubViewport:
	var made := SubViewport.new()
	made.name = pass_name
	made.size = size
	made.disable_3d = true
	made.transparent_bg = true
	made.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(made)
	return made


## Fills [param into] with [param source] (of [param source_size] pixels) blurred along
## [param direction] by [param sigma] texels of the source, its colour weighed by its alpha when
## [param by_alpha].
static func _blur(
	into: SubViewport,
	source: Texture2D,
	source_size: Vector2i,
	direction: Vector2,
	sigma: float,
	by_alpha: bool
) -> void:
	var sprite := Sprite2D.new()
	sprite.name = "Blur"
	sprite.texture = source
	sprite.centered = false
	sprite.scale = Vector2(into.size) / Vector2(source_size)
	var blurring := ShaderMaterial.new()
	blurring.shader = BLUR
	blurring.set_shader_parameter(&"source", source)
	blurring.set_shader_parameter(&"direction", direction)
	blurring.set_shader_parameter(&"sigma", sigma)
	blurring.set_shader_parameter(&"by_alpha", by_alpha)
	blurring.set_shader_parameter(&"quarter", into.size != source_size)
	sprite.material = blurring
	into.add_child(sprite)
