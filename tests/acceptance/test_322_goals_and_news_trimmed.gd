extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/322-goals-and-news-trimmed/spec.md, R1 to R5 (R6 moves comments).
##
## Quests passed and ranks reached are told as events of the test's own, so each comes when it is
## wanted.

const SEED: int = 322
const NOBODY: String = "Nobody is a "
const NEXT_RANK: String = " more to "


## A game whose heroes are all at [param level], past the one they learn their skill at, with no
## talent point to spend.
func _grown(level: int = 6) -> Simulation:
	var sim := Simulation.new(SEED)
	for hero: Hero in sim.party.heroes:
		raise(hero, level)
		_spend_talents(hero)
	return sim


## The world tells of an event of [param kind] about [param skill], then the HUD has a frame.
func _tell_of(
	kind: SimEvent.Kind, skill: StringName, amount: int, size: QuestDef.Size = QuestDef.Size.PLAIN
) -> void:
	var place: int = Content.microskill_ids().find(skill)
	var told := SimEvent.new(kind, _sim.tick, 0, place, amount)
	told.grade = size
	_world.sim_event.emit(told)
	_hud.advance(STEP)


## A grand quest is passed for want of [param skill].
func _pass_grand(skill: StringName) -> void:
	_tell_of(
		SimEvent.Kind.QUEST_MISSED, skill, Content.microskill_ids().find(skill), QuestDef.Size.GRAND
	)


## Practice at [param skill] goes up to [param practice], and each rank reached is told.
func _train_to(skill: StringName, practice: int) -> void:
	var ranks: SkillRanks = _sim.party.skills
	for rank: int in ranks.train(skill, practice - ranks.practice(skill)):
		_tell_of(SimEvent.Kind.SKILL_RANKED, skill, rank)
	_hud.advance(STEP)


## Where the first of [param sentences] with [param words] in it is, or -1.
static func _first_with(words: String, sentences: Array[String]) -> int:
	for i: int in sentences.size():
		if sentences[i].contains(words):
			return i
	return -1


## The sentence of every goal that applies now, shown or not, in order.
func _applying() -> Array[String]:
	var all: Array[String] = []
	for goal: Goals.Goal in _hud.goals.applicable():
		all.append(goal.sentence)
	return all


func _away_words(report: AwayReport) -> Array[String]:
	var told: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(report, _sim.party):
		told.append(row.text())
	return told


# --- R1 ------------------------------------------------------------------------


func test_r1_skill_goals_come_last() -> void:
	_make_hud(_grown(40))
	var goals: Goals = _hud.goals
	assert_not_null(Goals.trainee(_sim.party), "setup: a hero to train")
	# Two on one skill, so the skill nobody carries has its goal.
	_sim.set_skill(hero_of(_sim.party, &"rogue").id, hero_of(_sim.party, &"knight").skill)
	_pass_grand(&"lockpicker")
	_sim.party.gold = Goals.cheapest_upgrade(_sim)
	_hud.advance(STEP)
	assert_eq(goals.count(), Goals.MOST)
	assert_has(goals.lines(), "Train a hero")
	assert_has(goals.lines(), "Buy an upgrade")
	assert_eq(_first_with(NEXT_RANK, goals.lines()), -1, "%s" % [goals.lines()])
	assert_eq(_first_with(NOBODY, goals.lines()), -1, "%s" % [goals.lines()])

	# The Camp's goal, still saved for, was the last of the list: they stand after it too.
	for area: StringName in Content.area_ids():
		_sim.expedition.travel.open[area] = true
	var all: Array[Goals.Goal] = goals.applicable()
	var last: int = all.size() - 1
	assert_eq(all[last - 2].kind, Goals.Kind.CAMP, "%s" % [_applying()])
	assert_string_contains(all[last - 1].sentence, NEXT_RANK)
	assert_string_contains(all[last].sentence, NOBODY)


# --- R2 ------------------------------------------------------------------------


func test_r2_nobody_carries_only_when_one_can_change() -> void:
	_make_hud(_grown())
	var goals: Goals = _hud.goals
	var rogue: Hero = hero_of(_sim.party, &"rogue")
	var skills: Array[StringName] = []
	for hero: Hero in _sim.party.heroes:
		assert_does_not_have(skills, hero.skill, "setup: four skills apart")
		skills.append(hero.skill)
	assert_does_not_have(skills, &"trapspotter", "setup: the one nobody carries")
	for i: int in 10:
		_pass_grand(&"trapspotter")
	assert_eq(_first_with(NOBODY, _applying()), -1, "four apart: %s" % [_applying()])

	# Two on one skill: one of them could change. What was passed before counts.
	var own: StringName = rogue.skill
	_sim.set_skill(rogue.id, hero_of(_sim.party, &"knight").skill)
	_hud.advance(STEP)
	assert_ne(
		_first_with("Nobody is a Trapspotter: 10 quests passed", goals.lines()),
		-1,
		"two on one skill: %s" % [goals.lines()]
	)
	_sim.set_skill(rogue.id, own)
	_hud.advance(STEP)
	assert_eq(_first_with(NOBODY, goals.lines()), -1, "apart again: %s" % [goals.lines()])

	# A click opens one of the two who share a skill: the missing skill's natural...
	var mage: Hero = hero_of(_sim.party, &"mage")
	_sim.set_skill(mage.id, own)
	_sim.set_skill(hero_of(_sim.party, &"knight").id, &"trapspotter")
	_pass_grand(&"runereader")
	_assert_nobody_opens(mage, "the natural, though the Rogue is before it")
	# ...or, when the natural is not one of them, the first.
	_pass_grand(&"strongarm")
	_pass_grand(&"strongarm")
	_assert_nobody_opens(rogue, "not the Knight, whose skill nobody shares")

	# Heroes below the level they learn at share nothing yet, whatever they will learn.
	_make_hud(Simulation.new(SEED))
	var knight: Hero = hero_of(_sim.party, &"knight")
	rogue = hero_of(_sim.party, &"rogue")
	_sim.set_skill(rogue.id, knight.skill)
	_pass_grand(&"trapspotter")
	assert_eq(_first_with(NOBODY, _applying()), -1, "none learned: %s" % [_applying()])
	raise(rogue, 6)
	assert_eq(_first_with(NOBODY, _applying()), -1, "one learned: %s" % [_applying()])
	raise(knight, 6)
	assert_ne(_first_with(NOBODY, _applying()), -1, "both learned: %s" % [_applying()])


## The goal for the skill nobody carries shows, and a click on it opens [param hero]'s window.
func _assert_nobody_opens(hero: Hero, what: String) -> void:
	var at: int = _first_with(NOBODY, _hud.goals.lines())
	assert_ne(at, -1, "%s: %s" % [what, _hud.goals.lines()])
	_hud.goals.press(at)
	assert_eq(_hud.hero_windows.open_ids(), [hero.id] as Array[int], what)
	_hud.hero_windows.close_all()
	_hud.advance(STEP)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_celebration_rebuilds_nothing() -> void:
	_make_hud(_grown())
	var goals: Goals = _hud.goals
	_train_to(&"lockpicker", 9)
	var at: int = _first_with("Lockpicker: 1 more to Apprentice", goals.lines())
	assert_ne(at, -1, "setup: %s" % [goals.lines()])
	if at < 0:
		return
	_train_to(&"lockpicker", 10)
	assert_true(goals.is_finished(at), "it celebrates")
	var flash: float = goals.flash(at)
	assert_gt(flash, 0.0, "flashing")

	var built: int = Goals.built
	var worded: int = WindowText.changes
	for i: int in 60:
		_hud.advance(STEP)
	assert_true(goals.is_finished(at), "a second on, still")
	assert_eq(goals.flash(at), 0.0, "its flash ran out")
	var label: Label = _hud.goals_view.rows[at].sentence_label
	assert_eq(
		label.get_theme_color(&"font_color"), UiColours.colour(UiColours.GOLD), "gold, as it was"
	)
	assert_eq(Goals.built, built, "no goal built")
	assert_lte(WindowText.changes - worded, 1, "nothing but that colour set")

	# Something they read changes: read again, and the celebration goes on.
	_sim.party.skills.train(&"mender", 1)
	_hud.advance(STEP)
	assert_gt(Goals.built, built, "read again")
	assert_true(goals.is_finished(at), "still celebrating")
	built = Goals.built
	_hud.advance(STEP)
	assert_eq(Goals.built, built, "and still again")

	# It ends on time, and the next takes its place.
	_hud.advance(Goals.CELEBRATE_SECONDS - 1.0 - STEP * 4.0)
	assert_true(goals.is_finished(at), "not a moment sooner")
	assert_eq(Goals.built, built, "nothing until it ends")
	_hud.advance(STEP * 4.0)
	assert_false(goals.is_finished(at), "over")
	assert_gt(Goals.built, built, "read as it ended")
	assert_ne(_first_with(NEXT_RANK, goals.lines()), -1, "the next: %s" % [goals.lines()])


# --- R4 ------------------------------------------------------------------------


func test_r4_a_rank_is_told_once() -> void:
	const REACHED: String = "Lockpicker reached Apprentice"
	_make_hud(_grown())
	_train_to(&"lockpicker", 9)
	assert_ne(_first_with("Lockpicker: 1 more", _hud.goals.lines()), -1, "setup: its goal shows")
	var journal: Journal = _hud.journal
	var before: int = journal.count()
	_train_to(&"lockpicker", 10)
	assert_eq(journal.count(), before + 1, "one line: %s" % [journal.lines()])
	var said: Array[String] = []
	for i: int in journal.count():
		said.append(journal.sentence_of(i))
	assert_eq(said.count(REACHED), 1, "in the same words: %s" % [said])
	assert_has(_hud.goals.lines(), REACHED, "the goal")
	var report := AwayReport.new()
	report.skill_ranks.append(Vector2i(Content.microskill_ids().find(&"lockpicker"), 2))
	assert_has(_away_words(report), REACHED, "the away report")


# --- R5 ------------------------------------------------------------------------


func test_r5_no_empty_rows_in_the_report() -> void:
	_sim = _grown()
	var first: Hero = _sim.party.heroes[0]
	var second: Hero = _sim.party.heroes[1]
	var report := AwayReport.new()
	report.kills = 12
	report.levels_gained[first.id] = 1
	report.levels_gained[second.id] = 0
	var told: Array[AwayStory.Row] = AwayStory.rows(report, _sim.party)
	var levels: Array[String] = []
	for row: AwayStory.Row in told:
		assert_ne(row.label, "Wipes", "never wiped")
		if row.part == AwayStory.Part.HERO:
			levels.append(row.text())
	assert_eq(levels, ["%s +1 level" % first.def().display_name] as Array[String])

	report.wipes = 2
	assert_has(_away_words(report), "Wipes 2")
	var window := AwayWindow.new(report, _sim.party)
	add_child_autofree(window)
	assert_eq(window.portraits.size(), 1, "one hero on the page")
