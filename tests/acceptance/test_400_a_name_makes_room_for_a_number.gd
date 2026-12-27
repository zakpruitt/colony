extends CrowdedFightFixture
## Acceptance tests for specs/400-a-name-makes-room-for-a-number/spec.md, one per requirement but
## R3, a frame's cost: `dev.py perf` measures it, and the pull request says what it found.
##
## R1 follows one name frame by frame as a number is laid on it, then every name of a crowded fight.
## R2 counts the words of whole fights, as spec 296's test does, and lays one name under another.

const SEED: int = 7
const ROGUE: int = 2
## The seconds a name shows, those after which it gives way, and those of its last blinks.
const WHOLE: float = 1.2
const READ: float = 0.6
const LAST: float = 0.2
## Later than any name shows: a number laid then is laid on none.
const NEVER: float = 9.0
## How a name shows, a letter a frame: drawn, or in the dark half of a blink.
const DRAWN: String = "#"
const DARK: String = "."

## The furthest a name [method _follow] watched was from where its rise has it, in pixels.
var _off_its_rise: float = 0.0
## Per name of a fight, by its order: its age as last seen, whether it has lain over a number since
## it was read, and how many frames on end it has now, drawn whole.
var _ages: Dictionary[int, float] = {}
var _met: Dictionary[int, bool] = {}
var _stayed: Dictionary[int, int] = {}
## The names that went early.
var _early: Dictionary[int, bool] = {}

# --- R1 ------------------------------------------------------------------------


func test_r1_a_read_name_gives_way() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.HIT), "a fight begins")
	_check_shows("with nothing under it", _name_met(NEVER), WHOLE - LAST)
	_check_shows("a number over one of 0.5 s", _name_met(0.5), READ)
	_check_shows("a number over one of 0.7 s", _name_met(0.7), 0.7)
	_check_shows("a heal over one of 0.7 s", _name_met(0.7, NEVER, &"heal"), 0.7)
	_check_shows("a number gone before it was read", _name_met(0.2, 0.3), WHOLE - LAST)
	_check_shows("a number as it goes by itself", _name_met(1.1), WHOLE - LAST)
	assert_lte(_off_its_rise, 1.0, "it rises as it always did, to its last frame")

	# So does every name of a crowded fight, and the blows and heals told there have their numbers.
	var told: int = 0
	var lost: int = 0
	for seed_value: int in COUNTED_SEEDS.slice(0, 3):
		_ages.clear()
		_show(_grown(seed_value), true)
		_frame_parts.append(_judge_names.bind(seed_value).unbind(1))
		_count_crossings()
		told += _fx.numbers.asked
		lost += _fx.numbers.lost
	assert_gt(_early.size(), 3, "in crowded fights names go early")
	_nothing_wrong("names that went, or stayed, where they should not")
	assert_gt(told, 60, "beside many blows and heals")
	assert_lte(lost * 50, told, "which are shown in numbers")


func test_r1_one_used_again_starts_again() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.HIT), "a fight begins")
	var text: FxText = _name_alone()
	_follow(text, 0.7)
	_number_on(text.rect(), 0.3)
	assert_string_contains(_follow(text, 0.07), DARK, "a number sends it on its way")
	_name_over(KNIGHT)
	assert_same(_names_showing()[0], text, "its ability is used again")
	_check_shows("used again as it went", _follow(text), WHOLE - LAST)


func test_r1_only_a_number_moves_it() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.HIT), "a fight begins")
	var text: FxText = _name_alone()
	_number_on(text.rect(), NEVER, &"z")
	var number: FxText = _number_on(text.rect(), NEVER)
	var under: Vector2 = number.position
	number.start(under + Vector2(text.rect().end.x - number.rect().position.x + 2.0, 0))
	assert_false(number.rect().intersects(text.rect()), "setup: a word on it, a number beside it")
	var seen: String = _follow(text, 0.8)
	assert_false(seen.contains(DARK), "neither sends it on its way: " + seen)
	number.start(under)
	_check_shows("a number under the word", seen + _follow(text), 0.8)


## A number moves on before it is first drawn, and before it is drawn with a blow it has taken: a
## name goes from it only as a frame has shown it.
func test_r1_a_number_as_last_drawn() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.HIT), "a fight begins")
	var text: FxText = _name_alone()
	_follow(text, 0.7)
	var number: FxText = _number_on(text.rect(), NEVER)
	_fx.ability_effects.advance(0.0)
	assert_eq(text.life, WHOLE, "it stays while a number under it has not been drawn")
	_play_frame(false)
	number.grown_at = number.age
	_fx.ability_effects.advance(0.0)
	assert_eq(text.life, WHOLE, "nor grown by a blow since")
	_play_frame(false)
	_fx.ability_effects.advance(0.0)
	assert_lt(text.life, WHOLE, "and goes once a frame has shown it so")


## The name of an ability the Knight uses now, alone over the fight, as [method _follow] tells it
## from its first frame to its last, when a text of [param kind] is laid on it at [param at] seconds
## for [param lasting].
func _name_met(at: float, lasting: float = NEVER, kind: StringName = &"damage") -> String:
	var text: FxText = _name_alone()
	var seen: String = _follow(text, at)
	if _world.fx.has(text):
		_number_on(text.rect(), lasting, kind)
	return seen + _follow(text)


## Plays frames with no tick until [param text], a name over the Knight, has gone, or for
## [param seconds]: how it shows in each. Notes how far it is from where its rise has it.
func _follow(text: FxText, seconds: float = NEVER) -> String:
	var seen: String = ""
	var age: float = text.age
	for i: int in roundi(seconds / STEP):
		_play_frame(false)
		if not _world.fx.has(text):
			break
		seen += DRAWN if text.visible else DARK
		age += STEP
		var head: float = SpriteBounds.body_rect(_world.character(KNIGHT)).position.y
		var there: float = head - AbilityEffects.NAME_RAISE - AbilityEffects.NAME_DRIFT * age
		_off_its_rise = maxf(_off_its_rise, absf(text.position.y - there))
	return seen


## [param seen], a name's frames from its first to its last, is whole for [param whole] seconds and
## then blinks twice in its last ones, as every name goes.
func _check_shows(what: String, seen: String, whole: float) -> void:
	var told: String = "%s: %s" % [what, seen]
	assert_almost_eq(seen.find(DARK) * STEP, whole, 2.5 * STEP, "whole until then, " + told)
	assert_almost_eq(seen.length() * STEP, whole + LAST, 2.5 * STEP, "gone after, " + told)
	assert_eq(seen.split(DRAWN, false).size(), 2, "its last blinks, " + told)


## Notes in [member _wrong] each name of the fight of [param seed_value] that goes early and has
## lain over no number since it was read, or has been read and stays whole over one.
func _judge_names(seed_value: int) -> void:
	for text: FxText in _names_showing():
		var id: int = text.order
		if text.age < _ages.get(id, INF):  # new, or its ability used again
			_met[id] = false
			_stayed[id] = 0
		_ages[id] = text.age
		var read: bool = text.age >= READ
		var over: bool = _lies_on_a_number(text)
		_met[id] = _met[id] or (read and over)
		# A blink's bright half is three frames, or four as its seconds are rounded.
		_stayed[id] = _stayed[id] + 1 if read and over and text.visible else 0
		var told: String = "seed %d: %s, %.2f s old" % [seed_value, text.text, text.age]
		if _stayed[id] > 4 and text.age < WHOLE - LAST:
			_wrong.append(told + ", stays over a number")
		if not text.visible and text.age < WHOLE - LAST - STEP:
			_early[id] = true
			if not _met[id]:
				_wrong.append(told + ", goes with no number under it since it was read")


## Whether [param text] shares a pixel with a damage or heal number that is drawn.
func _lies_on_a_number(text: FxText) -> bool:
	for number: FxText in _texts(&"damage") + _texts(&"heal"):
		if number.visible and number.rect().intersects(text.rect()):
			return true
	return false


# --- R2 ------------------------------------------------------------------------


func test_r2_every_partys_fight_can_be_read() -> void:
	for classes: Array[StringName] in class_parties():
		_count_anew()
		for seed_value: int in COUNTED_SEEDS:
			_show(_grown(seed_value, classes), true)
			_count_crossings()
		var who: String = "-".join(PackedStringArray(classes))
		assert_gt(_looked, 100 * COUNTED_SEEDS.size(), "%s: names beside numbers" % who)
		assert_lte(
			_numbers_crossed * 10,
			_looked * 3,
			"%s: a name lies over a number in at most three frames of ten" % who
		)
		# Names part a pixel a frame: the longest in 39 fights of each of the game's parties was 0.30.
		assert_lte(_longest_crossed, 0.32, "%s: and over another name for a moment" % who)


## Names that have come up against one another part in that time: in the counted fights of a new
## game's four none do.
func test_r2_names_part() -> void:
	_show(Simulation.new(SEED), true)
	assert_true(_play_until(SimEvent.Kind.HIT), "a fight begins")
	var older: FxText = _name_alone()
	_name_over(ROGUE)
	var younger: FxText = _names_showing()[1]
	# Half a name under the other, as when their fighters walk into one another.
	var onto: Vector2 = older.rect().get_center() - younger.rect().get_center()
	younger.screen_offset += onto + Vector2(0, 5)
	var crossed: int = 0
	for i: int in roundi(READ / STEP):
		_play_frame(false)
		crossed += int(_covers(older, younger))
	assert_gt(crossed, 5, "setup: one lies over the other, and is not gone at a jump")
	assert_lte(crossed * STEP, 0.25, "they part")
