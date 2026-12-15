class_name HeroEffects
extends RefCounted
## The effects a hero can wear (docs/style-bible.md, "Effects"): how its colours behave, over any
## colourway and under any hat. Prism turns every lit colour of the figure slowly through the hue
## wheel; Neon pushes its lit lines toward full saturation, brightens them, lifts its rim further
## and flickers it like a sign.
##
## The flash shader ([constant CharacterSprite.FLASH_SHADER]) does the work per pixel from the
## engine's own TIME, after the class's material and before a status's tint; the numbers it shares
## with this class (the constants below but [constant KINDS] and [constant PLACE_BEAT]) are the
## same in both, and [method neon_light], [method prism_turn] and [method neon_colour] are its
## working for what is drawn in script (the Looks page's swatches). This only chooses which effect
## a material wears and on what beat, once, as it is put on ([method wear]): nothing is set for it
## a frame.

enum Kind { NONE, PRISM, NEON }

## Cosmetic id -> the effect it is: an [constant CosmeticDef.Kind.EFFECT] in data/ has a row.
const KINDS: Dictionary[StringName, Kind] = {
	&"prism": Kind.PRISM,
	&"neon": Kind.NEON,
}
## The shader's parameters: the effect worn and the hero's beat, in cycles of it.
const KIND: StringName = &"hero_effect"
const BEAT: StringName = &"effect_beat"
## How far a hero's beat moves on with its place in the party, in cycles.
const PLACE_BEAT: float = 0.25
## The brightest channel at or under which a pixel is the figure's black (fill, mid): no effect
## touches it.
const EFFECT_DARK: float = 0.2
## The brightest channel over which a pixel is lit, as the shader's ACTOR_LIT.
const LIT: float = 0.5
## Prism: the seconds of one turn through the wheel.
const PRISM_SECONDS: float = 8.0
## Neon: the seconds of one cycle of its flicker; where in it the dips begin (from NEON_DIPS_FROM,
## later by up to NEON_DIPS_SPREAD, moved on each cycle by NEON_SHIFT of the spread), the seconds
## from one dip to the next and of each, and how bright a dip leaves it. A cycle dips twice, the
## next three times.
const NEON_CYCLE: float = 4.0
const NEON_DIPS_FROM: float = 2.4
const NEON_DIPS_SPREAD: float = 0.5
const NEON_SHIFT: float = 0.618034
const NEON_DIP_EVERY: float = 0.4
const NEON_DIP: float = 0.1
const NEON_LOW: float = 0.45
## Neon: how far a lit colour's saturation is pushed toward full, from a saturation of NEON_GREY
## (a grey, a bone eye: none) to three times that (all of it); how much a lit pixel is brightened,
## and a dark coloured one (the rim, a _dim).
const NEON_GREY: float = 0.1
const NEON_SATURATE: float = 0.6
const NEON_BRIGHTEN: float = 1.25
const NEON_RIM: float = 1.8

## The material a picture wears each effect in (a portrait, the gallery's), made once.
static var _looks: Dictionary[Kind, ShaderMaterial] = {}


## The effect of cosmetic [param id]; NONE for one that is none.
static func of(id: StringName) -> Kind:
	return KINDS[id] if KINDS.has(id) else Kind.NONE


## Has [param look] wear [param kind] on [param beat] (in cycles: [method beat_of]). Call it once,
## as the effect goes on, changes or comes off.
static func wear(look: ShaderMaterial, kind: Kind, beat: float) -> void:
	look.set_shader_parameter(KIND, int(kind))
	look.set_shader_parameter(BEAT, beat)
	HeroMaterial.parameters_set += 2


## The effect [param look] wears; NONE for any material that wears none.
static func worn(look: Material) -> Kind:
	var shader: ShaderMaterial = look as ShaderMaterial
	if shader == null:
		return Kind.NONE
	var kind: Variant = shader.get_shader_parameter(KIND)
	if not kind is int:
		return Kind.NONE
	var number: int = kind
	return number as Kind if number >= 0 and number < Kind.size() else Kind.NONE


## The beat of the hero at [param place] in the party, in cycles.
static func beat_of(place: int) -> float:
	return fposmod(maxi(place, 0) * PLACE_BEAT, 1.0)


## The material a still picture (a portrait) wears [param kind] in, on the first beat: one a
## kind, made once and shared. Null for NONE.
static func for_picture(kind: Kind) -> ShaderMaterial:
	if kind == Kind.NONE:
		return null
	if not _looks.has(kind):
		var made := ShaderMaterial.new()
		made.shader = CharacterSprite.FLASH_SHADER
		wear(made, kind, 0.0)
		_looks[kind] = made
	return _looks[kind]


## How far round the wheel Prism has turned a colour [param seconds] in, on [param beat].
static func prism_turn(seconds: float, beat: float) -> float:
	return fposmod(seconds / PRISM_SECONDS + beat, 1.0)


## How bright Neon leaves a figure [param seconds] in, on [param beat]: 1, or NEON_LOW in a dip.
static func neon_light(seconds: float, beat: float) -> float:
	var at: float = seconds / NEON_CYCLE + beat
	var cycle: float = floorf(at)
	var dips_from: float = NEON_DIPS_FROM + NEON_DIPS_SPREAD * fposmod(cycle * NEON_SHIFT, 1.0)
	var into: float = (at - cycle) * NEON_CYCLE - dips_from
	var dips: float = 2.0 + fposmod(cycle, 2.0)
	if into < 0.0 or into >= dips * NEON_DIP_EVERY:
		return 1.0
	return NEON_LOW if fposmod(into, NEON_DIP_EVERY) < NEON_DIP else 1.0


## [param colour] in Neon at [param light] ([method neon_light]): a lit colour saturated and
## brightened, a dark coloured one lifted further, the figure's black as it is.
static func neon_colour(colour: Color, light: float) -> Color:
	if colour.v <= EFFECT_DARK:
		return colour
	var push: float = smoothstep(NEON_GREY, NEON_GREY * 3.0, colour.s) * NEON_SATURATE
	var lift: float = NEON_BRIGHTEN if colour.v > LIT else NEON_RIM
	var bright: float = minf(colour.v * lift, 1.0) * light
	return Color.from_hsv(colour.h, lerpf(colour.s, 1.0, push), bright, colour.a)


## [param colour] as [param kind] shows it [param seconds] in, on the first beat.
static func shown(kind: Kind, colour: Color, seconds: float) -> Color:
	match kind:
		Kind.PRISM:
			if colour.v <= EFFECT_DARK:
				return colour
			var hue: float = fposmod(colour.h + prism_turn(seconds, 0.0), 1.0)
			return Color.from_hsv(hue, colour.s, colour.v, colour.a)
		Kind.NEON:
			return neon_colour(colour, neon_light(seconds, 0.0))
	return colour
