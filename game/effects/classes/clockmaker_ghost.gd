class_name ClockmakerGhost
extends FxNode
## A fighter's own figure once more, in the Clockmaker's light: its parts as they stood in a moment
## ([ClockmakerPose]), behind every figure. Its lines are lit and its black is left out; one that is
## [member whole] has its black as well, one that is [member bright] is in the hot colour and one
## that is [member faint] in the dim one. It pales and goes pixel by pixel, never see-through.
##
## It stands with its fighter ([member of]) and changes from its first pose to its second as it
## strikes ([method strike]), going [member reach] pixels the way it faces; or it is led from place
## to place ([method lead]). It ages in game time. One that waits on an act ([member act]) goes with
## it, until it has struck.

## The pool's budget it is held under.
const BUDGET: StringName = &"clockmaker_ghost"
## Each part is drawn by this, told by the colour it is drawn in: how many of the pixels are kept
## (red), whether the black is (green), whether it is hot (blue) and whether it is dim (alpha 0).
## Which are kept goes by where a pixel is in the world, so a ghost that thins does not swim.
const SHADER: String = """
shader_type canvas_item;
uniform vec3 line : source_color = vec3(1.0);
uniform vec3 hot : source_color = vec3(1.0);
uniform vec3 dim : source_color = vec3(1.0);
uniform vec3 body : source_color = vec3(0.0);
const float LIT = 0.24;
const float ORDER[16] = {
	0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0
};
varying vec2 spot;
varying vec4 told;
void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	told = COLOR;
}
void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	bool lit = max(drawn.r, max(drawn.g, drawn.b)) > LIT;
	ivec2 cell = ivec2(mod(floor(spot), 4.0));
	bool kept = ORDER[cell.y * 4 + cell.x] < told.r * 16.0 - 0.01;
	bool shown = drawn.a > 0.5 && kept && (lit || told.g > 0.5);
	vec3 light = told.a < 0.5 ? dim : mix(line, hot, told.b);
	COLOR = shown ? vec4(lit ? light : body, 1.0) : vec4(0.0);
}
"""
## Game seconds a ghost that has struck stands as it struck, and then takes to go.
const HOLDS: float = 0.12
const GOES: float = 0.3
## How far it draws back before its blow, in pixels, and the game seconds that takes.
const BACK: float = 3.0
const DRAWS: float = 0.2

## Turns a pose round about its feet, as a sprite's own mirror does.
const MIRRORED := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0))

static var _shader: Shader

## Whose figure it is, the way it faces (1 right, -1 left) and the way its poses do.
var of: int = -1
var facing: float = 1.0
var posed: float = 1.0
var whole: bool = false
var bright: bool = false
var faint: bool = false
## The share of its pixels it has at most.
var share: float = 1.0
## Pixels from its fighter's feet, and how far it goes as it strikes.
var aside: Vector2 = Vector2.ZERO
var reach: float = 0.0
## How it stood drawn back and as it struck.
var first := ClockmakerPose.new()
var second := ClockmakerPose.new()
## The act it waits on, or null, and which of that act's blows it is there for.
var act: ClassDrawer.Act = null
var beat: int = 0
var age: float = 0.0
## Its age as it struck, or -1.
var struck_at: float = -1.0

var _world: World
var _drawer: ClassDrawer
var _feet: Vector2 = Vector2.ZERO
## The places it is led through, each with the age it is there at (z); none for one that stands.
var _way := PackedVector3Array()
var _ends: float = INF


## A material that draws ghosts; its colours are given by [method dress].
static func material_of() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var made := ShaderMaterial.new()
	made.shader = _shader
	return made


## Gives [param worn_by] the colours of [param worn].
static func dress(worn_by: ShaderMaterial, worn: DeepglowTone) -> void:
	worn_by.set_shader_parameter(&"line", worn.colour)
	worn_by.set_shader_parameter(&"hot", worn.hot)
	worn_by.set_shader_parameter(&"dim", worn.dim)
	worn_by.set_shader_parameter(&"body", worn.dim.darkened(0.55))


## A ghost of fighter [param id] of [param by]'s world, drawn by [param made_of], not yet in the
## pool.
static func make(by: ClassDrawer, id: int, made_of: ShaderMaterial) -> ClockmakerGhost:
	var ghost := ClockmakerGhost.new()
	ghost.name = "ClockmakerGhost"
	ghost.of = id
	ghost._drawer = by
	ghost._world = by.world()
	ghost.material = made_of
	ghost.z_index = World.SPILT_Z
	ghost.z_as_relative = false
	ghost._stand()
	return ghost


## It goes by itself [param seconds] of game time from now, if it did not before then, thinner and
## thinner at the end.
func goes_in(seconds: float) -> void:
	_ends = minf(_ends, age + seconds)


## It is an after-image: in the dim colour, and out of the picture of what glows ([WorldGlow]), so
## that a row of them does not lie over what they hang behind. Call once it is in the pool.
func pale() -> void:
	faint = true
	visibility_layer &= ~WorldGlow.LAYER


## Leads it through [param way]: places in the world, each with the game seconds from now it is
## there at.
func lead(way: PackedVector3Array) -> void:
	_way = way
	_stand()


## It strikes now.
func strike() -> void:
	if struck_at < 0.0:
		struck_at = age
		act = null
		goes_in(HOLDS + GOES)


## Where its feet are.
func feet() -> Vector2:
	return _feet


func advance(delta: float) -> bool:
	age += delta * GamePace.RATE
	if age >= _ends or (act != null and not _drawer._acts.has(act)):
		return false
	_stand()
	queue_redraw()
	return true


func _stand() -> void:
	if not _way.is_empty():
		_feet = _led()
	elif struck_at < 0.0:
		var sprite: CharacterSprite = _world.character(of)
		if sprite != null:
			_feet = sprite.position + aside


## Its place on its way at its age: eased from each place to the next.
func _led() -> Vector2:
	var at: Vector3 = _way[0]
	for next: Vector3 in _way:
		if next.z > age:
			var gone: float = smoothstep(at.z, next.z, age)
			return Vector2(at.x, at.y).lerp(Vector2(next.x, next.y), gone)
		at = next
	return Vector2(at.x, at.y)


## How far from its feet it is drawn, the way it faces: drawn back, then struck out.
func _out() -> float:
	if struck_at < 0.0:
		return -BACK * clampf(age / DRAWS, 0.0, 1.0) if act != null else 0.0
	return reach * DrawerMath.ease_out((age - struck_at) / HOLDS)


func _draw() -> void:
	var kept: float = share
	if _ends < INF:
		kept *= clampf((_ends - age) / GOES, 0.0, 1.0)
	var pose: ClockmakerPose = first if struck_at < 0.0 else second
	var told := Color(kept, 1.0 if whole else 0.0, 1.0 if bright else 0.0, 0.0 if faint else 1.0)
	var at := Transform2D(0.0, (_feet + Vector2(_out() * facing, 0.0)).round())
	if facing != posed:
		at = at * MIRRORED
	for i: int in pose.count:
		draw_set_transform_matrix(at * pose.places[i])
		draw_texture(pose.pictures[i], pose.offsets[i], told)
