class_name AmbienceDarkness
extends Node2D
## The darkness over the labyrinth: one rectangle covering the view, drawn over
## the world and the characters, that multiplies everything under it by the light at each pixel
## (darkness.gdshader). Its child LampGlow covers the same rectangle just after it and adds a
## share of the lamps' light back (glow.gdshader), so a back wall near a torch takes its glow.
## It is handed the lights in view each frame; it chooses and sorts them again, and redraws, only
## when the view or the lights' places change, and otherwise only passes on their flicker.
## Its child Veil covers the same rectangle over the glow and everything that shines there, and
## blacks out what the party has not seen (veil.gdshader, [method set_seen]).

const DARKNESS: Shader = preload("res://game/ambience/darkness.gdshader")
const GLOW: Shader = preload("res://game/ambience/glow.gdshader")
const VEIL: Shader = preload("res://game/ambience/veil.gdshader")
## Where the veil is drawn: over each level's glow. What shows in the black (eyes, glints) is
## drawn at [constant HINTS_Z], over it and under the effects.
const VEIL_Z: int = 103
const HINTS_Z: int = 104
## The most lights the shaders take at once (MAX_LIGHTS in light.gdshaderinc); the nearest to the
## middle of the view win.
const MAX_LIGHTS: int = 32
## How much of the lamps' light the glow adds back.
const GLOW_STRENGTH: float = 0.2
## How far past the view's edges the rectangle reaches, in pixels, so a camera shake shows none
## of its edge.
const MARGIN: float = 32.0

## The lights handed over last (the caller's own list), and how many times a redraw was asked
## for, for tests.
var handed: Array[AmbienceLight] = []
var redraws: int = 0
## The map of seen places the veil reads, or null while nothing is hidden.
var seen: Texture2D

var _view_rect: Rect2
## The lights handed over last, and each one's place, reach and core then (x, y, radius, core).
var _given: Array[AmbienceLight] = []
## The glow of each stratum between two places ([method set_between]), kept to be filled again.
var _blend: Array[Vector4] = []
var _places: PackedVector4Array = []
## The lights the shaders take now, and their shapes and colours as the shaders read them.
var _near: Array[AmbienceLight] = []
var _shapes: Array[Vector4] = []
var _colors: Array[Vector4] = []
var _darkness := ShaderMaterial.new()
var _glow := ShaderMaterial.new()
var _glow_node := Node2D.new()
var _veil := ShaderMaterial.new()
var _veil_node := Node2D.new()


func _init() -> void:
	name = "Darkness"
	_shapes.resize(MAX_LIGHTS)
	_colors.resize(MAX_LIGHTS)
	_darkness.shader = DARKNESS
	material = _darkness
	_glow.shader = GLOW
	_glow_node.name = "LampGlow"
	_glow_node.material = _glow
	_glow_node.draw.connect(_draw_glow)
	add_child(_glow_node)
	_veil.shader = VEIL
	_veil.set_shader_parameter(&"steps", float(AmbienceMood.STEPS))
	_veil.set_shader_parameter(&"levels", float(AmbienceMood.LEVELS))
	_veil.set_shader_parameter(&"tile_size", float(LabyrinthView.TILE))
	_veil_node.name = "Veil"
	_veil_node.material = _veil
	_veil_node.z_index = VEIL_Z
	_veil_node.z_as_relative = false
	_veil_node.visible = false
	_veil_node.draw.connect(_draw_veil)
	add_child(_veil_node)
	var ambient: Array[Vector4] = []
	for stratum: int in LabyrinthTiles.STRATA.size():
		var color: Color = AmbienceMood.ambient_color(
			stratum * LabyrinthTiles.LEVELS_PER_STRATUM + 1
		)
		ambient.append(Vector4(color.r, color.g, color.b, 1.0))
	_darkness.set_shader_parameter(&"ambient", ambient)
	_set_both(&"level_pixels", AmbienceMood.LEVEL_PIXELS)
	_set_both(&"levels_per_stratum", float(LabyrinthTiles.LEVELS_PER_STRATUM))
	var lifts := PackedFloat32Array(AmbienceMood.EARTH_LIFT)
	_darkness.set_shader_parameter(&"earth_lift", lifts)
	var tints: Array[Vector4] = []
	for stratum: int in LabyrinthTiles.STRATA.size():
		var tint: Color = AmbienceMood.band_glow(stratum)
		tints.append(Vector4(tint.r, tint.g, tint.b, 1.0))
	_glow.set_shader_parameter(&"glow_tint", tints)
	var depths: Array[float] = AmbienceMood.DAYLIGHT_DEPTHS
	var levels: Array[float] = AmbienceMood.DAYLIGHT_LEVELS
	_darkness.set_shader_parameter(&"daylight_depths", Vector3(depths[0], depths[1], depths[2]))
	_darkness.set_shader_parameter(&"daylight_levels", Vector3(levels[0], levels[1], levels[2]))
	_glow.set_shader_parameter(&"strength", GLOW_STRENGTH)
	_set_both(&"levels", float(AmbienceMood.LEVELS))
	_set_both(&"earth_exposure", AmbienceMood.EARTH_EXPOSURE)
	_set_both(&"tile_size", float(LabyrinthView.TILE))


## Tells the shaders how much light reaches each tile: [param map] holds one pixel per tile,
## starting at world tile row [param top_row].
func set_exposure(map: Texture2D, top_row: int) -> void:
	_set_both(&"exposure", map)
	_set_both(&"exposure_origin", Vector2(0, top_row))
	_set_both(&"exposure_size", Vector2(map.get_size()))


## Lights the world as stage [param look]: its stratum everywhere, its ambient light,
## and no sky or daylight; or, with null, by depth under a sky.
func set_zone(look: ZoneLook) -> void:
	_set_both(&"zone_band", look.band if look != null else -1)
	_set_both(&"sky_line", -1.0e9 if look != null else 0.0)
	_darkness.set_shader_parameter(&"ambient_scale", look.dim() if look != null else 1.0)
	var levels: Array[float] = AmbienceMood.DAYLIGHT_LEVELS
	var sun: Vector3 = Vector3(levels[0], levels[1], levels[2]) if look == null else Vector3.ZERO
	_darkness.set_shader_parameter(&"daylight_levels", sun)


## Lights the world as a place between two: [param from]'s, [param share] of the way (0 to 1) to
## [param to]'s. Every tile takes the one blend, whatever its stratum.
func set_between(from: ZoneLook, to: ZoneLook, share: float) -> void:
	_darkness.set_shader_parameter(&"ambient_scale", lerpf(from.dim(), to.dim(), share))
	var blend: Color = AmbienceMood.band_glow(from.band).lerp(
		AmbienceMood.band_glow(to.band), share
	)
	_blend.resize(LabyrinthTiles.STRATA.size())
	_blend.fill(Vector4(blend.r, blend.g, blend.b, 1.0))
	_glow.set_shader_parameter(&"glow_tint", _blend)


## Blacks out what the party has not seen: [param map] holds one pixel per tile, how near that
## tile is to something seen, starting at world tile [param origin]. Null: nothing is hidden.
func set_seen(map: Texture2D, origin: Vector2i) -> void:
	seen = map
	_veil_node.visible = map != null
	if map != null:
		_veil.set_shader_parameter(&"seen", map)
		_veil.set_shader_parameter(&"seen_origin", Vector2(origin))
		_veil.set_shader_parameter(&"seen_size", Vector2(map.get_size()))


## Covers [param view_rect] (world pixels) and lights it with those of [param lights] that reach
## into it.
func show_lights(view_rect: Rect2, lights: Array[AmbienceLight]) -> void:
	var cover: Rect2 = view_rect.grow(MARGIN)
	handed = lights
	# Asked first, and always: it remembers the lights, which come and go while the view moves.
	var moved: bool = _moved(lights)
	if moved or cover != _view_rect:
		_view_rect = cover
		redraws += 1
		_choose(view_rect.get_center())
		queue_redraw()
		_glow_node.queue_redraw()
		_veil_node.queue_redraw()
	for i: int in _near.size():
		var light: AmbienceLight = _near[i]
		var c: Color = light.color * light.energy
		_colors[i] = Vector4(c.r, c.g, c.b, 1.0)
	_set_both(&"light_color", _colors)


## True when [param lights] are not those handed over last, or one has moved or changed its
## reach or core; it then remembers them.
func _moved(lights: Array[AmbienceLight]) -> bool:
	var moved: bool = lights.size() != _given.size()
	if moved:
		_given.assign(lights)
		_places.resize(lights.size())
	for i: int in lights.size():
		var light: AmbienceLight = lights[i]
		var place := Vector4(light.position.x, light.position.y, light.radius, light.core)
		if moved or _given[i] != light or _places[i] != place:
			moved = true
			_given[i] = light
			_places[i] = place
	return moved


## Chooses the lights that reach into the view, the nearest to [param centre] if there are too
## many, and hands the shaders their shapes.
func _choose(centre: Vector2) -> void:
	_near.clear()
	for light: AmbienceLight in _given:
		if _view_rect.grow(light.radius).has_point(light.position):
			_near.append(light)
	if _near.size() > MAX_LIGHTS:
		_near.sort_custom(
			func(a: AmbienceLight, b: AmbienceLight) -> bool:
				return (
					a.position.distance_squared_to(centre) < b.position.distance_squared_to(centre)
				)
		)
		_near.resize(MAX_LIGHTS)
	var party := Vector4.ZERO
	for i: int in MAX_LIGHTS:
		var shape := Vector4.ZERO
		_colors[i] = Vector4.ZERO
		if i < _near.size():
			var light: AmbienceLight = _near[i]
			shape = Vector4(light.position.x, light.position.y, light.radius, light.core)
			if light.core > 0.0:
				party = shape
		_shapes[i] = shape
	_veil.set_shader_parameter(&"party", party)
	_set_both(&"light_shape", _shapes)
	_set_both(&"light_count", _near.size())


func _set_both(parameter: StringName, value: Variant) -> void:
	_darkness.set_shader_parameter(parameter, value)
	_glow.set_shader_parameter(parameter, value)


func _draw() -> void:
	draw_rect(_view_rect, Color.WHITE)


func _draw_glow() -> void:
	_glow_node.draw_rect(_view_rect, Color.WHITE)


func _draw_veil() -> void:
	_veil_node.draw_rect(_view_rect, Color.WHITE)
