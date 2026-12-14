class_name FightNumbers
extends RefCounted
## The damage and heal numbers of a fight. A blow or a heal is shown in a new number over its
## target, started where its whole path is clear of the numbers showing ([NumberPlace]), or in a
## number already showing there: one of its kind, colour and size not yet
## [constant JOIN_SECONDS] old takes its amount unless, grown, its path would clash with another
## number's; and when no step is clear (or at [constant CombatEffects.MAX_NUMBERS]) the newest of
## its kind and colour over that target does, clash or not ([member FxText.crowded]).
## A number that takes an amount pops ([member FxText.grown_at]). Only a blow whose target has no
## such number and no room is shown in none: it is counted in [member lost].
##
## [CombatEffects] holds it ([member CombatEffects.numbers]) and asks it for each blow's and
## heal's number. Joining looks only at the numbers in the pool, which it reads once a blow.

## A blow joins a number of its kind, colour and size over its target younger than this.
const JOIN_SECONDS: float = 0.15
## Seconds a number that took an amount is drawn a font multiple larger.
const POP_SECONDS: float = 0.08

## Blows and heals it was asked to number.
var asked: int = 0
## Of those, the ones shown in no number.
var lost: int = 0

var _fx: CombatEffects
var _world: World
## Shared with the combat effects, so what they throw goes on as one sequence.
var _rng: RandomNumberGenerator
## The part of the world on screen now.
var _view: Callable


## Call once, before the first number: numbers are made through [param fx] on [param world],
## drifting by [param rng], and kept inside what [param view] answers while their target is.
func setup(fx: CombatEffects, world: World, rng: RandomNumberGenerator, view: Callable) -> void:
	_fx = fx
	_world = world
	_rng = rng
	_view = view


## Shows [param amount] of [param kind] ([code]&"damage"[/code] or [code]&"heal"[/code]) over
## [param target_id] in [param color_name], a crit's number if [param crit]: in a new number, or
## added to one showing over that target.
func show_number(
	target_id: int, amount: int, kind: StringName, color_name: StringName, crit: bool
) -> void:
	asked += 1
	var color: Color = UiColours.colour(color_name)
	var factor: int = CombatEffects.CRIT_SCALE if crit else CombatEffects.NUMBER_SCALE
	var showing: Array[FxText] = _fx.texts()
	var count: int = 0
	var fresh: FxText = null
	var newest: FxText = null
	for text: FxText in showing:
		if text.kind != &"damage" and text.kind != &"heal":
			continue
		count += 1
		if text.over_id != target_id or text.kind != kind or text.color != color:
			continue
		newest = text
		if text.scale_factor == factor and text.age < JOIN_SECONDS:
			fresh = text
	if fresh != null and _joined_clear(fresh, amount, showing):
		return
	var target: CharacterSprite = _world.character(target_id) if _world != null else null
	if target != null and count < CombatEffects.MAX_NUMBERS:
		if _placed(target_id, target, amount, kind, color, factor, showing):
			return
	if newest != null:
		_join(newest, amount)
		newest.crowded = true
		return
	lost += 1


## How many numbers are showing.
func live() -> int:
	if _fx == null:
		return 0
	var count: int = 0
	for text: FxText in _fx.texts():
		if text.kind == &"damage" or text.kind == &"heal":
			count += 1
	return count


## A new number over [param target], placed so its whole path stays clear of [param showing]
## and on screen, and shown: false, and nothing shown, when no step is clear.
func _placed(
	target_id: int,
	target: CharacterSprite,
	amount: int,
	kind: StringName,
	color: Color,
	factor: int,
	showing: Array[FxText]
) -> bool:
	var height: float = SpriteBounds.height_on(target, CombatEffects.NUMBER_HEIGHT)
	var base: Vector2 = target.position + Vector2(0, -roundf(height))
	var number: FxText = _fx.new_text(kind)
	number.over_id = target_id
	number.amount = amount
	number.scale_factor = factor
	number.text = _words(number)
	number.color = color
	# A crit is drawn over every other number.
	var crit: bool = factor > CombatEffects.NUMBER_SCALE
	number.z_index = 1 if crit else 0
	number.life = CombatEffects.CRIT_LIFE if crit else CombatEffects.NUMBER_LIFE
	number.gravity = CombatEffects.NUMBER_GRAVITY
	var drift: float = _rng.randf_range(0.4, 1.0) * CombatEffects.NUMBER_DRIFT
	var lean: float = -1.0 if _rng.randi_range(0, 1) == 0 else 1.0
	var view: Rect2 = _view.call()
	var leap: float = CombatEffects.NUMBER_LEAP
	if NumberPlace.place(number, base, leap, drift, lean, target.position, view, showing):
		_fx.show_text(number)
		return true
	number.free()
	return false


## [param number] takes [param amount] if, grown, its path stays clear of the other numbers in
## [param showing] ([method NumberPlace.clashes]); false, its amount and words untouched, otherwise.
func _joined_clear(number: FxText, amount: int, showing: Array[FxText]) -> bool:
	var text: String = number.text
	var grown_at: float = number.grown_at
	_join(number, amount)
	if not NumberPlace.clashes(number, showing):
		return true
	number.amount -= amount
	number.text = text
	number.grown_at = grown_at
	return false


## [param number] takes [param amount] where it is, with the life it has left, and pops.
func _join(number: FxText, amount: int) -> void:
	number.amount += amount
	number.text = _words(number)
	number.grown_at = number.age


## What [param number] shows: its amount, a heal's with a +, a crit's with a !.
static func _words(number: FxText) -> String:
	if number.kind == &"heal":
		return "+%d" % number.amount
	return str(number.amount) + ("!" if number.scale_factor > CombatEffects.NUMBER_SCALE else "")
