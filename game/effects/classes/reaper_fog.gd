class_name ReaperFog
extends Node2D
## The mist that rolls over whoever the Reaper comes for: a bank of it along the floor, of the same
## make as the one at its own feet ([ReaperCompanion]) but as wide and as high as a look has it, and
## always moving. Lit lines shine through it (it is not in the picture of what glows, [WorldGlow]),
## and what its drawer paints lies over it.
##
## It is lent for a frame, as a figure is ([SpriteLoans]): a look asks for it in every frame in
## which it lies there ([method lie]), and in the first in which none does it is gone.

## The bank, worked out per pixel: thick at the floor, thinner toward its top and its two ends, and
## kept or left out by the world's ordered dither, never see-through. A lower one that drifts the
## faster lies before it.
const SHADER: String = """
shader_type canvas_item;
// The world's columns it reaches from and to, and those it stays between; the row the feet are on.
uniform vec2 span = vec2(0.0);
uniform vec2 walls = vec2(0.0);
uniform float feet = 0.0;
// How high it stands, how thick it is (0 for none) and its own seconds.
uniform float high = 1.0;
uniform float thick = 0.0;
uniform float clock = 0.0;
uniform vec3 colour : source_color = vec3(1.0);
const vec2 LIT = vec2(0.32, 0.38);
const vec2 FRONT = vec2(0.5, 0.8);
const float FRONT_PACE = 1.3;
const float FRONT_FROM = 40.0;
const int HASH_SHIFT = 1048576;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash2(float x, float y) {
	uint n = uint(int(x) + HASH_SHIFT) * 374761393u + uint(int(y) + HASH_SHIFT) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	n = n ^ (n >> 16u);
	return float(n >> 8u) / 16777216.0;
}

float vnoise(vec2 at) {
	vec2 whole = floor(at);
	vec2 part = at - whole;
	part = part * part * (3.0 - 2.0 * part);
	float low = mix(hash2(whole.x, whole.y), hash2(whole.x + 1.0, whole.y), part.x);
	float top = mix(hash2(whole.x, whole.y + 1.0), hash2(whole.x + 1.0, whole.y + 1.0), part.x);
	return mix(low, top, part.y);
}

float dither(vec2 p) {
	int y = int(p.y) & 3;
	int across = (int(p.x) & 3) ^ y;
	int sixteenths = ((across & 1) << 3) | ((y & 1) << 2) | (across & 2) | (y >> 1);
	return (float(sixteenths) + 0.5) / 16.0;
}

// How thick a bank `tall` rows high is `up` rows over the feet's, in column `x`; 0 for nothing.
float bank(float x, float up, float tall, float much, float t) {
	float half_way = max((span.y - span.x) * 0.5, 1.0);
	float ends = 1.0 - pow(abs(x - span.x - half_way) / half_way, 2.4);
	float top = tall * (0.42 + 0.75 * vnoise(vec2(x * 0.07 - t * 0.5, 31.0 + t * 0.2)));
	if (ends <= 0.0 || up < 0.0 || up >= top) {
		return 0.0;
	}
	float n = 0.8 * vnoise(vec2(x * 0.09 - t * 0.6, up * 0.26 + t * 0.14))
			+ 0.4 * vnoise(vec2(x * 0.23 + t * 0.35, up * 0.42 + 9.0));
	float here = n * ends * much * (1.0 - up / top);
	return here < 0.12 + 0.34 * dither(vec2(x, up)) ? 0.0 : here;
}

void fragment() {
	vec2 p = floor(spot);
	float up = feet - p.y;
	float here = bank(p.x, up, high * FRONT.x, thick * FRONT.y, clock * FRONT_PACE + FRONT_FROM);
	here = here > 0.0 ? here : bank(p.x, up, high, thick, clock);
	bool inside = p.x >= walls.x && p.x < walls.y;
	COLOR = vec4(colour * (LIT.x + LIT.y * here), here > 0.0 && inside ? 1.0 : 0.0);
}
"""
## The most of its height that the bank's top gets to: the quad is as high.
const TOP: float = 1.2

static var _shader: Shader

## The world's columns it lies between, how high it stands and how thick it is, as last asked.
var span: Vector2 = Vector2.ZERO
var high: float = 0.0
var thick: float = 0.0

var _drawer: ReaperDrawer
var _made_of: ShaderMaterial
var _clock: float = 0.0
var _asked: bool = false


## Call once, as [param by] is set up: it lies under what that paints, over the figures.
func lie_under(by: ReaperDrawer) -> void:
	_drawer = by
	name = "Fog"
	show_behind_parent = true
	visible = false
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_made_of = ShaderMaterial.new()
	_made_of.shader = _shader
	material = _made_of


## It is of the mist that a hero in [param worn] stands in.
func dye(worn: DeepglowTone) -> void:
	_made_of.set_shader_parameter(&"colour", ReaperCompanion.mist_of(worn))


## It lies on the fight's floor from column [param from] to [param to] of the world in this frame,
## [param tall] pixels high, [param much] as thick as it gets (0 to 1).
func lie(from: float, to: float, tall: float, much: float) -> void:
	_asked = true
	span = Vector2(minf(from, to), maxf(from, to))
	high = tall
	thick = much
	var feet: float = _drawer.floor_row() - 1.0
	var size := Vector2(span.y - span.x, ceilf(tall * TOP) + 1.0)
	transform = Transform2D(0.0, size, 0.0, Vector2(span.x, feet + 1.0 - size.y))
	_made_of.set_shader_parameter(&"span", span)
	_made_of.set_shader_parameter(&"feet", feet)
	_made_of.set_shader_parameter(&"high", tall)
	_made_of.set_shader_parameter(&"thick", much)
	_made_of.set_shader_parameter(&"clock", _clock)
	var room: LabyrinthChamber = _drawer.world().simulation.expedition.chamber()
	if room != null:  # none in the tunnel that a party which has won walks on into
		var walls := Vector2(room.rect.position.x, room.rect.end.x) * World.TILE
		_made_of.set_shader_parameter(&"walls", walls)
	visible = true


## [param delta] game seconds have gone by, and the frame is over: what nobody asked for is gone.
func end_frame(delta: float) -> void:
	_clock += delta
	if not _asked and visible:
		visible = false
		thick = 0.0
	_asked = false


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE)
