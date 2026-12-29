class_name EnforcerCompanion
extends HeroCompanion
## The ice the Enforcer brings with it: where it stands, the floor's top row shines for some pixels
## to each side, thinning at its ends, with a glint sliding along it, and a puck runs to and fro
## under its stick, which sways with it unless a blow, a move or a pose has the stick. The ice
## spreads as it comes to stand, and is gone while it walks, sits, or lies fallen. A drawer takes
## the puck, and the ice stays; and it may swing the stick ([method swing_stick]) and have its hero
## lean ([method lean]).

const STICK: StringName = &"weapon"
const ARM: StringName = &"arm"
## How far the ice reaches behind the feet and before them, in pixels, and over how many it thins
## out at each end, in the world's dither.
const BEHIND: int = 15
const BEFORE: int = 19
const THIN: int = 6
const THICK: float = 0.95
## The hero's colour is taken this far to the blue of deep ice, and shaded.
const BLUE: Color = Color(0.25, 0.55, 0.95)
const BLUE_SHARE: float = 0.55
const SHADE: float = 0.85
## Seconds the ice takes to spread, and to go.
const SPREAD_TIME: float = 0.35
const MELT_TIME: float = 0.15
## The glint: how wide it is, how far it slides before the next, and how fast, in pixels a second.
const GLINT: int = 2
const GLINT_EVERY: int = 37
const GLINT_PACE: float = 9.0
## The puck: the pixel it runs about, how far to each side at the most, and how fast, in radians a
## second; its reach comes and goes. The stick turns by STICK_SWAY radians with it: by more, its
## blade would dip under the floor.
const PUCK: Vector2 = Vector2(12, -1)
const PUCK_REACH: float = 4.5
const PUCK_PACE: float = 5.2
const PUCK_EASES: float = 1.1
const STICK_SWAY: float = 0.04

## The ice, on the floor's top row.
var ice := PixelInk.new()

var _puck_canvas: Node2D
var _puck := PixelInk.new()
## How far the ice has spread, from 0 to 1; a hero first seen standing has all of it.
var _spread: float = 1.0
## What the ice was last laid for: how far it reaches, where its glint is and the world's column.
var _laid: Vector3i = Vector3i.MIN
## The turn it gives the stick over its hero's pose, how much of it the stick has, and in which
## pose.
var _turn: float = 0.0
var _turned: float = 0.0
var _posed: int = -1
## How a drawer has asked for the arm (x) and the stick (y) in this frame, and whether they are
## drawn so; as its hero's pose has the two.
var _asked: Vector2 = Vector2.INF
var _swung: bool = false
var _arm_posed: Transform2D
var _stick_posed: Transform2D
## How far a drawer has asked for its hero to lean in this frame, NAN for not at all, and whether it
## does; as its hero's pose has the figure.
var _lean_asked: float = NAN
var _leans: bool = false
var _rig_posed: Transform2D


## The puck's middle.
func head() -> Vector2:
	return _puck_canvas.position


## In this frame the arm is turned by [param arm] radians from how it is drawn and the stick by
## [param stick], clockwise as its hero faces right, each about its own pivot, whatever its hero's
## moves have them at: a slap shot goes further round than those may. A drawer asks for it in every
## frame that it does, as for its puck.
func swing_stick(arm: float, stick: float) -> void:
	_asked = Vector2(arm, stick)


## In this frame its hero leans [param by] radians the way its figure looks (or back, below 0), with
## one foot on the floor, and is where it is drawn, wherever its hero's moves have it: gliding over
## ice, which lies as it does. Asked for as the stick is.
func lean(by: float) -> void:
	_lean_asked = by


func pose(fallen: bool, walking: float) -> void:
	super(fallen, walking)
	_leans = false  # its hero is posed anew
	if _asked.is_finite():
		_swing_it()
	if is_finite(_lean_asked):
		_lean_it()


## Chips fly from the puck while it runs.
func sheds() -> bool:
	return super() and _spread >= 1.0


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_laid = Vector3i.MIN
	_paint_puck()


func _begin() -> void:
	visibility_layer &= ~WorldGlow.LAYER  # so wide a line would light the floor under it
	_puck_canvas = _open_canvas(func() -> void: _puck.draw_on(_puck_canvas))
	_puck_canvas.visibility_layer |= WorldGlow.LAYER
	_puck_canvas.position = PUCK
	_paint_puck()


func _taken_things() -> Array[Node2D]:
	return [_puck_canvas]


func _move(delta: float) -> void:
	_stand(self)
	var stands: bool = _walking <= 0.0 and not down and not _sprite.sitting
	var over: float = SPREAD_TIME if stands else MELT_TIME
	_spread = move_toward(_spread, 1.0 if stands else 0.0, delta / over)
	var swing: float = sin(PUCK_PACE * clock) if _spread > 0.0 else 0.0
	_turn = -STICK_SWAY * swing * _spread
	_let_see(_puck_canvas, _spread >= 1.0)
	var runs: float = PUCK_REACH * swing * (0.6 + 0.4 * sin(PUCK_EASES * clock))
	var at := Vector2(PUCK.x + roundf(runs), PUCK.y)
	if _puck_canvas.position != at:
		_puck_canvas.position = at
	var reach: int = ceili(_spread * (BEFORE + 1))
	var laid := Vector3i(reach, floori(GLINT_PACE * clock) % GLINT_EVERY, _world_column())
	if reach == 0:
		laid = Vector3i.ZERO
	if laid != _laid:
		_laid = laid
		_lay_ice()


func _draw() -> void:
	ice.draw_on(self)


## Turns the stick over the pose its hero has now: a pose made anew has none of the last turn left
## in it, one that is held has.
func _follow_pose() -> void:
	if is_finite(_lean_asked) or _leans:
		_lean_it()
		_lean_asked = NAN
	if _asked.is_finite() or _swung:
		_swing_it()
		_asked = Vector2.INF
		return
	var kept: float = _turned if _posed == _sprite.posed else 0.0
	_posed = _sprite.posed
	_turned = 0.0 if _is_stick_busy() else _turn
	if _turned != kept:
		_parts[STICK].rotation += _turned - kept


## Draws the arm and the stick as they are asked for, or, once they are not, as the pose has them.
func _swing_it() -> void:
	var arm: Sprite2D = _parts[ARM]
	var stick: Sprite2D = _parts[STICK]
	if not _swung and _posed == _sprite.posed:
		stick.rotation -= _turned  # its sway is none of the pose's
	if not _swung or _posed != _sprite.posed:
		_arm_posed = arm.transform
		_stick_posed = stick.transform
	_posed = _sprite.posed
	_turned = 0.0
	_swung = _asked.is_finite()
	if _swung:
		var from_arm: Vector2 = (_arm_posed.affine_inverse() * _stick_posed).origin
		arm.transform = Transform2D(_asked.x, _arm_posed.origin)
		stick.transform = Transform2D(_asked.y, _arm_posed.origin + from_arm)
	else:
		arm.transform = _arm_posed
		stick.transform = _stick_posed


## Draws the figure leaning as it is asked for, or, once it is not, as the pose has it.
func _lean_it() -> void:
	if not _leans:
		_rig_posed = _rig.transform
	_leans = is_finite(_lean_asked)
	if not _leans:
		_rig.transform = _rig_posed
		return
	var lift: float = CharacterMoves.FOOT_REACH * absf(sin(_lean_asked))
	_rig.rotation = _lean_asked * signf(_sprite.loans.squeezed.x)
	_rig.position = _sprite.loans.foothold() + Vector2(0.0, -lift)


## Whether its hero does more with the stick than hold it to the puck.
func _is_stick_busy() -> bool:
	if taken or _walking > 0.0 or _sprite.sitting or _sprite.is_attacking():
		return true
	var anew: bool = HeroPoses.drawn_anew(_sprite.look.drawn_sheet, STICK)
	return anew or _sprite.moves.is_moving()


func _lay_ice() -> void:
	ice.clear()
	queue_redraw()
	var reach: int = _laid.x
	if reach == 0:
		return
	var from: int = -mini(reach - 1, BEHIND)
	var to: int = mini(reach - 1, BEFORE)
	if to - from >= 2 * THIN:
		ice.run(Vector2(from + THIN, 1.0), to - from + 1 - 2 * THIN, ice_colour(tone, THICK))
	for i: int in THIN:
		var thick: float = float(i + 1) / THIN * THICK
		var thin: Color = ice_colour(tone, thick)
		_lay_thin(from + i, thick, thin)
		_lay_thin(to - i, thick, thin)
	var glint: int = -BEHIND + posmod(_laid.y, GLINT_EVERY)
	if glint >= from and glint + GLINT - 1 <= to:
		ice.run(Vector2(glint, 1.0), GLINT, tone.hot)


## The colour of ice as thick as [param thick] under a hero that wears [param worn].
static func ice_colour(worn: DeepglowTone, thick: float) -> Color:
	return worn.colour.lerp(BLUE, BLUE_SHARE) * _grey(SHADE * (0.55 + 0.45 * thick))


## Lays the ice's pixel in column [param x], in [param colour], if the world's dither has one there
## for ice as thick as [param thick].
func _lay_thin(x: int, thick: float, colour: Color) -> void:
	if dither(x + int(_mirror.scale.x) * _laid.z, 0) <= 1.5 * thick:
		ice.put(Vector2(x, 1.0), colour)


func _paint_puck() -> void:
	_puck.clear()
	_puck.run(Vector2(-1, 0), 3, tone.hot)
	_puck.run(Vector2(-1, 1), 3, tone.colour * _grey(0.5))


static func _grey(shade: float) -> Color:
	return Color(shade, shade, shade)
