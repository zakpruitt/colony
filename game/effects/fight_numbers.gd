class_name FightNumbers
extends RefCounted
## The damage and heal numbers of a fight. A blow or a heal is shown in a new number over its
## target, started where its whole path is clear of the numbers showing ([NumberPlace]), or in a
## number already showing there: one of its kind and colour not yet [constant JOIN_SECONDS] old
## takes its amount unless, grown, its path would clash with another number's; and when no step is
## clear (or at [constant CombatEffects.MAX_NUMBERS]) the newest of its kind and colour over that
## target does, clash or not ([member FxText.crowded]).
## A number that takes an amount pops ([member FxText.grown_at]). Only a blow whose target has no
## such number and no room is shown in none: it is counted in [member lost].
##
## Of the critical hits' numbers that show, one at most is large, the one that says the most: so
## the names and the other numbers have their room also where half of all hits are critical. One
## that comes and says more than every other, or does so with what it takes, has the size from the
## one that had it; one that does not is of the others' size.
##
## A new number keeps clear of the abilities' names too while there is a step that does; with none
## it may cross a name, never another number nor a big word ([member big_words]).
##
## [CombatEffects] holds it ([member CombatEffects.numbers]) and asks it for each blow's and
## heal's number. Joining looks only at the numbers in the pool, which it reads once a blow, and
## measures no words: a grown number's box comes from its characters' widths.

## A blow joins a number of its kind and colour over its target younger than this.
const JOIN_SECONDS: float = 0.15
## Seconds a number that took an amount is drawn a font multiple larger.
const POP_SECONDS: float = 0.08
## Reserve the row of status marks above a fighter for the fight itself.
const HEADROOM: float = 9.0
## Leave the largest, longest accents to crits and joins in a busy fight.
const BUSY: int = 6
## How far either side of a number's place, and above it, a big word is one it must get past.
const BESIDE: Vector2 = Vector2(48, 60)
const BUSY_LIFE: float = 0.52
## Every character a number is written in ([method _words]).
const CHARACTERS: String = "0123456789,.kM+!"

## Blows and heals it was asked to number over a target the world shows: one on a target with no
## sprite is numbered nowhere and counted in neither.
var asked: int = 0
## Of those, the ones shown in no number.
var lost: int = 0
## The big words showing, for every effect that makes one or keeps off them.
var big_words := BigWords.new()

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
	big_words.setup(world.camera, fx.screen_middle)
	# Each character's width is kept from here on, so no fight stops to measure one.
	FxText.width_of(CHARACTERS, PixelText.SIZE)


## Shows [param amount] of [param kind] ([code]&"damage"[/code] or [code]&"heal"[/code]) over
## [param target_id] in [param color_name], a crit's number if [param crit]: in a new number, or
## added to one showing over that target.
func show_number(
	target_id: int, amount: int, kind: StringName, color_name: StringName, crit: bool
) -> void:
	var target: CharacterSprite = _world.character(target_id) if _world != null else null
	if target == null:
		return
	asked += 1
	var color: Color = UiColours.colour(color_name)
	big_words.settle()
	var showing: Array[FxText] = _fx.texts()
	big_words.join(showing)
	var count: int = 0
	var fresh: Array[FxText] = []
	var newest: FxText = null
	for text: FxText in showing:
		if text.kind != &"damage" and text.kind != &"heal":
			continue
		count += 1
		if text.over_id != target_id or text.kind != kind or text.color != color:
			continue
		newest = text
		if text.age < JOIN_SECONDS:
			fresh.append(text)
	# The newest first; trying one measures no words ([method FxText.rects_grown]).
	for index: int in range(fresh.size() - 1, -1, -1):
		if _joined_clear(fresh[index], amount, showing):
			return
	if count < CombatEffects.MAX_NUMBERS:
		if _placed(target_id, target, amount, kind, color, crit, showing, count >= BUSY):
			return
	if newest != null:
		_join(newest, amount, _words(newest, newest.amount + amount), showing)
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


## A new number over [param target], a critical hit's if [param crit], placed so its whole path
## stays clear of [param showing] and on screen, and shown: false, and nothing shown, when no step
## is clear.
func _placed(
	target_id: int,
	target: CharacterSprite,
	amount: int,
	kind: StringName,
	color: Color,
	crit: bool,
	showing: Array[FxText],
	busy: bool
) -> bool:
	var height: float = SpriteBounds.height_on(target, CombatEffects.NUMBER_HEIGHT)
	var base: Vector2 = target.position + Vector2(0, -roundf(height) - HEADROOM)
	var number: FxText = _fx.new_text(kind)
	number.over_id = target_id
	number.critical = crit
	number.amount = amount
	var large: bool = _says_the_most(number, amount, showing)
	number.scale_factor = CombatEffects.CRIT_SCALE if large else CombatEffects.NUMBER_SCALE
	number.text = _words(number, amount)
	number.color = color
	number.life = CombatEffects.CRIT_LIFE if large else CombatEffects.NUMBER_LIFE
	if busy and not large:
		number.pops = false
		number.life = BUSY_LIFE
	number.gravity = CombatEffects.NUMBER_GRAVITY
	var drift: float = _rng.randf_range(0.4, 1.0) * CombatEffects.NUMBER_DRIFT
	var lean: float = -1.0 if _rng.randi_range(0, 1) == 0 else 1.0
	var view: Rect2 = _view.call()
	var feet: Vector2 = target.position
	if not big_words.showing.is_empty() and view.has_point(feet):
		# The band moves what is outside it, a big word's place or not: a path keeps inside it.
		var band: Rect2 = big_words.band.intersection(view)
		feet = feet.clamp(band.position, band.end - Vector2.ONE)
		view = band.grow(NumberPlace.SCREEN_MARGIN)
	var near := Rect2(base - BESIDE, Vector2(2.0 * BESIDE.x, BESIDE.y))
	var beside: bool = big_words.covered(near) > 0.0
	var leap: float = CombatEffects.NUMBER_LEAP
	var names: Array[FxText] = []
	names.assign(_world.fx.nodes(&"ability_name"))
	var clear: bool = false
	if not names.is_empty():
		names.append_array(showing)
		clear = NumberPlace.place(number, base, leap, drift, lean, feet, view, names, beside)
	if not clear:
		clear = NumberPlace.place(number, base, leap, drift, lean, feet, view, showing, beside)
	if clear:
		if large:
			_make_large(number, showing)
		_fx.show_text(number)
		return true
	number.free()
	return false


## [param number] takes [param amount] if, grown ([method _join]), its path stays clear of the other
## numbers in [param showing] ([method NumberPlace.clashes]); false, and nothing about it changed,
## otherwise. What it keeps of its path is not worked out again for a join that does not happen.
func _joined_clear(number: FxText, amount: int, showing: Array[FxText]) -> bool:
	var words: String = _words(number, number.amount + amount)
	var was: int = number.scale_factor
	if _says_the_most(number, number.amount + amount, showing):
		number.scale_factor = CombatEffects.CRIT_SCALE
	if NumberPlace.clashes(number, words, showing):
		number.scale_factor = was
		return false
	_join(number, amount, words, showing)
	return true


## [param number] takes [param amount] where it is, with the life it has left, and pops, showing
## [param words] for the sum; large from now on if that says the most in [param showing].
func _join(number: FxText, amount: int, words: String, showing: Array[FxText]) -> void:
	number.amount += amount
	number.text = words
	number.grown_at = number.age
	if _says_the_most(number, number.amount, showing):
		_make_large(number, showing)


## Whether [param number] is a critical hit's and says more with [param amount] than every other
## such number in [param showing].
static func _says_the_most(number: FxText, amount: int, showing: Array[FxText]) -> bool:
	if not number.critical:
		return false
	for other: FxText in showing:
		if other.critical and other != number and other.amount >= amount:
			return false
	return true


## [param number] is the large one from now on, drawn over every other: the critical hits' numbers
## in [param showing] go on at the others' size.
static func _make_large(number: FxText, showing: Array[FxText]) -> void:
	for other: FxText in showing:
		if other.critical:
			other.scale_factor = CombatEffects.NUMBER_SCALE
			other.z_index = 0
	number.scale_factor = CombatEffects.CRIT_SCALE
	number.z_index = 1


## What [param number] shows for [param amount]: grouped or shortened as the purse is
## ([method UiFormat.short_count]), a heal's with a +, a crit's with a !.
static func _words(number: FxText, amount: int) -> String:
	var written: String = UiFormat.short_count(amount)
	if number.kind == &"heal":
		return "+" + written
	return written + ("!" if number.critical else "")
