class_name CampLight
extends ColorRect
## The light of the Camp's scene ([CampScene]): every fire, lamp and glow of the camp, each a pool
## of its colour in the air and on the ground behind what stands there, and an edge of it on the
## side of each black shape that faces it. It is this control, over the backdrop and under
## everything else, and [member rim], the material [method wear] gives what the light falls on.
##
## A light is there only while what gives it is: [method refresh] asks the scene's things. Only
## [method advance] moves anything, and the scene calls it only while the Camp is open: a flame
## flickers in steps, [constant FLICKERS] times a second, and the shaders are told only then or when
## the camp is looked along.

## Names, not words a player reads.
const GLOW: StringName = &"res://game/ui/windows/camp/camp_glow.gdshader"
const RIM: StringName = &"res://game/ui/windows/camp/camp_rim.gdshader"
## The most lights the shaders hold.
const MOST: int = 10
## Flickers a second, and the share of its strength a flame may lose at one.
const FLICKERS: float = 7.0
const LOSS: float = 0.16
## The light of an open fire in the air: deeper than the flame, which would read pink on the dusk.
const FIRE: StringName = &"claypits_flora"
## How far the Beacon's beam reaches at its longest, in sprite pixels, and its strength.
const BEAM_REACH: float = 150.0
const BEAM_STRENGTH: float = 0.55
## The light from the sky on a top edge.
const DUSK: StringName = &"old_crypt_5"
const DUSK_SHARE: float = 0.7


## One light: what gives it, where it is, and how it looks.
class Light:
	## The spot of [CampSpots] it is at, and its place about it in sprite pixels, up is negative.
	var spot: StringName
	var about: Vector2
	var tone: StringName
	## Sprite pixels it reaches in the air, and its strength at its heart.
	var reach: float
	var strength: float
	## True for a flame, which flickers.
	var flame: bool

	func _init(
		at: StringName, off: Vector2, colour: StringName, far: float, strong: float, burns: bool
	) -> void:
		spot = at
		about = off
		tone = colour
		reach = far
		strength = strong
		flame = burns


static var _pools: Dictionary[String, Texture2D] = {}

## What the light falls on wears this.
var rim: ShaderMaterial
## The lights there are now, in the order the shaders are given them.
var lights: Array[Light] = []
## How many times the shaders were told of the lights.
var told: int = 0

var _scene: CampScene
var _glow: ShaderMaterial
var _time: float = 0.0
var _beat: int = -1
var _corner: Vector2 = Vector2.INF
var _seen := ShownValues.new()


func _init() -> void:
	name = "CampLight"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_glow = ShaderMaterial.new()
	_glow.shader = load(String(GLOW)) as Shader
	material = _glow
	rim = ShaderMaterial.new()
	rim.shader = load(String(RIM)) as Shader
	rim.set_shader_parameter(&"zoom", CampScene.SCALE)
	rim.set_shader_parameter(&"sky", UiColours.colour(DUSK) * DUSK_SHARE)


## Call once, before the scene adds anything else.
func setup(scene: CampScene) -> void:
	_scene = scene
	scene.resized.connect(place)


## A material that lights the edges of a picture drawn alone at [param zoom], by the dusk until
## [method shine] gives it a light.
static func still_rim(zoom: int) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(String(RIM)) as Shader
	made.set_shader_parameter(&"alone", true)
	made.set_shader_parameter(&"zoom", float(zoom))
	made.set_shader_parameter(&"sky", UiColours.colour(DUSK) * DUSK_SHARE)
	return made


## Gives [param to], a material of [method still_rim], the light [param light] at [param at], in
## its picture's own pixels.
static func shine(to: ShaderMaterial, light: Light, at: Vector2) -> void:
	var tone: Color = UiColours.colour(light.tone)
	to.set_shader_parameter(&"count", 1)
	to.set_shader_parameter(
		&"lights", PackedVector4Array([Vector4(at.x, at.y, light.reach, light.strength)])
	)
	to.set_shader_parameter(&"tones", PackedVector3Array([Vector3(tone.r, tone.g, tone.b)]))


## The pool of [param light] at [param strength] as a picture, a pixel to a sprite's, dithered as
## the world's light is ([method AmbienceMood.dithered]). Made once for each look of light.
static func pool_of(light: Light, strength: float) -> Texture2D:
	var key: String = "%s %s %s" % [light.tone, light.reach, strength]
	if _pools.has(key):
		return _pools[key]
	var half: int = ceili(light.reach)
	var image: Image = Image.create_empty(half * 2, half * 2, false, Image.FORMAT_RGBA8)
	var tone: Color = UiColours.colour(light.tone)
	for y: int in half * 2:
		for x: int in half * 2:
			var far: float = Vector2(x - half, y - half).length()
			var near: float = AmbienceMood.falloff(far, light.reach) * strength
			image.set_pixel(x, y, Color(tone, AmbienceMood.dithered(near, Vector2i(x, y))))
	_pools[key] = ImageTexture.create_from_image(image)
	return _pools[key]


## Lets the light fall on [param item].
func wear(item: CanvasItem) -> void:
	item.material = rim


## Lights what burns or glows in the camp now; cheap when that did not change.
func refresh() -> void:
	_seen.begin()
	for workshop: CampWorkshop in _scene.workshop_list:
		_seen.see(workshop.is_working())
	for work: CampGreatWork in _scene.great_works:
		_seen.see(work.stage_shown())
	_seen.see(_scene.trader.figure != null)
	if not _seen.changed():
		return
	lights.clear()
	_add(Light.new(&"fire", Vector2(0, -7), FIRE, 84.0, 0.34, true))
	_add(Light.new(&"mouth", Vector2(0, -7), &"mossy_hollow_light", 26.0, 0.14, false))
	for workshop: CampWorkshop in _scene.workshop_list:
		if workshop.is_working():
			_add(workshop.light())
	for work: CampGreatWork in _scene.great_works:
		_add(work.lamp())
	if _scene.trader.figure != null:
		_add(Light.new(CampTrader.SPOT, Vector2(-13, -24), CampTrader.LIGHT, 30.0, 0.24, true))
	_tell()


## Runs the flames on by [param delta] seconds.
func advance(delta: float) -> void:
	_time += delta
	var beat: int = floori(_time * FLICKERS)
	if beat == _beat and global_position == _corner:
		return
	_beat = beat
	_tell()


## Covers the scene, each light at its spot for the pan now.
func place() -> void:
	size = _scene.size
	_tell()


## The strength of light [param index] at flicker [param beat]: a flame's falls by up to
## [constant LOSS], never by the same step twice running.
func strength_at(index: int, beat: int) -> float:
	var light: Light = lights[index]
	if not light.flame:
		return light.strength
	var lost: float = fposmod(beat * 0.618 + index * 0.37, 1.0)
	return light.strength * (1.0 - LOSS * lost)


func _add(light: Light) -> void:
	if light != null and lights.size() < MOST:
		lights.append(light)


## Tells both shaders where the lights are and how strong.
func _tell() -> void:
	if _scene == null or lights.is_empty():
		return
	told += 1
	_corner = global_position
	var places := PackedVector4Array()
	var tones := PackedVector3Array()
	places.resize(MOST)
	tones.resize(MOST)
	for i: int in lights.size():
		var light: Light = lights[i]
		var at: Vector2 = (_scene.place_of(light.spot) / CampScene.SCALE + light.about).floor()
		places[i] = Vector4(at.x, at.y, light.reach, strength_at(i, maxi(_beat, 0)))
		var tone: Color = UiColours.colour(light.tone)
		tones[i] = Vector3(tone.r, tone.g, tone.b)
	for told_to: ShaderMaterial in [_glow, rim]:
		told_to.set_shader_parameter(&"count", lights.size())
		told_to.set_shader_parameter(&"lights", places)
		told_to.set_shader_parameter(&"tones", tones)
	_glow.set_shader_parameter(&"room", size / CampScene.SCALE)
	_glow.set_shader_parameter(&"ground", _scene.place_of(&"fire").y / CampScene.SCALE)
	rim.set_shader_parameter(&"origin", _corner)
	_tell_beam()


## Tells the glow where the Beacon's beam lies: it turns about the lamp, so it is seen to stretch
## to one side, draw in and stretch to the other.
func _tell_beam() -> void:
	var turn: float = _scene.beacon.beam_turn()
	var from: Vector2 = _scene.place_of(CampBeacon.BEACON) / CampScene.SCALE + CampBeacon.LAMP
	var beam := Vector4(from.x, from.y, BEAM_REACH * turn, BEAM_STRENGTH if turn != 0.0 else 0.0)
	_glow.set_shader_parameter(&"beam", beam)
	var tone: Color = UiColours.colour(_scene.beacon.light)
	_glow.set_shader_parameter(&"beam_tone", Vector3(tone.r, tone.g, tone.b))
