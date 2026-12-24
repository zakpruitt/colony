extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/310-a-skill-each-chosen/spec.md, one per requirement.
## R7 (the two tables of milestones) and R9 (the pages) are the reviewer's.

const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const CLERIC: int = 4
## A hero put on the bench, and its class.
const BENCHED: int = 5
const BENCHED_CLASS: StringName = &"ranger"
const CHEST: StringName = &"locked_chest"
## Each class's natural skill, and the level its heroes learn theirs at.
const NATURAL: Dictionary[StringName, Array] = {
	&"bard": [&"runereader", 4],
	&"cleric": [&"mender", 3],
	&"knight": [&"strongarm", 3],
	&"mage": [&"runereader", 4],
	&"ranger": [&"trapspotter", 4],
	&"rogue": [&"lockpicker", 2],
	&"tinker": [&"lockpicker", 3],
	&"witch_doctor": [&"mender", 4],
}
## The ticks of an 11.3-second quest: by a natural, by one who is not, by a natural and a helper,
## and by two who are not.
const CHEST_NATURAL: int = 90
const CHEST_PLAIN: int = 113
const CHEST_NATURAL_HELPED: int = 71
const CHEST_PLAIN_HELPED: int = 84
## The ticks of the Locked Gate's 4 seconds: by a natural, and by one who is not.
const GATE_NATURAL: int = 32
const GATE_PLAIN: int = 40

# --- Helpers -------------------------------------------------------------------


## A level-1 hero of [constant BENCHED_CLASS] on [param sim]'s bench, its artifact found.
func _with_bench(sim: Simulation) -> Hero:
	var made := Hero.new(BENCHED, Content.hero_class(BENCHED_CLASS))
	made.upgrades = sim.party.upgrades
	sim.party.bench.append(made)
	sim.party.artifacts.append(BENCHED_CLASS)
	return made


## Gives [param sim]'s heroes the skills of [param skills], by hero id.
func _choose(sim: Simulation, skills: Dictionary) -> void:
	for id: int in skills:
		var skill: StringName = skills[id]
		assert_true(sim.set_skill(id, skill), "hero %d is given %s" % [id, skill])


## Steps [param sim] until its party works, and on until the work is done. Returns the events.
func _work_through(sim: Simulation) -> Array[SimEvent]:
	var e: Expedition = sim.expedition
	var working: Callable = func() -> bool: return e.state == Expedition.State.WORKING
	var events: Array[SimEvent] = _events_until(sim, working, 200)
	events.append_array(_events_until(sim, func() -> bool: return not working.call(), 300))
	return events


## The ticks the chest takes a party with the skills of [param skills], as its start tells and as
## it is worked: the two are the same.
func _chest_ticks(skills: Dictionary, workers: Array[int]) -> int:
	var sim: Simulation = _party_short_of(CHEST)
	_choose(sim, skills)
	var e: Expedition = sim.expedition
	_events_until(sim, func() -> bool: return e.state == Expedition.State.WORKING, 200)
	assert_eq(QuestWork.workers(e), workers, "who works with %s" % [skills])
	var worked: int = 0
	var told: int = e.work._ticks
	while e.state == Expedition.State.WORKING and worked < 300:
		sim.step()
		worked += 1
	assert_eq(worked, told, "the work takes the ticks it was given")
	return worked


## The GATE_STARTED ticks of a Locked Gate for a party with the skills of [param skills].
func _gate_ticks(skills: Dictionary, opener: int) -> int:
	var found: Vector3i = _first_of_gate(&"locked_gate")
	var sim: Simulation = winding_simulation(found.x)
	raise_party(sim, QUEST_LEVEL)
	_choose(sim, skills)
	_stand_before(sim, found.y, found.z, 1)
	var events: Array[SimEvent] = _work_through(sim)
	var started: Array[SimEvent] = _of_kind(events, SimEvent.Kind.GATE_STARTED)
	var opened: Array[SimEvent] = _of_kind(events, SimEvent.Kind.GATE_OPENED)
	assert_eq([started.size(), opened.size()], [1, 1], "the gate is opened once")
	if started.is_empty() or opened.is_empty():
		return -1
	assert_eq(started[0].source_id, opener, "who opens it with %s" % [skills])
	assert_eq(opened[0].tick - started[0].tick, started[0].amount, "in the ticks it was given")
	return started[0].amount


## The place of [param skill] among the microskills.
func _place_of(skill: StringName) -> int:
	return Content.microskill_ids().find(skill)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_hero_holds_one_skill() -> void:
	assert_eq(Content.hero_class_ids().size(), NATURAL.size(), "every class is listed")
	for class_id: StringName in NATURAL:
		var natural: StringName = NATURAL[class_id][0]
		var level: int = NATURAL[class_id][1]
		var hero := Hero.new(1, Content.hero_class(class_id))
		assert_eq(hero.skill, natural, "a new %s holds its class's skill" % class_id)
		assert_true(hero.is_natural(), "its natural one")
		raise(hero, level - 1)
		assert_eq(hero.microskills(), [] as Array[StringName], "%s: not yet learned" % class_id)
		assert_false(hero.has_microskill(natural), "%s: nor had" % class_id)
		for at: int in [level, 30]:
			raise(hero, at)
			assert_eq(hero.microskills(), [natural] as Array[StringName], "%s's one" % class_id)
			assert_true(hero.has_microskill(natural), "%s has it at %d" % [class_id, at])

	# The level that teaches it names the skill held, whosever natural skill it is; for a benched
	# hero too.
	var sim := Simulation.new(310)
	var bench: Hero = _with_bench(sim)
	_choose(sim, {KNIGHT: &"mender", BENCHED: &"runereader"})
	assert_false(sim.party.hero(KNIGHT).is_natural(), "a Knight's Mender is not natural")
	sim.step()
	sim.drain_events()
	for id: int in [KNIGHT, ROGUE, BENCHED]:
		sim.expedition.bench.give(sim.party.hero(id), Hero.xp_for_level(12))
	sim.step()
	var learned: Array = []
	for event: SimEvent in _of_kind(sim.drain_events(), SimEvent.Kind.MICROSKILL_LEARNED):
		learned.append([event.source_id, event.target_id, event.amount])
	assert_eq(
		learned,
		[
			[KNIGHT, _place_of(&"mender"), 3],
			[ROGUE, _place_of(&"lockpicker"), 2],
			[BENCHED, _place_of(&"runereader"), 4],
		],
		"each learned the one it holds, once, at its class's level"
	)
	assert_eq(bench.microskills(), [&"runereader"] as Array[StringName], "and has it")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_class_names_one_natural_skill() -> void:
	for class_id: StringName in NATURAL:
		var def: HeroClassDef = Content.hero_class(class_id)
		assert_eq(def.validate(), PackedStringArray(), "%s is valid" % class_id)
		assert_eq([def.microskills.size(), def.microskill_levels.size()], [1, 1], "one of each")
		assert_eq([def.natural_skill(), def.skill_level()], NATURAL[class_id], "%s's" % class_id)
	var skills: Array[StringName] = [&"lockpicker", &"trapspotter"]
	var levels: Array[int] = [2, 6]
	for count: int in [0, 1, 2]:
		var made: HeroClassDef = Content.hero_class(&"rogue").duplicate() as HeroClassDef
		made.microskills = skills.slice(0, count)
		made.microskill_levels = levels.slice(0, count)
		var told: String = "\n".join(made.validate())
		assert_eq(told.contains("microskills"), count != 1, "%d skills: %s" % [count, told])
	var rogue := Hero.new(1, Content.hero_class(&"rogue"))
	raise(rogue, 6)
	assert_eq(rogue.microskills(), [&"lockpicker"] as Array[StringName], "a Rogue at level 6")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_player_chooses() -> void:
	var sim: Simulation = _party_short_of(CHEST)
	var bench: Hero = _with_bench(sim)
	sim.drain_events()
	_choose(sim, {ROGUE: &"strongarm", MAGE: &"lockpicker", BENCHED: &"mender"})
	assert_eq(
		sim.party.hero(ROGUE).microskills(), [&"strongarm"] as Array[StringName], "had at once"
	)
	assert_eq(bench.skill, &"mender", "a benched hero's too")
	assert_eq(bench.microskills(), [] as Array[StringName], "which it is yet to learn")
	var chosen: Array = []
	var events: Array[SimEvent] = sim.drain_events()
	for event: SimEvent in _of_kind(events, SimEvent.Kind.SKILL_CHOSEN):
		chosen.append([event.source_id, event.target_id, event.amount])
	assert_eq(
		chosen,
		[
			[ROGUE, _place_of(&"strongarm"), 0],
			[MAGE, _place_of(&"lockpicker"), 0],
			[BENCHED, _place_of(&"mender"), 0],
		],
		"each choice is told"
	)
	assert_eq(events.size(), 3, "and nothing else: no skill is said to be learned")

	# Unknown heroes and skills.
	var before: int = sim.state_hash()
	assert_false(sim.set_skill(99, &"mender"), "no such hero")
	assert_false(sim.set_skill(KNIGHT, &"juggling"), "no such skill")
	assert_false(sim.set_skill(KNIGHT, &""), "nor none at all")
	assert_eq(sim.state_hash(), before, "nothing changed")
	assert_eq(sim.party.hero(KNIGHT).skill, &"strongarm", "the Knight's neither")
	assert_eq(sim.drain_events().size(), 0, "nothing told")

	# The new holder does the quest, alone; its skill changed part way, it works on.
	var e: Expedition = sim.expedition
	events = _events_until(sim, func() -> bool: return e.state == Expedition.State.WORKING, 200)
	assert_eq(QuestWork.workers(e), [MAGE] as Array[int], "the Mage picks the lock")
	_choose(sim, {MAGE: &"runereader", ROGUE: &"lockpicker"})
	events = _work_through(sim)
	assert_eq(QuestWork.workers(e), [] as Array[int], "done")
	var done: Array[SimEvent] = _of_kind(events, SimEvent.Kind.QUEST_DONE)
	assert_eq(done.size(), 1, "the chest is opened")
	if done.size() == 1:
		assert_eq(done[0].source_id, MAGE, "by whom it was begun")

	# With the skill given away and nobody else holding it, the chest is passed.
	sim = _party_short_of(CHEST)
	_choose(sim, {ROGUE: &"strongarm"})
	var missed := func() -> bool: return sim.expedition.state == Expedition.State.WORKING
	events = []
	for i: int in 100:
		sim.step()
		events.append_array(sim.drain_events())
		if missed.call() or not _of_kind(events, SimEvent.Kind.QUEST_MISSED).is_empty():
			break
	assert_eq(_of_kind(events, SimEvent.Kind.QUEST_STARTED).size(), 0, "the Rogue leaves it")
	assert_eq(_of_kind(events, SimEvent.Kind.QUEST_MISSED).size(), 1, "and it is passed")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_natural_works_quicker() -> void:
	assert_eq(QuestWork.NATURAL_SHARE, 0.25)
	assert_eq(Content.quest(CHEST).work_seconds, 11.3, "setup: an 11.3-second quest")
	assert_eq(_chest_ticks({}, [ROGUE]), CHEST_NATURAL, "a natural alone")
	assert_eq(_chest_ticks({ROGUE: &"mender", MAGE: &"lockpicker"}, [MAGE]), CHEST_PLAIN, "one not")
	assert_eq(
		_chest_ticks({MAGE: &"lockpicker"}, [ROGUE, MAGE]), CHEST_NATURAL_HELPED, "with a helper"
	)
	assert_eq(
		_chest_ticks(
			{ROGUE: &"mender", KNIGHT: &"lockpicker", MAGE: &"lockpicker"}, [KNIGHT, MAGE]
		),
		CHEST_PLAIN_HELPED,
		"two who are not"
	)
	assert_eq(_gate_ticks({}, ROGUE), GATE_NATURAL, "a gate by a natural")
	assert_eq(
		_gate_ticks({ROGUE: &"mender", MAGE: &"lockpicker"}, MAGE), GATE_PLAIN, "and by one not"
	)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_skill_is_saved() -> void:
	var sim := Simulation.new(310)
	_with_bench(sim)
	raise_party(sim, QUEST_LEVEL)
	_choose(sim, {KNIGHT: &"lockpicker", BENCHED: &"mender"})
	var saved: Dictionary = _through_json(sim.to_save())
	var written: Array = []
	for list: String in ["heroes", "bench"]:
		for entry: Dictionary in saved[list]:
			written.append(entry.get("skill"))
	assert_eq(written, ["lockpicker", "lockpicker", "runereader", "mender", "mender"], "all saved")
	var loaded: Simulation = Simulation.from_save(saved)
	assert_eq(loaded.party.hero(KNIGHT).skill, &"lockpicker", "the Knight's comes back")
	assert_true(loaded.party.hero(KNIGHT).has_microskill(&"lockpicker"), "to be used")
	assert_eq(loaded.party.hero(BENCHED).skill, &"mender", "and the bench's")
	assert_eq(loaded.party.hero(MAGE).skill, &"runereader", "and one never chosen")

	for wrong: Variant in [null, "juggling", 5]:
		var old: Dictionary = saved.duplicate(true)
		for list: String in ["heroes", "bench"]:
			for entry: Dictionary in old[list]:
				if wrong == null:
					entry.erase("skill")
				else:
					entry["skill"] = wrong
		assert_eq(Simulation.save_problems(old), PackedStringArray(), "%s: no problem" % [wrong])
		loaded = Simulation.from_save(old)
		assert_not_null(loaded, "%s: it loads" % [wrong])
		if loaded == null:
			continue
		for hero: Hero in loaded.party.roster():
			assert_eq([hero.skill], NATURAL[hero.class_id].slice(0, 1), "%s: natural" % [wrong])


# --- R6 ------------------------------------------------------------------------


func test_r6_the_hash_holds_only_a_choice() -> void:
	var sim := Simulation.new(310)
	_with_bench(sim)
	var before: int = sim.state_hash()
	var seen: Array[int] = [before]
	for id: int in [KNIGHT, BENCHED]:
		var natural: StringName = sim.party.hero(id).def().natural_skill()
		_choose(sim, {id: natural})
		assert_eq(sim.state_hash(), before, "hero %d given its natural skill" % id)
		for other: StringName in [&"lockpicker", &"mender"]:
			_choose(sim, {id: other})
			assert_false(seen.has(sim.state_hash()), "hero %d given %s" % [id, other])
			seen.append(sim.state_hash())
		_choose(sim, {id: natural})
		assert_eq(sim.state_hash(), before, "and its natural one again")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_game_shows_the_held_skill() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	for part: Node in [main.driver, main.world, main.effects, main.hud]:
		part.set_process(false)
	main.ui.set_room_for_test(Vector2i(960, 540))
	var sim: Simulation = main.simulation
	var knight: Hero = sim.party.hero(KNIGHT)
	for hero: Hero in sim.party.heroes:
		set_level_keeping_health(hero, 1 if hero == knight else QUEST_LEVEL)
	set_level_keeping_health(knight, 2)
	var play := func() -> void:
		sim.step()
		main.world.sync(STEP)
		main.effects.advance(STEP)
		main.hud.advance(STEP)
	play.call()
	main.hud.advance(Goals.CELEBRATE_SECONDS)  # the goals the levels above met are gone
	main.hud.advance(STEP)
	assert_true(
		main.hud.goals.lines().has("Knight learns Strongarm at level 3"),
		"setup: the goal: %s" % [main.hud.goals.lines()]
	)
	main.hud.hero_windows.open(KNIGHT, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	var shown: HeroWindow = main.hud.hero_windows.window_of(KNIGHT)
	assert_eq(shown.readout.line(&"microskills"), "Strongarm, level 3", "setup: its card")

	# Chosen while the window is open.
	_choose(sim, {KNIGHT: &"lockpicker"})
	play.call()
	var picker: MicroskillDef = Content.microskill(&"lockpicker")
	assert_eq(shown.skills.cards.size(), 1, "one card")
	var card: HeroSkillsTab.Card = shown.skills.cards[0]
	assert_eq(card.skill, picker, "the held skill's")
	assert_eq(card.name_label.text, "Lockpicker", "by its name")
	_check_held_slot(shown, &"lockpicker", &"strongarm")
	assert_true(card.answers_label.text.contains("Locked Chest"), "the quests it answers")
	assert_false(card.answers_label.text.contains("Stuck Door"), "and not the other's")
	assert_eq(shown.readout.line(&"microskills"), "Lockpicker, level 3", "at the class's level")
	var goals: Array[String] = main.hud.goals.lines()
	assert_true(goals.has("Knight learns Lockpicker at level 3"), "the goal: %s" % [goals])
	assert_false(" ".join(goals).contains("Strongarm"), "and no other: %s" % [goals])
	shown.close()
	main.hud.advance(STEP)

	# Learned.
	var frame: HeroFrameView = main.hud.frames[0]
	var tag: int = frame.marker.count
	sim.expedition.bench.give(knight, Hero.xp_for_level(3) - knight.xp)
	play.call()
	assert_eq(knight.microskills(), [&"lockpicker"] as Array[StringName], "setup: learned")
	var points: int = knight.talent_points() + knight.paragon.points()
	assert_eq(frame.marker.count, points + 1, "the frame's tag counts it (it said %d)" % tag)
	var rising: Array[String] = []
	for text: FxText in main.world.fx.nodes(&"quest_text"):
		rising.append(text.text)
	assert_has(rising, "Learned Lockpicker", "over the Knight")
	var journal: String = "\n".join(PackedStringArray(main.hud.journal.lines()))
	assert_true(journal.contains("Knight learned Lockpicker"), "the journal: %s" % journal)
	assert_true(journal.contains("Goal: Knight learned Lockpicker"), "the goal is met")
	assert_false(journal.contains("Strongarm"), "nothing names the other: %s" % journal)
	main.hud.hero_windows.open(KNIGHT, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	assert_eq(shown.readout.line(&"microskills"), "Lockpicker: Opens locks", "its card")
	assert_true(card.learned, "is learned")
	assert_eq(frame.marker.count, points, "and seen")

	# Chosen again with the skill learned: had at once, with nothing said to be learned.
	_choose(sim, {KNIGHT: &"mender"})
	play.call()
	assert_eq(shown.readout.line(&"microskills"), "Mender: Patches up strangers", "had at once")
	_check_held_slot(shown, &"mender", &"lockpicker")
	assert_eq(frame.marker.count, points, "nothing new on the frame")
	journal = "\n".join(PackedStringArray(main.hud.journal.lines()))
	assert_false(journal.contains("Mender"), "and nothing learned: %s" % journal)


## [param shown]'s row has [param held] in its picture as the one held, and [param given_up] as one
## to pick.
func _check_held_slot(shown: HeroWindow, held: StringName, given_up: StringName) -> void:
	var slot: UiIcon = shown.skills.slot_of(held)
	assert_eq(slot.state(), UiIcon.State.OWNED, "%s: its slot held" % held)
	assert_eq(slot.picture_rect.texture, UiIcon.picture(held), "%s: in its picture" % held)
	var before: UiIcon = shown.skills.slot_of(given_up)
	assert_eq(before.state(), UiIcon.State.CHOICE, "%s: given up" % given_up)


func test_r8_the_gate_and_the_away_report() -> void:
	# What a closed gate says of who could open it.
	var found: Vector3i = _first_of_gate(&"locked_gate")
	var sim: Simulation = winding_simulation(found.x)
	_choose(sim, {ROGUE: &"strongarm", KNIGHT: &"lockpicker"})
	assert_eq(
		GateTip.who_line(sim, found.y, found.z),
		"A Lockpicker could open this: the Knight learns it at level 3",
		"the one who holds it"
	)
	_choose(sim, {KNIGHT: &"mender"})
	assert_eq(
		GateTip.who_line(sim, found.y, found.z), "Nobody in the party learns this", "or nobody"
	)

	# Hours away in which the Knight learns.
	sim = Simulation.new(310)
	_choose(sim, {KNIGHT: &"mender"})
	set_level_keeping_health(sim.party.hero(KNIGHT), 2)
	sim.party.hero(KNIGHT).xp = Hero.xp_for_level(3) - 1
	var away := AwayReplay.new(sim, 120.0)
	while not away.is_done():
		away.run(1_000_000)
	assert_gt(sim.party.hero(KNIGHT).level, 2, "setup: it levelled")
	assert_has(
		away.report.microskills_learned, Vector2i(KNIGHT, _place_of(&"mender")), "told as learned"
	)
	assert_does_not_have(
		away.report.microskills_learned,
		Vector2i(KNIGHT, _place_of(&"strongarm")),
		"not its class's"
	)
