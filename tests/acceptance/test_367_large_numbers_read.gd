extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/367-large-numbers-read/spec.md, one per requirement.
##
## Each builds a World on a seeded simulation and the views on it, with their _process off, and
## tells the world events through World.sim_event.

const SEED: int = 1
const KNIGHT: int = 1
const ROGUE: int = 2
const CLERIC: int = 4
## An amount and how a blow's number writes it: grouped below ten thousand, shortened from there.
const WRITTEN: Dictionary[int, String] = {
	999: "999",
	1_344: "1,344",
	9_999: "9,999",
	10_000: "10.0k",
	14_540: "14.5k",
	1_234_567: "1.2M",
}


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	_frame_parts = [_fx.advance]


# --- Helpers -------------------------------------------------------------------


## Plays [param seconds] of frames with no tick, so what showed before is gone or older.
func _let_go(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0, STEP)


## The one number of [param kind] showing; the test fails, and null, unless there is just one.
func _one_number(kind: StringName, what: String) -> FxText:
	var found: Array[FxText] = _texts(kind)
	assert_eq(found.size(), 1, "%s: one number" % what)
	return found[0] if found.size() == 1 else null


## Tells one event and checks that the one number it shows reads [param words].
func _check_written(
	kind: SimEvent.Kind, target: int, amount: int, crit: bool, words: String
) -> void:
	_tell_now(kind, KNIGHT, target, amount, crit)
	var shown: StringName = &"heal" if kind == SimEvent.Kind.HEALED else &"damage"
	var number: FxText = _one_number(shown, words)
	if number != null:
		assert_eq(number.text, words, "%d as it is written" % amount)
		assert_eq(number.amount, amount, "%d is what it holds" % amount)
	_let_go(1.5)


## The journal's newest line for a [param quest] done that gave [param amount], of [param grade].
func _done_line(quest: StringName, amount: int, grade: int = 0) -> String:
	var event := SimEvent.new(
		SimEvent.Kind.QUEST_DONE, _sim.tick, KNIGHT, Content.quest_ids().find(quest), amount
	)
	event.grade = grade
	_world.sim_event.emit(event)
	return _hud.journal.ticker_text()


## Makes [member _sim] a game whose party, all at the level cap, is a step from a Rune Stone; false,
## and the test failed, if no seed has one.
func _stand_before_a_stone() -> bool:
	for seed_value: int in range(1, 200):
		_sim = Simulation.new(seed_value)
		var run: Expedition = _sim.expedition
		for room: LabyrinthChamber in _sim.labyrinth.level(2).chambers:
			if run.chambers.quest_in(2, room.index) != &"rune_stone":
				continue
			_hunting_on(2, 1)
			run.x = room.rect.position.x - 0.1
			for hero: Hero in _sim.party.heroes:
				set_level_keeping_health(hero, Hero.LEVEL_CAP)
				hero.health = hero.max_health()
			return true
	fail_test("no seed has a Rune Stone on stage 2")
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_a_blow_is_written_as_the_rest_are() -> void:
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	for amount: int in WRITTEN:
		var words: String = WRITTEN[amount]
		_check_written(SimEvent.Kind.HIT, monster, amount, false, words)
		_check_written(SimEvent.Kind.HIT, monster, amount, true, words + "!")
		_check_written(SimEvent.Kind.HEALED, KNIGHT, amount, false, "+" + words)


func test_r1_numbers_that_join_add_the_true_amounts() -> void:
	var monster: int = _monster()
	# 14,540 and 14,540: 29,080, where the shortened words would add up to 29.0k.
	for blow: int in 2:
		_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 14_540)
	var sum: FxText = _one_number(&"damage", "two blows")
	assert_eq(sum.amount if sum != null else 0, 29_080, "the sum of the true amounts")
	assert_eq(sum.text if sum != null else "", "29.0k", "shown the same way")
	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 20)
	assert_eq(sum.text if sum != null else "", "29.1k", "what the words left out is not lost")
	_let_go(1.5)

	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 999, true)
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 345, true)
	var crit: FxText = _one_number(&"damage", "two critical blows")
	assert_eq(crit.text if crit != null else "", "1,344!", "critical blows, across a thousand")
	_let_go(1.5)

	_tell_now(SimEvent.Kind.HEALED, CLERIC, KNIGHT, 9_000)
	_tell_now(SimEvent.Kind.HEALED, CLERIC, KNIGHT, 5_540)
	var heal: FxText = _one_number(&"heal", "two heals")
	assert_eq(heal.text if heal != null else "", "+14.5k", "heals, across ten thousand")


## The words are made as a number appears or grows: between, no frame touches them.
func test_r1_words_are_not_made_each_frame() -> void:
	_tell_now(SimEvent.Kind.HIT, KNIGHT, _monster(), 14_540)
	var number: FxText = _one_number(&"damage", "a blow")
	if number == null:
		return
	assert_eq(number.text, "14.5k")
	number.text = "marked"
	_let_go(0.3)
	assert_true(is_instance_valid(number) and number.age > 0.2, "the number has moved on")
	assert_eq(number.text, "marked", "frames leave its words as they are")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_cache_leaves_out_an_xp_of_nothing() -> void:
	var pay := CacheReader.Pay.new()
	pay.gold = 11_183
	pay.resource = &"embers"
	pay.resource_amount = 155
	assert_eq(SidePathWords.cache(pay), "Cache: +11,183 gold, +155 embers", "no XP, none said")
	pay.xp_each = 1_240
	assert_eq(
		SidePathWords.cache(pay),
		"Cache: +11,183 gold, +155 embers, 1,240 XP each",
		"XP that is something reads as it did"
	)
	pay.resource = &""
	pay.xp_each = 0
	assert_eq(SidePathWords.cache(pay), "Cache: +11,183 gold", "gold alone")


func test_r2_a_quest_leaves_out_an_xp_of_nothing() -> void:
	_add_hud()
	var words: String = QuestProps.DONE_WORDS[&"rune_stone"]
	assert_eq(_done_line(&"rune_stone", 0), words, "no XP: its words alone")
	assert_eq(
		_done_line(&"rune_stone", 0, QuestDef.Size.GRAND), "Grand runes read", "with its size"
	)
	assert_eq(_done_line(&"rune_stone", 1_240), words + ": 1,240 XP each", "XP that is something")
	assert_eq(_done_line(&"locked_chest", 1_200), "Chest opened: 1,200 gold", "gold as it was")


## At the level cap the event still tells what the quest is worth, though nobody is given it.
func test_r2_a_quest_at_the_level_cap() -> void:
	_add_hud()
	var words: String = QuestProps.DONE_WORDS[&"rune_stone"]
	for hero: Hero in _sim.party.heroes:
		set_level_keeping_health(hero, Hero.LEVEL_CAP)
	assert_eq(_done_line(&"rune_stone", 1_240), words, "all at the cap: its words alone")
	assert_eq(_done_line(&"locked_chest", 1_200), "Chest opened: 1,200 gold", "gold is still told")
	set_level_keeping_health(_sim.party.hero(ROGUE), Hero.LEVEL_CAP - 1)
	assert_eq(_done_line(&"rune_stone", 1_240), words + ": 1,240 XP each", "one still learns")


## The same as the game plays it: a Rune Stone worked by a party at the cap.
func test_r2_a_rune_stone_played_at_the_level_cap() -> void:
	if not _stand_before_a_stone():
		return
	_show(_sim, false, true)
	_add_hud()
	assert_true(_play_until(SimEvent.Kind.QUEST_DONE, LIMIT_TICKS_90_S), "the stone is read")
	var done: SimEvent = _of_kind(_events, SimEvent.Kind.QUEST_DONE)[0]
	assert_gt(done.amount, 0, "the event tells what the stone is worth")
	assert_eq(_of_kind(_events, SimEvent.Kind.XP_GAINED).size(), 0, "nobody is given any")
	var told: bool = false
	for line: String in _hud.journal.lines():
		assert_false(line.contains("XP each"), "no XP is told: %s" % line)
		told = told or line.to_lower().ends_with("runes read")
	assert_true(told, "the quest is told in its words alone")
