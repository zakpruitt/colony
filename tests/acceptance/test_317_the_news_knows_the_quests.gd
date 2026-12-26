extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/317-the-news-knows-the-quests/spec.md, one per requirement.
##
## Quests done and passed are told as events of the test's own, so each size comes when it is
## wanted; the practice is given to the simulation's own ranks, and a rank reached there.

const SEED: int = 317
const ROOMS: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720)]
const PLAIN: QuestDef.Size = QuestDef.Size.PLAIN
const FINE: QuestDef.Size = QuestDef.Size.FINE
const GRAND: QuestDef.Size = QuestDef.Size.GRAND
const NEEDS: String = "Nobody is a %s: %d quest%s passed"


func after_each() -> void:
	super()
	mouse_move(Vector2(-1000, -1000))


# --- Helpers -------------------------------------------------------------------


## A game whose heroes are all past the level they learn their skill at, with nothing to spend.
func _learned(level: int = 6) -> Simulation:
	var sim := Simulation.new(SEED)
	for hero: Hero in sim.party.heroes:
		raise(hero, level)
		_spend_talents(hero)
	return sim


static func _skill_at(id: StringName) -> int:
	return Content.microskill_ids().find(id)


## The quest that asks for skill [param id], by its place in the content.
static func _quest_for(id: StringName) -> int:
	var ids: Array[StringName] = Content.quest_ids()
	for i: int in ids.size():
		if Content.quest(ids[i]).microskill == id:
			return i
	return -1


static func _passed(skill: StringName, size: QuestDef.Size) -> SimEvent:
	var told := SimEvent.new(SimEvent.Kind.QUEST_MISSED, 0, -1, _quest_for(skill), _skill_at(skill))
	told.grade = size
	return told


static func _done(quest: StringName, size: QuestDef.Size, amount: int, hero: int) -> SimEvent:
	var place: int = Content.quest_ids().find(quest)
	var told := SimEvent.new(SimEvent.Kind.QUEST_DONE, 0, hero, place, amount)
	told.grade = size
	return told


## The world tells of [param event] now, and the HUD has a frame.
func _tell_and_step(event: SimEvent) -> void:
	event.tick = _sim.tick
	_world.sim_event.emit(event)
	_hud.advance(STEP)


## Practice at [param skill] up to [param practice], each rank it reaches told as the game does.
func _practise(skill: StringName, practice: int) -> void:
	var ranks: SkillRanks = _sim.party.skills
	for rank: int in ranks.train(skill, practice - ranks.practice(skill)):
		_tell_and_step(SimEvent.new(SimEvent.Kind.SKILL_RANKED, 0, 0, _skill_at(skill), rank))
	_hud.advance(STEP)


## Where the goal that begins with [param start] is, or -1.
func _starting(start: String) -> int:
	var lines: Array[String] = _hud.goals.lines()
	for i: int in lines.size():
		if lines[i].begins_with(start):
			return i
	return -1


func _click_goal(index: int) -> void:
	_click_at(UiFormat.on_screen(_hud.goals_view.rows[index]).get_center())


## The Hero page of [param hero], and no other hero's window, is open; then it is closed.
func _assert_hero_page(hero: Hero, what: String) -> void:
	var windows: HeroWindows = _hud.hero_windows
	assert_eq(windows.open_ids(), [hero.id] as Array[int], "%s: whose window" % what)
	if windows.is_open(hero.id):
		var page: int = windows.window_of(hero.id).pages.chosen()
		assert_eq(page, HeroWindow.Page.HERO, "%s: its Hero page" % what)
	windows.close_all()
	_hud.advance(STEP)


## Every label on show under [param root] stands inside [param bounds] with its words whole, and
## none is over another; one that scrolls, inside [param scroll] from side to side.
func _assert_words_fit(
	root: Control, bounds: Rect2, what: String, scroll: ScrollContainer = null
) -> void:
	var seen: Array[Label] = []
	for node: Node in root.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			seen.append(label)
	assert_gt(seen.size(), 0, "%s: words" % what)
	for i: int in seen.size():
		var at: Rect2 = seen[i].get_global_rect()
		var scrolls: bool = scroll != null and scroll.is_ancestor_of(seen[i])
		var inside: Rect2 = at
		if scrolls:
			inside.position.y = bounds.position.y
		assert_true(bounds.encloses(inside), "%s: '%s' %s in %s" % [what, seen[i].text, at, bounds])
		var needs: Vector2 = seen[i].get_minimum_size()
		assert_gte(at.size.y, needs.y - 0.5, "%s: '%s' whole" % [what, seen[i].text])
		for j: int in i:
			if scrolls != (scroll != null and scroll.is_ancestor_of(seen[j])):
				continue
			assert_false(
				at.grow(-0.5).intersects(seen[j].get_global_rect().grow(-0.5)),
				"%s: '%s' clear of '%s'" % [what, seen[i].text, seen[j].text]
			)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_goal_for_what_the_party_goes_without() -> void:
	_make_hud(_learned(), true, Vector2i.ZERO, true)
	var goals: Goals = _hud.goals
	# Two on one skill, or none could change (spec 322 R2).
	_sim.set_skill(hero_of(_sim.party, &"mage").id, hero_of(_sim.party, &"knight").skill)
	_hud.advance(STEP)
	assert_eq(_starting("Nobody"), -1, "nothing passed, no such goal")

	# Two passes are not enough, a third is: a fine one counts as one.
	_tell_and_step(_passed(&"trapspotter", PLAIN))
	_tell_and_step(_passed(&"trapspotter", FINE))
	assert_eq(_starting("Nobody"), -1, "two passed: %s" % [goals.lines()])
	_tell_and_step(_passed(&"trapspotter", PLAIN))
	var line: int = _line(NEEDS % ["Trapspotter", 3, "s"])
	assert_ne(line, -1, "three passed: %s" % [goals.lines()])
	if line < 0:
		return
	assert_eq(goals.detail(line), "", "none of them grand")
	assert_string_contains(goals.hint(line), "Trapspotter")
	# Nobody going down is a natural at it: the page of the first who shares a skill.
	var first: Hero = _sim.party.heroes[0]
	assert_eq(goals.action(line), "Click to open the %s's skills." % first.def().display_name)
	_click_goal(line)
	_assert_hero_page(first, "no natural")

	# It counts on, and goes, quietly, once a hero going down holds the skill.
	_tell_and_step(_passed(&"trapspotter", PLAIN))
	line = _line(NEEDS % ["Trapspotter", 4, "s"])
	assert_ne(line, -1, "a fourth: %s" % [goals.lines()])
	var rogue: Hero = hero_of(_sim.party, &"rogue")
	assert_true(_sim.set_skill(rogue.id, &"trapspotter"))
	_hud.advance(STEP)
	assert_eq(_starting("Nobody"), -1, "covered: %s" % [goals.lines()])
	# A skill that is held but whose hero is down is not one the party goes without.
	var health: int = rogue.health
	rogue.health = 0
	_tell_and_step(_passed(&"trapspotter", GRAND))
	assert_eq(_starting("Nobody"), -1, "carried by one who is down, nothing is counted")
	rogue.health = health

	# The Rogue's own skill is now the one nobody holds: a single grand one is enough, and the
	# click opens the Rogue, whose natural skill it is and who shares the one it has (spec 322 R2).
	_sim.set_skill(hero_of(_sim.party, &"mage").id, &"trapspotter")
	assert_ne(first, rogue, "setup: the Rogue is not the first")
	_tell_and_step(_passed(&"lockpicker", GRAND))
	line = _line(NEEDS % ["Lockpicker", 1, ""])
	assert_ne(line, -1, "a grand one: %s" % [goals.lines()])
	if line < 0:
		return
	assert_eq(goals.detail(line), "1 grand", "why one is enough")
	assert_eq(goals.action(line), "Click to open the Rogue's skills.")
	_click_goal(line)
	_assert_hero_page(rogue, "the natural")

	# Carried again and dropped again, the count begins anew.
	_sim.set_skill(rogue.id, &"lockpicker")
	_hud.advance(STEP)
	_sim.set_skill(rogue.id, &"trapspotter")
	_hud.advance(STEP)
	assert_eq(_starting("Nobody"), -1, "since it was last carried: %s" % [goals.lines()])
	_tell_and_step(_passed(&"lockpicker", PLAIN))
	assert_eq(_starting("Nobody"), -1, "one since")

	# A hazard that sprang for want of the skill is one passed.
	for i: int in 2:
		assert_eq(_starting("Nobody"), -1, "%d hazards sprung" % i)
		var sprung: SimEvent = _passed(&"lockpicker", PLAIN)
		sprung.flag = true
		_tell_and_step(sprung)
	assert_ne(_line(NEEDS % ["Lockpicker", 3, "s"]), -1, "two hazards: %s" % [goals.lines()])


# --- R2 ------------------------------------------------------------------------


func test_r2_a_goal_for_the_next_rank() -> void:
	_make_hud(Simulation.new(SEED), true, Vector2i.ZERO, true)
	var goals: Goals = _hud.goals
	watch_signals(goals)
	var rogue: Hero = hero_of(_sim.party, &"rogue")
	_practise(&"lockpicker", 7)
	# While a hero going down is below its learning level, what it learns next stands there.
	var late: Hero = hero_of(_sim.party, &"mage")
	for hero: Hero in _sim.party.heroes:
		if hero != late:
			raise(hero, 6)
			_spend_talents(hero)
	_hud.advance(STEP)
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	var place: int = _starting("Mage learns Runereader")
	assert_ne(place, -1, "the learning goal: %s" % [goals.lines()])
	assert_eq(_starting("Lockpicker"), -1, "and no rank yet")
	raise(late, 6)
	_spend_talents(late)
	_hud.advance(STEP)
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)

	# The nearest of those held, in its place.
	assert_eq(_line("Lockpicker: 3 more to Apprentice"), place, "its place: %s" % [goals.lines()])
	if _line("Lockpicker: 3 more to Apprentice") < 0:
		return
	assert_almost_eq(goals.progress(place), 0.7, 0.001, "seven of ten")
	assert_eq(goals.detail(place), "practice 7 of 10")
	assert_eq(goals.action(place), "Click to open the Rogue's skills.")
	_click_goal(place)
	_assert_hero_page(rogue, "who holds it")
	# One nobody going down holds is never the nearest.
	_practise(&"trapspotter", 9)
	assert_eq(_starting("Trapspotter"), -1, "nobody holds it")
	_practise(&"mender", 8)
	assert_eq(_line("Mender: 2 more to Apprentice"), place, "nearer: %s" % [goals.lines()])

	# Reached, it flashes as an achieved goal does, then the next takes its place.
	_practise(&"mender", 10)
	assert_eq(_line("Mender reached Apprentice"), place, "it stays a moment: %s" % [goals.lines()])
	assert_true(goals.is_finished(place), "with its tick")
	assert_gt(goals.flash(place), 0.0, "flashing")
	assert_eq(goals.progress(place), 1.0, "its bar full")
	assert_signal_emitted_with_parameters(goals, "goal_finished", ["Mender reached Apprentice"])
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	assert_eq(_line("Lockpicker: 3 more to Apprentice"), place, "then the next")
	# From one rank to the next, the bar starts again.
	_practise(&"lockpicker", 37)
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	assert_eq(_line("Lockpicker: 3 more to Adept"), place, "%s" % [goals.lines()])
	assert_almost_eq(goals.progress(place), 27.0 / 30.0, 0.001, "from 10 to 40")
	# Given up before its rank, it goes with no tick.
	_sim.set_skill(rogue.id, &"runereader")
	_hud.advance(STEP)
	assert_eq(_starting("Lockpicker"), -1, "no longer held")
	for i: int in goals.count():
		assert_false(goals.is_finished(i), "nothing ticked")
	# At the last rank there is nothing more to reach.
	for skill: StringName in Content.microskill_ids():
		_practise(skill, SkillRanks.RANK_AT[-1])
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	for text: String in goals.lines():
		assert_false(text.contains(" more to "), "all are Masters: %s" % text)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_away_report_counts_them() -> void:
	_sim = _learned()
	var replay := AwayReplay.new(_sim, GamePace.real_of_ticks(1))
	var lead: int = hero_of(_sim.party, &"rogue").id
	var ranked: Array[SimEvent] = [
		SimEvent.new(SimEvent.Kind.SKILL_RANKED, 0, lead, _skill_at(&"lockpicker"), 2),
		SimEvent.new(SimEvent.Kind.SKILL_RANKED, 0, lead, _skill_at(&"mender"), 2),
		SimEvent.new(SimEvent.Kind.SKILL_RANKED, 0, lead, _skill_at(&"lockpicker"), 3),
	]
	# The largest size is the best find, then gold before XP, then the most of it.
	for told: SimEvent in [
		_done(&"locked_chest", PLAIN, 9000, lead),
		_done(&"locked_chest", FINE, 700, lead),
		_done(&"rune_stone", GRAND, 5000, lead),
		_done(&"locked_chest", GRAND, 4120, lead),
		_done(&"stuck_door", GRAND, 3000, lead),
		_done(&"tripwire", FINE, 800, lead),
	]:
		_sim._events.append(told)
	_sim._events.append_array(ranked)
	while not replay.run(1_000_000):
		pass
	var rows: Array[String] = _report_words(replay.report)
	assert_has(rows, "Quests done 6 (2 fine, 3 grand)")
	assert_has(rows, "Best find: a grand Locked Chest, 4,120 gold")
	var reached: Array[String] = []
	for row: String in rows:
		if row.contains(" reached "):
			reached.append(row)
	assert_eq(
		reached,
		(
			[
				"Lockpicker reached Apprentice",
				"Mender reached Apprentice",
				"Lockpicker reached Adept",
			]
			as Array[String]
		),
		"each rank, in order"
	)

	# Only what there is, is said.
	var report := AwayReport.new()
	report.quests_done = 2
	report.quests_fine = 1
	assert_has(_report_words(report), "Quests done 2 (1 fine)")
	report.quests_fine = 0
	assert_has(_report_words(report), "Quests done 2")
	report.best_find = Vector3i(Content.quest_ids().find(&"rune_stone"), FINE, 900)
	assert_has(_report_words(report), "Best find: a fine Rune Stone, 900 XP each")
	report.best_find = Vector3i(Content.quest_ids().find(&"locked_chest"), PLAIN, 40)
	assert_has(_report_words(report), "Best find: a Locked Chest, 40 gold")


func _report_words(report: AwayReport) -> Array[String]:
	var told: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(report, _sim.party):
		told.append(row.text())
	return told


# --- R4 ------------------------------------------------------------------------


func test_r4_the_tally_counts_them() -> void:
	_make_hud(_learned())
	var tally: TallyWindow = _hud.tally
	tally.open()
	tally.spans.choose(Tally.Span.SESSION)
	_hud.advance(STEP)
	for row: String in tally.text.rows():
		assert_false(row.contains("Novice"), "nothing practised, no ranks: %s" % row)
	var rogue: int = hero_of(_sim.party, &"rogue").id
	var mage: int = hero_of(_sim.party, &"mage").id
	_tell_and_step(_done(&"locked_chest", PLAIN, 40, rogue))
	_tell_and_step(_done(&"locked_chest", PLAIN, 40, rogue))
	assert_has(tally.text.rows(), "Rogue: 2 quests", "all plain")
	_tell_and_step(_done(&"locked_chest", FINE, 120, rogue))
	_tell_and_step(_done(&"locked_chest", GRAND, 400, rogue))
	_tell_and_step(_done(&"rune_stone", GRAND, 400, mage))
	_practise(&"lockpicker", 40)
	_practise(&"runereader", 4)
	var rows: Array[String] = tally.text.rows()
	var wanted: Array[String] = [
		"Rogue: 4 quests (2 plain, 1 fine, 1 grand)",
		"Mage: 1 quest (1 grand)",
		"Lockpicker: Adept",
		"Mender: Novice",
		"Runereader: Novice",
		"Strongarm: Novice",
		"Trapspotter: Novice",
	]
	var after_heroes: int = _sim.party.heroes.size() + 1
	assert_eq(rows.slice(after_heroes), wanted, "the quests, then the ranks, and nothing else")
	# A blow does not word them again; what they say changing does.
	tally._quest_labels[0].text = "kept"
	_tell_and_step(SimEvent.new(SimEvent.Kind.HIT, 0, rogue, Expedition.FIRST_MONSTER_ID, 25))
	assert_eq(tally.tally.value(rogue, Tally.Measure.DAMAGE, Tally.Span.SESSION), 25, "it counted")
	assert_eq(tally._quest_labels[0].text, "kept", "not reworded for a blow")
	_practise(&"mender", 110)
	assert_has(tally.text.rows(), "Mender: Expert", "it follows a rank reached")
	assert_eq(tally._quest_labels[0].text, wanted[0], "and words them again")
	tally.spans.choose(Tally.Span.LAST_FIGHT)
	_hud.advance(STEP)
	for row: String in tally.text.rows():
		assert_false(row.contains("quest") or row.contains("Expert"), "the session's: %s" % row)


# --- R5 ------------------------------------------------------------------------


func test_r5_it_fits() -> void:
	for room: Vector2i in ROOMS:
		_make_hud(_learned(), true, room, true)
		var what: String = "%dx%d" % [room.x, room.y]
		var whole := Rect2(Vector2.ZERO, Vector2(room))

		# The goals: three at most, in order, the longest words of each. Two on one skill, or none
		# could change (spec 322 R2).
		_sim.set_skill(hero_of(_sim.party, &"rogue").id, hero_of(_sim.party, &"knight").skill)
		for i: int in 11:
			_tell_and_step(_passed(&"trapspotter", PLAIN))
		_tell_and_step(_passed(&"trapspotter", GRAND))
		_practise(&"runereader", 7)
		await wait_process_frames(2)
		var kinds: Array[Goals.Kind] = [
			Goals.Kind.DEPTH, Goals.Kind.MICROSKILL, Goals.Kind.MICROSKILL
		]
		assert_eq(_hud.goals.count(), Goals.MOST, "%s: %s" % [what, _hud.goals.lines()])
		if _hud.goals.count() < Goals.MOST:
			return
		for i: int in kinds.size():
			assert_eq(_hud.goals.goal_at(i).kind, kinds[i], "%s: goal %d" % [what, i])
		assert_eq(_hud.goals.lines()[1], "Runereader: 3 more to Apprentice", what)
		assert_eq(_hud.goals.lines()[2], NEEDS % ["Trapspotter", 12, "s"], what)
		var plate: Rect2 = _hud.goals_view.get_global_rect()
		assert_true(whole.encloses(plate), "%s: the goals %s" % [what, plate])
		assert_false(plate.intersects(_hud.ladder.get_global_rect()), "%s: the stage list" % what)
		_assert_words_fit(_hud.goals_view, plate, what + " goals")

		await _check_tally(room)
		await _check_report(room)


## The tally with every hero's quests of each size and every rank shows them all at once. At its
## fullest, one hero's abilities open and side paths in every area too, it stays above the button
## bar and what the session has under the rows scrolls to its last line.
func _check_tally(room: Vector2i) -> void:
	var what: String = "%dx%d tally" % [room.x, room.y]
	var tally: TallyWindow = _hud.tally
	var counts: Tally = tally.tally
	var monster: int = Expedition.FIRST_MONSTER_ID
	for hero: Hero in _sim.party.heroes:
		counts.observe(SimEvent.new(SimEvent.Kind.HIT, 0, hero.id, monster, 1000 * hero.id + 500))
		for size: QuestDef.Size in [PLAIN, FINE, GRAND]:
			for i: int in 11:
				counts.observe(_done(&"locked_chest", size, 40, hero.id))
	tally.open()
	tally.spans.choose(Tally.Span.SESSION)
	await _laid_out()
	assert_has(tally.text.rows(), "Rogue: 33 quests (11 plain, 11 fine, 11 grand)")
	assert_has(tally.text.rows(), "Trapspotter: Novice")
	var window: UiWindow = _ui.windows.window(TallyWindow.ID)
	var top: float = _ui.bar.rect_in(room).position.y
	_assert_words_fit(tally, window.get_global_rect(), what)
	assert_false(tally._scroll.get_v_scroll_bar().visible, "%s: nothing to scroll" % what)
	assert_lte(window.get_global_rect().end.y, top, "%s: above the button bar" % what)

	for i: int in Content.area_ids().size():
		counts.observe(SimEvent.new(SimEvent.Kind.AREA_CHANGED, 0, -1, -1, i))
		counts.observe(SimEvent.new(SimEvent.Kind.GATE_OPENED, 0, 1, 0))
		counts.observe(SimEvent.new(SimEvent.Kind.CACHE_OPENED, 0, 1, 0))
	tally.open_hero(_sim.party.heroes[0].id)
	await _laid_out()
	var at: Rect2 = window.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, Vector2(room)).encloses(at), "%s: %s in the room" % [what, at])
	assert_lte(at.end.y, top, "%s: still above the button bar" % what)
	_assert_words_fit(tally, at, what, tally._scroll)
	tally._scroll.scroll_vertical = 10000
	await wait_process_frames(2)
	var last: Rect2 = Rect2()
	for label: Label in tally._side_labels:
		if label.is_visible_in_tree():
			last = label.get_global_rect()
	assert_true(tally._scroll.get_global_rect().encloses(last), "%s: down to the last" % what)
	tally.close()


## Frames enough for a window to lay itself out after a change.
func _laid_out() -> void:
	for i: int in 3:
		_hud.advance(STEP)
		await wait_process_frames(2)


## The report with every row this spec adds, at their longest.
func _check_report(room: Vector2i) -> void:
	var what: String = "%dx%d report" % [room.x, room.y]
	var report := AwayReport.new()
	report.seconds = 8.0 * 3600.0
	report.area_before = &"mossy_hollow"
	report.area_after = &"mossy_hollow"
	report.kills = 1342
	for hero: Hero in _sim.party.heroes:
		report.levels_gained[hero.id] = 12
	report.quests_done = 144
	report.quests_fine = 17
	report.quests_grand = 12
	report.quests_missed = 31
	report.best_find = Vector3i(Content.quest_ids().find(&"hurt_wanderer"), GRAND, 124_120)
	for skill: int in 3:
		report.skill_ranks.append(Vector2i(skill, 2))
	var window: AwayWindow = _ui.show_away(report, _sim.party)
	await wait_process_frames(3)
	var at: Rect2 = window.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, Vector2(room)).encloses(at), "%s: %s in the room" % [what, at])
	assert_string_contains(window.text(), "Best find: a grand Hurt Wanderer, 124,120 gold")
	assert_string_contains(window.text(), "Quests done 144 (17 fine, 12 grand)")
	assert_false(window.scroll.get_v_scroll_bar().visible, "%s: nothing to scroll" % what)
	_assert_words_fit(window, at, what, window.scroll)
	window.close()
