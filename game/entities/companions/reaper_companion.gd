class_name ReaperCompanion
extends HeroCompanion
## The mist the Reaper stands in: a bank of it on the floor behind the hero and a lower one before
## it, always moving, into which the last rows of the robe and the end of the ribbon come apart. It
## lifts as its hero falls, and closes in again as it is back on its feet.
##
## The flash shader ([constant CharacterSprite.FLASH_SHADER]) works it out per pixel, in the
## materials the figure and its ribbon have. This tells them how thick it is, where the feet are
## and how old it is, and draws one quad behind the figure for the mist beside it.

## The shader's parameters.
const THICK: StringName = &"mist"
const FEET: StringName = &"mist_feet"
const CLOCK: StringName = &"mist_clock"
const COLOUR: StringName = &"mist_colour"
## The quad: as far as the bank behind reaches to either side and up, and down to the floor.
const BANK: Rect2 = Rect2(-23, -13, 47, 14)
## The colour the shader knows the quad by: its red is under 0.
const MARK: Color = Color(-1.0, 0.0, 0.0)
## Mist is its hero's colour, taken this far to the pale blue of moonlit fog.
const FOG: Color = Color(0.62, 0.74, 1.0)
const FOG_SHARE: float = 0.4
## Seconds it takes to lift, and to close in.
const LIFTS: float = 0.25
const CLOSES: float = 0.6

## How thick it is, from 0 to 1.
var thick: float = 1.0

## How many rows up its hero it has climbed ([method climb]), and how far from its place the figure
## was drawn when the shader was told of its feet.
var _climbed: float = 0.0
var _aside: Vector2 = Vector2.ZERO
## The thickness and the feet last told to the shader.
var _told: float = 0.0
var _feet: Vector2 = Vector2.INF


## It climbs [param rows] up its hero in this frame, and takes all that is under it but what
## shines: the eyes and the blade. Whoever needs that asks in every frame, as for what it takes.
func climb(rows: float) -> void:
	_sprite.loans.ask_companion()
	_climbed = rows
	_tell()


func give_back() -> void:
	super()
	if _climbed > 0.0:
		_climbed = 0.0
		_tell()


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_sprite.look.figure.set_shader_parameter(COLOUR, worn.colour.lerp(FOG, FOG_SHARE))


func _begin() -> void:
	visibility_layer &= ~WorldGlow.LAYER  # it lies in the light, and gives none
	dye(tone)


func _show_taken(is_taken: bool) -> void:
	super(is_taken)
	_tell()


func _follow_pose() -> void:
	super()
	if _gone_aside() != _aside:
		_tell()


func _move(delta: float) -> void:
	_stand(self)
	thick = move_toward(thick, 0.0 if down else 1.0, delta / (LIFTS if down else CLOSES))
	_let_see(self, thick > 0.0)
	_tell()


func _draw() -> void:
	draw_rect(BANK, MARK)


## How far from its place a look has the figure drawn ([method SpriteLoans.move_figure]).
func _gone_aside() -> Vector2:
	return _mirror.transform * SpriteLoans.FEET - SpriteLoans.FEET


## Tells the figure's material and the ribbon's how the mist is by now.
func _tell() -> void:
	var shown: float = 0.0 if taken else thick
	_aside = _gone_aside()
	var feet: Vector2 = _sprite.global_transform * (_aside - Vector2(0.0, _climbed))
	_tell_to(_sprite.look.figure, shown, feet)
	_tell_to(_sprite.look.cloth, shown, feet)
	_told = shown
	_feet = feet


## Tells [param look], if it is there yet, the mist's clock, and [param shown] and [param feet] when
## they are not what it was told last.
func _tell_to(look: ShaderMaterial, shown: float, feet: Vector2) -> void:
	if look == null:
		return
	look.set_shader_parameter(CLOCK, clock)
	if feet != _feet:
		look.set_shader_parameter(FEET, feet)
	if shown != _told:
		look.set_shader_parameter(THICK, shown)
