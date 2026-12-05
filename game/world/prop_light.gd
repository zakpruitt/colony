class_name PropLight
extends RefCounted
## The light a prop shows in: its sheet is drawn in [constant HOME]'s light names, and
## [method material] swaps those to another area's. Every prop shown in an area shares that
## area's one material ([QuestLooks], [SideProps], the doorways of [LabyrinthView]).

## The area whose light the prop sheets are drawn in: a prop there needs no swap.
const HOME: StringName = &"mossy_hollow"
## A palette swap, done on the colours already drawn ([code]COLOR[/code], never a second sample
## of the texture). Each colour that matches a [code]from[/code] becomes its [code]to[/code].
const SWAP_SHADER: String = """
shader_type canvas_item;
uniform vec4 from_colors[6];
uniform vec4 to_colors[6];
uniform int count = 0;
void fragment() {
	for (int i = 0; i < 6; i++) {
		if (i < count && distance(COLOR.rgb, from_colors[i].rgb) < 0.01) {
			COLOR.rgb = to_colors[i].rgb;
			break;
		}
	}
}
"""

static var _shader: Shader
static var _materials: Dictionary[StringName, ShaderMaterial] = {}


## The palette swap that shows a prop in [param area]'s light: each of [constant HOME]'s light,
## hot and dim to the area's own. Null in [constant HOME] itself, and where no area is given.
static func material(area: StringName) -> ShaderMaterial:
	if area == HOME or area == &"":
		return null
	if _materials.has(area):
		return _materials[area]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SWAP_SHADER
	var home: DeepglowTone = Deepglow.of_area(HOME)
	var there: DeepglowTone = Deepglow.of_area(area)
	var made := ShaderMaterial.new()
	made.shader = _shader
	made.set_shader_parameter(&"from_colors", PackedColorArray([home.colour, home.hot, home.dim]))
	made.set_shader_parameter(&"to_colors", PackedColorArray([there.colour, there.hot, there.dim]))
	made.set_shader_parameter(&"count", 3)
	_materials[area] = made
	return made
