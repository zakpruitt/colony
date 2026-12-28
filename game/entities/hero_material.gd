class_name HeroMaterial
extends RefCounted
## The moving material a class's colour is made of (docs/style-bible.md): molten metal, starlight,
## blood and the rest, on a hero's lit pixels and on its ribbon.
##
## The flash shader ([constant CharacterSprite.FLASH_SHADER]) works the material out per pixel,
## from where the pixel is in the world and the engine's own time; its patterns, speeds and tones
## are all there. This only chooses which material a sprite wears, once, as it is made: nothing
## is set for it per frame or per event ([member parameters_set] counts what is set).

enum Kind {
	NONE,
	MOLTEN,
	STARLIGHT,
	BLOOD,
	GILT,
	SOUND,
	DATA,
	SPIRIT,
	HORN,
	SCALES,
	MOONLIGHT,
	ICE,
	WISP_FIRE,
	CLOCKWORK,
	LEAF,
	WOOL,
}

## Class id -> its material.
const KINDS: Dictionary[StringName, Kind] = {
	&"knight": Kind.MOLTEN,
	&"mage": Kind.STARLIGHT,
	&"rogue": Kind.BLOOD,
	&"cleric": Kind.GILT,
	&"bard": Kind.SOUND,
	&"tinker": Kind.DATA,
	&"witch_doctor": Kind.SPIRIT,
	&"shellback": Kind.HORN,
	&"charmer": Kind.SCALES,
	&"reaper": Kind.MOONLIGHT,
	&"enforcer": Kind.ICE,
	&"lamplighter": Kind.WISP_FIRE,
	&"clockmaker": Kind.CLOCKWORK,
	&"druid": Kind.LEAF,
	&"shepherd": Kind.WOOL,
}
## The shader's parameters: the kind worn, whether the pixels are a ribbon's (lit from a lower
## brightness), and how many canvas units one world pixel covers.
const KIND: StringName = &"hero_material"
const OVERLAY: StringName = &"material_overlay"
const PIXEL: StringName = &"material_pixel"
## How far round the colour wheel the material's colours are turned, in turns: a colourway's.
const TURN: StringName = &"material_turn"

## How many of the shader parameters above have been set, since the process started.
static var parameters_set: int = 0


## The material of a class; NONE for one that has none.
static func of(class_id: StringName) -> Kind:
	return KINDS[class_id] if KINDS.has(class_id) else Kind.NONE


## Has [param look] draw [param kind]; a ribbon's, lit from lower down, when [param overlay].
static func wear(look: ShaderMaterial, kind: Kind, overlay: bool = false) -> void:
	look.set_shader_parameter(KIND, int(kind))
	look.set_shader_parameter(OVERLAY, overlay)
	parameters_set += 2


## Turns every colour [param look]'s material paints [param turns] of the way round the colour
## wheel, its brightness kept: the hue of a hero's colourway from its class's. Set once a change.
static func turn(look: ShaderMaterial, turns: float) -> void:
	look.set_shader_parameter(TURN, turns)
	parameters_set += 1


## The kind [param look] draws; NONE for any material that wears none.
static func worn(look: Material) -> Kind:
	var shader: ShaderMaterial = look as ShaderMaterial
	if shader == null:
		return Kind.NONE
	var kind: Variant = shader.get_shader_parameter(KIND)
	if not kind is int:
		return Kind.NONE
	var number: int = kind
	return number as Kind if number >= 0 and number < Kind.size() else Kind.NONE


## Draws [param sprite]'s material (its figure's and its ribbon's) at [param size] canvas units to
## a world pixel: for a figure shown bigger than the world's, so its pattern keeps to the figure's
## own pixels. Call it once, as the sprite is shown.
static func scale_to(sprite: CharacterSprite, size: float) -> void:
	var looks: Array[Material] = [(sprite.get_node("Mirror/Rig") as CanvasItem).material]
	for child: Node in sprite.get_children():
		if child is HeroCloth:
			looks.append((child as HeroCloth).material)
	for look: Material in looks:
		if worn(look) != Kind.NONE:
			(look as ShaderMaterial).set_shader_parameter(PIXEL, size)
			parameters_set += 1
