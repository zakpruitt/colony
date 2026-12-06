class_name AmbienceSwap
extends RefCounted
## The palette swap that shows the caves' things in an area's colours. A sheet used in every
## area is drawn in [constant PropLight.HOME]'s names: its light, hot and dim, and the three
## cave colours a buried thing or a puddle is drawn in. Each is swapped to the area's own,
## with [PropLight]'s shader; a sheet drawn in one area's names passes through untouched.

## Which of an area's cave colours ([method Deepglow.ramp]) the swap carries over.
const CAVE: Array[int] = [1, 2, 3]

static var _materials: Dictionary[StringName, ShaderMaterial] = {}
static var _shader: Shader


## The swap for [param area]: null in [constant PropLight.HOME] itself, and where no area is given.
static func material(area: StringName) -> ShaderMaterial:
	if area == PropLight.HOME or area == &"":
		return null
	if _materials.has(area):
		return _materials[area]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PropLight.SWAP_SHADER
	var made := ShaderMaterial.new()
	made.shader = _shader
	made.set_shader_parameter(&"from_colors", colours(PropLight.HOME))
	made.set_shader_parameter(&"to_colors", colours(area))
	made.set_shader_parameter(&"count", 3 + CAVE.size())
	_materials[area] = made
	return made


## The colours of [param area] the swap reads or writes, in its order: light, hot, dim, then
## the cave colours of [constant CAVE].
static func colours(area: StringName) -> PackedColorArray:
	var tone: DeepglowTone = Deepglow.of_area(area)
	var ramp: PackedColorArray = Deepglow.ramp(area)
	var found := PackedColorArray([tone.colour, tone.hot, tone.dim])
	for step: int in CAVE:
		found.append(ramp[step])
	return found


## The area whose colours stratum [param band] wears.
static func area_of(band: int) -> StringName:
	if band < 0 or band >= AmbienceMood.AREA_OF_BAND.size():
		return PropLight.HOME
	return AmbienceMood.AREA_OF_BAND[band]
