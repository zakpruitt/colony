class_name PetFigure
extends Node2D
## A pet's figure in the world: one part of its sheet ([method PetDef.sheet]) drawn at a time, over
## the cave's darkness as every Deepglow figure is. [PetView] moves it and tells it each frame
## whether it goes, sits or helps; the figure poses itself. Each pet's script ([GloopFigure],
## [WickFigure], [SingeFigure]) says how it goes, rests, sits and helps in [method _pose].
##
## Standing still it has one small habit of its own, at uneven times drawn from the seed it was
## made with: going, sitting or helping cuts a habit short and puts the next one off.

## Each pet's figure's script, by the pet's id.
const SCRIPTS: Dictionary[StringName, StringName] = {
	&"gloop": &"res://game/entities/pets/gloop_figure.gd",
	&"wick": &"res://game/entities/pets/wick_figure.gd",
	&"singe": &"res://game/entities/pets/singe_figure.gd",
}
## The fewest and the most seconds between two habits.
const HABIT_GAP: Vector2 = Vector2(2.5, 6.5)
## The seconds a help is played.
const ACT_SECONDS: float = 0.4

## The pet it is.
var pet_id: StringName
## Habits begun so far.
var habits: int = 0
## True while it sits (by the camp's fire); [PetView] sets it.
var sitting: bool = false
## The part drawn: a [Sprite2D] whose place lifts the figure off its feet.
var body: Sprite2D
## How far the part drawn is moved off its feet this frame (up is negative): a hop, a float.
var lifted: Vector2 = Vector2.ZERO
## How far it is shown, 0 to 1, as it fades in and out; [WorldCast] multiplies it by the crossing's.
var shown: float = 0.0
## Its passing effects go here; null draws none (a figure outside the world).
var fx: FxPool

var _sheet: PixelSheet
var _rng := RandomNumberGenerator.new()
## Seconds until the next habit, while it stands still.
var _habit_in: float = 0.0
## Seconds into the habit playing, or -1 for none.
var _habit_time: float = -1.0
## Seconds into the help playing, or -1 for none.
var _act_time: float = -1.0
## Seconds it has lived: what its going and floating are timed by.
var _clock: float = 0.0
## The way it faces: 1 right, -1 left.
var _facing: int = 1
## The way it is drawn facing this frame (a habit may turn it about).
var _drawn_facing: int = 1
var _moving: bool = false
var _part: StringName = &""


## The figure of pet [param id], its habits timed from [param seed_value]; null, with an error,
## for a pet with no figure.
static func create(id: StringName, seed_value: int) -> PetFigure:
	var path: StringName = SCRIPTS.get(id, &"")
	var script: GDScript = load(path) if not path.is_empty() else null
	if script == null:
		push_error("PetFigure: no figure for pet '%s'" % id)
		return null
	var figure: PetFigure = script.new()
	figure._setup(id, seed_value)
	return figure


## The part shown now.
func part_shown() -> StringName:
	return _part


## Which way it is drawn facing: 1 right, -1 left.
func facing_drawn() -> int:
	return _drawn_facing


## Faces [param facing] (1 right, -1 left) from now on.
func face(facing: int) -> void:
	_facing = 1 if facing >= 0 else -1


## True while it plays its help.
func is_acting() -> bool:
	return _act_time >= 0.0


## Plays its help: a leap, a flare or a dart, over [constant ACT_SECONDS].
func act() -> void:
	_act_time = 0.0
	_habit_time = -1.0


## Stops whatever it plays (a habit, a help): seen late, it is simply at rest.
func calm() -> void:
	_act_time = -1.0
	_habit_time = -1.0


## Moves it on by [param delta] real seconds, going ([param moving]) or not, and poses it.
func advance(delta: float, moving: bool) -> void:
	_clock += delta
	_moving = moving
	if _act_time >= 0.0:
		_act_time += delta
		if _act_time >= ACT_SECONDS:
			_act_time = -1.0
	if moving or sitting or _act_time >= 0.0:
		_habit_time = -1.0
		_habit_in = maxf(_habit_in, HABIT_GAP.x)
	elif _habit_time >= 0.0:
		_habit_time += delta
		if _habit_time >= _habit_length():
			_habit_time = -1.0
	else:
		_habit_in -= delta
		if _habit_in <= 0.0:
			habits += 1
			_habit_time = 0.0
			_habit_in = _rng.randf_range(HABIT_GAP.x, HABIT_GAP.y)
			_habit_begun()
	_drawn_facing = _facing
	_pose()


func _setup(id: StringName, seed_value: int) -> void:
	pet_id = id
	name = "Pet"
	_rng.seed = hash([seed_value, String(id)])
	_habit_in = _rng.randf_range(HABIT_GAP.x, HABIT_GAP.y)
	_sheet = PixelSheet.load_sheet(Content.pet(id).sheet())
	z_index = World.DEEPGLOW_Z
	z_as_relative = false
	visibility_layer |= WorldGlow.LAYER
	body = Sprite2D.new()
	body.name = "Body"
	body.centered = false
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.visibility_layer |= WorldGlow.LAYER
	add_child(body)
	_pose()


## Poses the figure for this frame: a pet's script shows a part ([method _show]) from what it is
## doing ([method _going], [method _resting_in], [method _helping], [member sitting]).
func _pose() -> void:
	if _sheet != null:
		_show(StringName(_sheet.part_names[0]), Vector2.ZERO)


## How long the pet's habit plays, in seconds.
func _habit_length() -> float:
	return 1.0


## Called as a habit begins.
func _habit_begun() -> void:
	pass


## True while it goes somewhere.
func _going() -> bool:
	return _moving


## Seconds into the habit playing, or -1 while it plays none.
func _resting_in() -> float:
	return _habit_time


## How far through its help it is, 0 to 1, or -1 while it helps nobody.
func _helping() -> float:
	return _act_time / ACT_SECONDS if _act_time >= 0.0 else -1.0


## Seconds it has lived.
func _time() -> float:
	return _clock


## Where on the world's effects layer the point [param offset] from its feet is (x toward the
## way it is drawn facing).
func _at(offset: Vector2) -> Vector2:
	var parent: Node2D = get_parent() as Node2D
	var origin: Vector2 = position + (parent.position if parent != null else Vector2.ZERO)
	return origin + Vector2(offset.x * _drawn_facing, offset.y)


## Shows part [param part] with its pivot on the figure's feet, moved by [param lift] (up is
## negative), mirrored when drawn facing left.
func _show(part: StringName, lift: Vector2) -> void:
	if _sheet == null:
		return
	if part != _part:
		_part = part
		body.texture = _sheet.part(part)
	lifted = lift
	var pivot: Vector2i = _sheet.part_pivot(part)
	var left: bool = _drawn_facing < 0
	body.flip_h = left
	var x: float = -float(_sheet.size.x - 1 - pivot.x) if left else -float(pivot.x)
	body.position = Vector2(x + lift.x * _drawn_facing, -float(pivot.y) + lift.y).round()
