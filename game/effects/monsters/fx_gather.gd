class_name FxGather
extends FxTelling
## The light gathering on a guardian as it winds its move up: a rim of its area's light round its
## whole figure, one pixel wide and then two, and motes drawn in to its middle, more of them and
## faster as the blow nears. The figure's own parts are drawn a pixel out each way in one flat
## colour behind it, so the rim follows every pose.

## The ways the figure is drawn out to make the rim.
const WAYS: Array[Vector2] = [
	Vector2(-1, 0),
	Vector2(1, 0),
	Vector2(0, -1),
	Vector2(0, 1),
	Vector2(-1, -1),
	Vector2(1, -1),
	Vector2(-1, 1),
	Vector2(1, 1)
]
## From this strength on the rim is two pixels wide.
const WIDE_FROM: float = 0.55
## The rim's opacity as it begins and at the blow.
const RIM_LOW: float = 0.1
const RIM_HIGH: float = 0.95
## The motes: the most of them and how many there are at once at first; how far past the body they
## come from, how flat their ring is, and how many times a second each comes in, at first and at
## the blow.
const MOTES: int = 22
const MOTES_FIRST: int = 5
const FROM: float = 26.0
const FLAT: float = 0.75
const RATE_LOW: float = 0.9
const RATE_HIGH: float = 2.2
## The golden angle, which spreads them round it.
const TURN: float = 2.39996

## How many parts the last draw rimmed, and at what opacity: for tests.
var rimmed: int = 0
var rim_opacity: float = 0.0
## How many motes the last draw drew.
var motes: int = 0

var _sprite: CharacterSprite
var _parts: Array[Sprite2D] = []
var _light: DeepglowTone
var _middle: Vector2 = Vector2.ZERO
var _reach: float = 0.0
var _turned: float = 0.0
## The rim, behind the figure: its own canvas, as it is drawn in a material of one colour.
var _rim: Node2D


func _init() -> void:
	_rim = Node2D.new()
	_rim.name = "Rim"
	_rim.z_index = World.SPILT_Z
	_rim.z_as_relative = false
	_rim.visibility_layer |= WorldGlow.LAYER
	_rim.draw.connect(_draw_rim)
	add_child(_rim)


## Gathers [param light] on [param sprite] over [param seconds].
func gather(sprite: CharacterSprite, light: DeepglowTone, seconds: float) -> void:
	_sprite = sprite
	_light = light
	lead = seconds
	_parts = SpriteBounds.parts_of(sprite)
	var body: Rect2 = SpriteBounds.body_rect(sprite, Vector2.ZERO)
	_middle = body.get_center().round()
	_reach = maxf(body.size.x, body.size.y) / 2.0
	var flat := ShaderMaterial.new()
	flat.shader = CharacterSprite.FLASH_SHADER
	flat.set_shader_parameter(&"tint", light.colour)
	flat.set_shader_parameter(&"tint_share", 1.0)
	_rim.material = flat
	_follow()


## The colour the rim is drawn in.
func rim_colour() -> Color:
	return (_rim.material as ShaderMaterial).get_shader_parameter(&"tint")


func _follow() -> bool:
	if not is_instance_valid(_sprite) or not _sprite.is_inside_tree():
		return false
	position = _sprite.position
	visible = _sprite.visible
	_turned = age * lerpf(RATE_LOW, RATE_HIGH, strength())
	_rim.queue_redraw()
	return true


func _draw_rim() -> void:
	rimmed = 0
	rim_opacity = lerpf(RIM_LOW, RIM_HIGH, strength() * strength())
	if _ending >= 0.0:
		rim_opacity = RIM_HIGH * strength()
	if not is_instance_valid(_sprite):
		return
	var tint := Color(1.0, 1.0, 1.0, rim_opacity)
	var out: float = 2.0 if strength() >= WIDE_FROM else 1.0
	var home: Transform2D = _rim.get_global_transform().affine_inverse()
	for part: Sprite2D in _parts:
		if part.texture == null or not part.visible:
			continue
		rimmed += 1
		var at: Transform2D = home * part.get_global_transform()
		for way: Vector2 in WAYS:
			_rim.draw_set_transform_matrix(at.translated(way * out))
			_rim.draw_texture(part.texture, part.offset, tint)


func _draw() -> void:
	_begin_draw()
	motes = 0
	if _light == null or _ending >= 0.0:
		return
	var many: int = roundi(lerpf(MOTES_FIRST, MOTES, strength()))
	for i: int in many:
		var run: float = fposmod(_turned + i * 0.381966, 1.0)
		var way: Vector2 = Vector2.from_angle(i * TURN)
		var far: float = lerpf(_reach + FROM, _reach * 0.35, run * run)
		var at: Vector2 = _middle + Vector2(way.x, way.y * FLAT) * far
		if at.y > -1.0:
			at.y = -1.0  # none comes up through the floor
		var size: float = 2.0 if i % 3 == 0 or run > 0.7 else 1.0
		_block(at, Vector2(size, size), _light.hot if run > 0.6 else _light.colour)
		var tail: Vector2 = at + Vector2(way.x, way.y * FLAT) * (2.0 + 4.0 * run)
		if tail.y < 0.0:
			_block(tail, Vector2.ONE, _light.dim)
		motes += 1
