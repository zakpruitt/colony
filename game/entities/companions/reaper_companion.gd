class_name ReaperCompanion
extends HeroCompanion
## The mist the Reaper stands in: a bank of it on the floor behind the hero and a lower one before
## it, always moving, into which the last rows of the robe and the end of the ribbon come apart. It
## lifts as its hero falls, and closes in again as it is back on its feet.
##
## The flash shader ([constant CharacterSprite.FLASH_SHADER]) works it out per pixel, in the
## materials the figure and its ribbon have. This tells them how thick it is, where the feet are
## and how old it is, and draws one quad behind the figure for the mist beside it.
##
## A drawer may have more of the figure in the mist than its hem ([method come_apart]).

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
## A figure all apart: the rows that the edge of the mist has risen over its feet by, higher than
## its hood; and for its ribbon, how many pixels further off and how much thicker that is.
const APART_ROWS: float = 42.0
const RIBBON_ON: float = 30.0
const RIBBON_THICK: float = 0.6

## How thick it is, from 0 to 1.
var thick: float = 1.0
## How far the figure is in the mist beyond its hem, from 0 to 1 ([method come_apart]).
var apart: float = 0.0

## The thickness, the feet and how far apart it was as last told to the shader.
var _told: float = 0.0
var _feet: Vector2 = Vector2.INF
var _told_apart: float = 0.0


## The colour of the mist about a hero in [param worn].
static func mist_of(worn: DeepglowTone) -> Color:
	return worn.colour.lerp(FOG, FOG_SHARE)


## The mist takes [param share] of the figure in this frame, from its hem up: at 1 nothing is left
## of it but what is lit, its eyes and its blade. The bank at its feet isn't drawn: the drawer has
## its own. It is asked for in every frame of it, as what it takes is ([method take]). One that has
## fallen is always seen.
func come_apart(share: float) -> void:
	if _sprite.is_dead():
		return
	_sprite.loans.ask_companion()
	apart = clampf(share, 0.0, 1.0)
	_tell()


func give_back() -> void:
	super()
	if apart > 0.0:
		apart = 0.0
		_tell()


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_sprite.look.figure.set_shader_parameter(COLOUR, mist_of(worn))


func _begin() -> void:
	visibility_layer &= ~WorldGlow.LAYER  # it lies in the light, and gives none
	dye(tone)


func _show_taken(is_taken: bool) -> void:
	super(is_taken)
	_tell()


## Between two beats too: the shader has the mist lie where it was told it does.
func _follow_pose() -> void:
	super()
	if _stands() != _feet:
		_tell()


func _move(delta: float) -> void:
	_stand(self)
	thick = move_toward(thick, 0.0 if down else 1.0, delta / (LIFTS if down else CLOSES))
	_tell()


func _draw() -> void:
	draw_rect(BANK, MARK)


## Where the figure's feet are drawn: at its sprite's place, unless a drawer has it elsewhere
## ([method SpriteLoans.move_figure]).
func _stands() -> Vector2:
	var rest := Vector2(0.0 if _mirror.scale.x > 0.0 else 1.0, 0.0)
	return _sprite.global_position + _mirror.position - rest


## Tells the figure's material and the ribbon's how the mist is by now, and shows the bank or not:
## it lies on the floor, and has no place under a figure that is off it.
func _tell() -> void:
	var shown: float = 0.0 if taken else thick
	var feet: Vector2 = _stands()
	_let_see(self, thick > 0.0 and apart <= 0.0 and feet.y == _sprite.global_position.y)
	var risen := Vector2(0.0, -roundf(APART_ROWS * apart))
	var further := Vector2(RIBBON_ON * apart * _mirror.scale.x, 0.0)
	var anew: bool = feet != _feet or apart != _told_apart
	_tell_to(_sprite.look.figure, shown, feet + risen, anew)
	_tell_to(_sprite.look.cloth, shown * (1.0 + RIBBON_THICK * apart), feet + further, anew)
	_told = shown
	_feet = feet
	_told_apart = apart


## Tells [param look], if it is there yet, the mist's clock, and [param shown] and [param feet] when
## they are not what it was told last ([param anew]).
func _tell_to(look: ShaderMaterial, shown: float, feet: Vector2, anew: bool) -> void:
	if look == null:
		return
	look.set_shader_parameter(CLOCK, clock)
	if anew:
		look.set_shader_parameter(FEET, feet)
	if anew or shown != _told:
		look.set_shader_parameter(THICK, shown)
