class_name MonsterBody
extends RefCounted
## What a monster's script ([MonsterMoves]) reads and writes each frame. Places are in the sheet's
## pixels from the feet (the pivot pixel's top-left corner), as the sheet faces: +x is forward;
## the sprite's Mirror turns them to face the monster's way.

## The mock-up's clock: 2.0 as the blow lands, from [code]2.0 - lead()[/code] through the wind-up,
## on in the game's seconds after it until the tail has passed; 0 with no attack.
var u: float = 0.0
## The monster's own seconds at the game's speed, started at a point of its own.
var t: float = 0.0
## Seconds since its last blow landed, in the game's seconds; INF before its first. Runs on
## through a stun.
var struck: float = INF
## The game's seconds since the last pose.
var delta: float = 0.0
## True while [member u] is not 0.
var attacking: bool = false
## The area it stands in, and that area's light.
var area: StringName = &""
var light: DeepglowTone
## Set by its [MonsterLife] for a script that hangs from it (the spider's): how many pixels above
## its feet the ceiling over it is, as its room is drawn; INF where it stands in no room a [World]
## shows.
var ceiling: float = INF
## Written by a script; reset before each pose. A shift in pixels, a lean in degrees (positive tips
## the top forward) and a squash, all about the feet; and the drawn frame shown.
var shift: Vector2 = Vector2.ZERO
var lean: float = 0.0
var squash: Vector2 = Vector2.ONE
var frame: int = 0

## Per part, its turn in degrees about its pivot and its nudge in pixels, as last posed.
var turns: Dictionary[StringName, float] = {}
var nudges: Dictionary[StringName, Vector2] = {}

var _life: MonsterLife
var _pivots: Dictionary[StringName, Vector2i] = {}
var _sheet_pivot: Vector2i = Vector2i.ZERO
var _hover: float = 0.0


## The body of [param life], drawn from [param sheet], floating [param hover] pixels up.
func _init(life: MonsterLife = null, sheet: PixelSheet = null, hover: float = 0.0) -> void:
	_life = life
	_hover = hover
	if sheet == null:
		return
	_sheet_pivot = sheet.pivot
	for part_name: String in sheet.part_names:
		_pivots[StringName(part_name)] = sheet.part_pivot(StringName(part_name))


## Turns part [param part_name] by [param turn] degrees about its pivot (positive tips it forward)
## and nudges it by [param nudge] pixels.
func part(part_name: StringName, turn: float, nudge: Vector2 = Vector2.ZERO) -> void:
	var turned: float = turns[part_name] if turns.has(part_name) else 0.0
	var nudged: Vector2 = nudges[part_name] if nudges.has(part_name) else Vector2.ZERO
	turns[part_name] = turned + turn
	nudges[part_name] = nudged + nudge


## Sheds one [param bit] at [param at] moving at [param velocity] pixels a second (both as the
## sheet faces, from the feet) for [param life] of the game's seconds. Nothing begins while the
## world catches up, or while the monster is hidden or off screen.
func shed(bit: MonsterMoves.Bit, at: Vector2, velocity: Vector2, life: float) -> void:
	if _life != null:
		_life.shed(bit, at, velocity, life)


## A sheet pixel of a part, as it stands now (turned, nudged, leaned, squashed, shifted and
## floated), from the feet, as the sheet faces: the whole pixel its middle lands in.
func at_pixel(part_name: StringName, pixel: Vector2i) -> Vector2:
	var own: Vector2i = _pivots[part_name] if _pivots.has(part_name) else _sheet_pivot
	var pivot: Vector2 = Vector2(own) + Vector2(0.5, 0.5)
	var nudge: Vector2 = nudges[part_name] if nudges.has(part_name) else Vector2.ZERO
	var turn: float = turns[part_name] if turns.has(part_name) else 0.0
	var point: Vector2 = Vector2(pixel) + Vector2(0.5, 0.5)
	var turned: Vector2 = pivot + nudge.round() + (point - pivot).rotated(deg_to_rad(turn))
	return (figure() * (turned - Vector2(_sheet_pivot))).floor()


## How many bits it has now.
func bits() -> int:
	return _life.bits.count() if _life != null else 0


## The figure's transform from the feet: the shift (in whole pixels) and the float, the lean and
## the squash about the bottom middle of the pivot pixel.
func figure() -> Transform2D:
	var feet := Vector2(0.5, 1.0)
	var body := Transform2D(deg_to_rad(lean), squash, 0.0, Vector2.ZERO)
	return Transform2D(0.0, shift.round() + Vector2(0.0, -_hover) + feet - body * feet) * body


## Its pose (shift, lean, squash, turns and nudges) kept apart, to ease from.
func copy() -> MonsterBody:
	var made := MonsterBody.new(_life, null, _hover)
	made.shift = shift
	made.lean = lean
	made.squash = squash
	made.turns = turns.duplicate()
	made.nudges = nudges.duplicate()
	return made


## The pose [param share] of the way from [param from] to its own (shift, lean, squash, turns and
## nudges); its frame stays its own.
func ease_from(from: MonsterBody, share: float) -> void:
	shift = from.shift.lerp(shift, share)
	lean = lerpf(from.lean, lean, share)
	squash = from.squash.lerp(squash, share)
	for key: StringName in from.turns:
		turns[key] = lerpf(from.turns[key], turns[key] if turns.has(key) else 0.0, share)
	for key: StringName in from.nudges:
		var own: Vector2 = nudges[key] if nudges.has(key) else Vector2.ZERO
		nudges[key] = from.nudges[key].lerp(own, share)


## Back to rest, before a pose.
func reset() -> void:
	shift = Vector2.ZERO
	lean = 0.0
	squash = Vector2.ONE
	frame = 0
	turns.clear()
	nudges.clear()
