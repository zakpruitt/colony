class_name SpriteLook
extends RefCounted
## How a [CharacterSprite] is coloured over its pose: the wash of the statuses it bears, the
## light of an action's wind-up, a hit's white, how whole it is drawn and, on a Deepglow sheet,
## its place over the dark and a hero's rim.
##
## It holds the material the figure is drawn with, and hands a look to it, to the ribbon's and
## to the extras' only when the look is not the one they have, and only while the sprite shows:
## a look given out of sight is kept and handed as it shows again ([method show_due]).

## How many times a status's or a wind-up's look was handed to the shaders: once a change, none
## while the sprite is out of sight.
var writes: int = 0
## The material the figure is drawn with.
var figure: ShaderMaterial
## The ribbon's copy of [member figure], which lights its material from lower down; null for none.
var cloth: ShaderMaterial
## A hero's idle extras, drawn in a material of their own; null for none.
var sparks: CanvasItem
## The colour a hero's rim lifts its edges to; transparent for a sprite with no rim.
var rim: Color = Color.TRANSPARENT

var _sheet: PixelSheet
var _sprite: Node2D
var _mirror: Node2D
## True when a status's or a wind-up's look was given while out of sight and not yet handed.
var _due: bool = false
## The flash last handed to the shaders.
var _flash: float = 0.0
var _tint_share: float = 0.0
var _tint: Color = Color.WHITE
var _fade: float = 1.0
var _glow: float = 0.0
var _glow_colour: Color = Color.WHITE


## Makes the material of [param sprite], drawn from [param sheet] under [param mirror], with no
## look on.
func setup(sprite: Node2D, sheet: PixelSheet, mirror: Node2D) -> void:
	_sheet = sheet
	_sprite = sprite
	_mirror = mirror
	figure = ShaderMaterial.new()
	figure.shader = CharacterSprite.FLASH_SHADER
	figure.set_shader_parameter("flash", 0.0)
	# The looks' starting values, which set_status and set_glow compare against.
	figure.set_shader_parameter("tint", _tint)
	figure.set_shader_parameter("tint_share", _tint_share)
	figure.set_shader_parameter("glow_color", _glow_colour)
	figure.set_shader_parameter("glow", _glow)
	figure.set_shader_parameter("keep_dark", is_deepglow())  # a status keeps it dark


## True when the sheet is a Deepglow sheet: it is drawn over the darkness, and its colours glow.
func is_deepglow() -> bool:
	return _sheet != null and _sheet.palette == PixelSheet.DEEPGLOW


## Washes the character toward [param tint] by [param share] (0 for none) and draws it
## at [param fade] of its opacity (1 for whole), for the statuses it bears.
## Its shaders are written only when the look changes.
func set_status(tint: Color, share: float, fade: float) -> void:
	if fade != _fade:
		_fade = fade
		_mirror.modulate.a = fade
	if tint == _tint and share == _tint_share:
		return
	_tint = tint
	_tint_share = share
	if _kept():
		return
	_hand(&"tint", tint)
	_hand(&"tint_share", share)
	writes += 1


## Lights the character toward [param color] by [param amount] (0 for none), while it
## winds up an action. Its shaders are written only when the glow changes.
func set_glow(color: Color, amount: float) -> void:
	if color == _glow_colour and amount == _glow:
		return
	_glow = amount
	_glow_colour = color
	if _kept():
		return
	_hand(&"glow_color", color)
	_hand(&"glow", amount)
	writes += 1


## Hands the shaders the look given while the sprite was out of sight, if any: it shows again.
func show_due() -> void:
	if not _due:
		return
	_due = false
	_hand(&"tint", _tint)
	_hand(&"tint_share", _tint_share)
	_hand(&"glow_color", _glow_colour)
	_hand(&"glow", _glow)
	writes += 1


## How far the character is washed toward a status's colour, from 0 to 1.
func shown_tint() -> float:
	return _tint_share


## How far it is lit by an action's wind-up, from 0 to 1.
func shown_glow() -> float:
	return _glow


## Hands the shaders [param flash] (1 for solid white) when it is not what they have.
func show_flash(flash: float) -> void:
	if flash != _flash:
		_flash = flash
		_hand(&"flash", flash)


## A Deepglow character is drawn over the cave's darkness, which would dim its one bright colour,
## and under the veil; [param sprite] and every node down to its [param parts] are in the picture
## of what glows.
func shine(sprite: Node2D, rig: Node2D, parts: Dictionary[StringName, Sprite2D]) -> void:
	sprite.z_index = World.DEEPGLOW_Z
	sprite.z_as_relative = false
	var drawn: Array[CanvasItem] = [sprite, _mirror, rig]
	for part: Sprite2D in parts.values():
		drawn.append(part)
	for item: CanvasItem in drawn:
		item.visibility_layer |= WorldGlow.LAYER


## Gives each of [param parts] its texture rimmed in [member rim] and the top light of
## [param area] (empty for none), and [param life] (null for none) the same textures.
func draw_rim(parts: Dictionary[StringName, Sprite2D], area: StringName, life: HeroLife) -> void:
	var top: Color = Color.BLACK
	if not area.is_empty():
		top = Deepglow.ramp(area)[DeepglowRim.CAVE_STEP]
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(_sheet, rim, top)
	for key: StringName in parts:
		parts[key].texture = rimmed[key]
	if life != null:
		life.dress(rimmed)


## True, noting the look as due, when the sprite is out of sight: nothing is handed until it shows.
func _kept() -> bool:
	if _sprite.visible:
		return false
	_due = true
	return true


## Sets [param parameter] of the figure's shader, and of its ribbon's and extras', to
## [param value].
func _hand(parameter: StringName, value: Variant) -> void:
	figure.set_shader_parameter(parameter, value)
	if cloth != null:
		cloth.set_shader_parameter(parameter, value)
	# A hit's white stays on the figure: a spark that has left it does not flash.
	if sparks != null and parameter != &"flash":
		(sparks.material as ShaderMaterial).set_shader_parameter(parameter, value)
