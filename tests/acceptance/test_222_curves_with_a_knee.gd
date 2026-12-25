extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/222-curves-with-a-knee/spec.md, one per requirement (R7 is
## in tools/tests/godot/test_328_the_game_by_the_hour.py).

const SEED: int = 222
const ROOM: Vector2i = Vector2i(1280, 720)
## The level the party is raised to before it kills: strong enough to win at once, under the cap.
const STRONG: int = 60
## The id the monster a test puts in a chamber fights under.
const MONSTER_ID: int = 900
const LAST_WORDS: String = "Level 100, the last"


## A simulation whose party stands on stage 1 and fights [param def_id] alone at [param level],
## in a chamber that is no vault.
func _fight_alone(sim: Simulation, def_id: StringName, level: int) -> void:
	var run: Expedition = sim.expedition
	var stage: LabyrinthLevel = sim.labyrinth.level(run.depth)
	var room: LabyrinthChamber = null
	for chamber: LabyrinthChamber in stage.chambers:
		if chamber.kind != LabyrinthChamber.Kind.VAULT:
			room = chamber
	var fill: ChamberState = run.chambers.fill(run.depth, room.index)
	fill.monsters = [Combatant.from_monster(Content.monster(def_id), level, MONSTER_ID)]
	run._start_battle(room)


## Kills [param def_id] at [param level] with a strong party: Vector2i(the XP the first hero was
## given for it, the gold the party was given for it).
func _kill(def_id: StringName, level: int) -> Vector2i:
	var sim := Simulation.new(SEED)
	raise_party(sim, STRONG)
	_fight_alone(sim, def_id, level)
	var first: int = sim.party.heroes[0].id
	var paid := Vector2i(-1, -1)
	for i: int in ticks_in(60.0):
		sim.step()
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.XP_GAINED and event.target_id == first:
				paid.x = event.amount
			if event.kind == SimEvent.Kind.GOLD_GAINED and event.source_id == MONSTER_ID:
				paid.y = event.amount
		if paid.y >= 0:
			break
	return paid


# --- R1 ------------------------------------------------------------------------


func test_r1_a_kill_pays_by_level() -> void:
	var goblin: MonsterDef = Content.monster(&"goblin")
	var at_base: Vector2i = _kill(&"goblin", goblin.base_level)
	assert_eq(at_base.x, 14, "a goblin at its base level pays what it did")
	assert_between(at_base.y, 3, 8, "and its gold")
	var later: Vector2i = _kill(&"goblin", goblin.base_level + 10)
	assert_eq(later.x, roundi(14 * pow(1.05, 10)), "ten levels on, its XP has grown")
	assert_between(later.y, roundi(3 * pow(1.08, 10)), roundi(8 * pow(1.08, 10)), "and its gold")
	assert_gt(later.y, 8, "more than a goblin at its base level can pay")
	# What a guardian pays, not its strength: the strong party needs it dead, so it is made weak.
	WeakGuardians.lower(gut)
	var king: MonsterDef = Content.monster(&"slime_king")
	var guardian: Vector2i = _kill(&"slime_king", king.base_level + 10)
	assert_eq(guardian.x, roundi(king.xp * pow(1.05, 10)), "a guardian's XP grows alike")
	assert_between(
		guardian.y,
		roundi(king.gold_min * pow(1.08, 10)),
		roundi(king.gold_max * pow(1.08, 10)),
		"and its gold"
	)
	assert_eq(KillReward.XP_GROWTH, 1.05, "the XP growth is named")
	assert_eq(KillReward.GOLD_GROWTH, 1.08, "and the gold growth")
	assert_eq(KillReward.xp(goblin, goblin.base_level - 2), 14, "no less below its base level")


# --- R2 ------------------------------------------------------------------------


func test_r2_quests_and_caches_follow() -> void:
	# At levels 20 and 30 every ordinary monster has been reached: the same weights, grown ten
	# levels more.
	var low: Vector2 = QuestDef.kill_value(20)
	var high: Vector2 = QuestDef.kill_value(30)
	assert_almost_eq(high.x / low.x, pow(1.08, 10), 0.0001, "a kill's gold, ten levels on")
	assert_almost_eq(high.y / low.y, pow(1.05, 10), 0.0001, "a kill's XP, ten levels on")
	var quest: QuestDef = Content.quest(Content.quest_ids()[0])
	assert_gt(quest.reward_at(30), quest.reward_at(20), "a quest's reward rises with the stage")
	var run: Expedition = Simulation.new(SEED).expedition
	assert_gt(
		SidePathRules.gold_at(run, 30), SidePathRules.gold_at(run, 20), "a later cache's gold"
	)
	assert_gt(SidePathRules.xp_at(run, 30), SidePathRules.xp_at(run, 20), "and its XP")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_xp_curve() -> void:
	var totals: Dictionary[int, int] = {
		1: 0, 2: 22, 5: 320, 10: 5_040, 24: 183_282, 50: 3_602_480, 100: 58_807_980
	}
	for level: int in totals:
		assert_eq(Hero.xp_for_level(level), totals[level], "level %d's total" % level)
	var step: int = 0
	for level: int in range(2, Hero.LEVEL_CAP + 1):
		var this_step: int = Hero.xp_for_level(level) - Hero.xp_for_level(level - 1)
		assert_gt(this_step, step, "the step to level %d is larger than the last" % level)
		step = this_step


# --- R4 ------------------------------------------------------------------------


func test_r4_the_last_level() -> void:
	assert_eq(Hero.LEVEL_CAP, 100, "the last level")
	var hero := Hero.new(1, Content.hero_class(&"knight"))
	hero.gain_xp(Hero.xp_for_level(Hero.LEVEL_CAP) * 3)
	assert_eq(hero.level, 100, "XP poured in stops at the cap")
	assert_eq(hero.xp, Hero.xp_for_level(100), "and keeps the cap's XP")
	assert_true(hero.at_cap(), "at the cap")
	assert_eq(hero.gain_xp(1_000), 0, "no level past it")
	assert_eq(hero.xp, Hero.xp_for_level(100), "nor XP")
	assert_eq(Hero.xp_for_level(101), Hero.xp_for_level(100), "a level past it costs the cap's")
	assert_eq(hero.paragon.points(), 76, "76 paragon points")

	# A capped hero is told of no XP from a kill.
	var sim := Simulation.new(SEED)
	raise_party(sim, STRONG)
	var capped: Hero = sim.party.heroes[0]
	raise(capped, Hero.LEVEL_CAP)
	_fight_alone(sim, &"goblin", 4)
	var told: Array[int] = []
	for i: int in ticks_in(60.0):
		for event: SimEvent in run_ticks(sim, 1):
			if event.kind == SimEvent.Kind.XP_GAINED:
				told.append(event.target_id)
		if sim.expedition.battle == null:
			break
	assert_false(told.is_empty(), "the others were told of their XP")
	assert_false(told.has(capped.id), "the capped hero was not")
	assert_eq(capped.xp, Hero.xp_for_level(100), "nor given any")

	# On screen.
	_make_hud(Simulation.new(SEED), true, ROOM)
	var shown: Hero = _sim.party.heroes[0]
	set_level_keeping_health(shown, Hero.LEVEL_CAP)
	_hud.advance(1.0)
	var frame: HeroFrameView = _hud.frames[0]
	assert_almost_eq(frame.shown.shown_xp(), 1.0, 0.0001, "the frame's XP line is full")
	assert_string_contains(frame.tip(), LAST_WORDS, "the frame says it is the last level")
	_hud.hero_windows.open(shown.id)
	_hud.advance(0.016)
	var window: HeroWindow = _hud.hero_windows.window_of(shown.id)
	assert_eq(window.readout.line(&"xp"), LAST_WORDS, "the window says it where its XP was")
	assert_almost_eq(window.readout.bar_fraction(&"xp"), 1.0, 0.0001, "and its XP bar is full")

	# No goal names a level past the cap: here the next guardian is on stage 100.
	set_party_level(_sim, Hero.LEVEL_CAP)
	_sim.expedition.deepest_depth = 99
	var words: Array[String] = []
	for goal: Goals.Goal in _hud.goals.applicable():
		words.append_array([goal.sentence, goal.detail, goal.hint])
	var guardian_named: bool = false
	var levels := RegEx.create_from_string("(?i)level (\\d+)")
	for text: String in words:
		guardian_named = guardian_named or text.contains("Slime King")
		for found: RegExMatch in levels.search_all(text):
			assert_lte(int(found.get_string(1)), 100, "no level past the cap: %s" % text)
	assert_true(guardian_named, "the guardian's goal is there: %s" % [words])


# --- R5 ------------------------------------------------------------------------


func test_r5_the_fallen_learn() -> void:
	var sim := Simulation.new(SEED)
	for hero: Hero in sim.party.heroes:
		hero.xp = Hero.xp_for_level(2) - 1
	_fight_alone(sim, &"slime", 1)
	var fallen: Hero = sim.party.heroes[0]
	var fighter: Combatant = sim.expedition.battle.combatant(fallen.id)
	fighter.health = 0
	fighter.state = Combatant.State.DEAD
	var levelled_at: int = -1
	for i: int in ticks_in(60.0):
		sim.step()
		sim.drain_events()
		if levelled_at < 0 and fallen.level == 2:
			levelled_at = sim.tick
		if fighter.health != 0 or sim.expedition.battle == null:
			break
	assert_null(sim.expedition.battle, "the fight ended")
	assert_eq(fighter.health, 0, "the fallen one stayed down in the fight")
	assert_gt(levelled_at, -1, "the fallen one levelled in the fight")
	for hero: Hero in sim.party.heroes:
		assert_eq(hero.xp, fallen.xp, "%s holds the same XP as the fallen" % hero.class_id)
		assert_eq(hero.level, 2, "%s is level 2" % hero.class_id)
	assert_eq(fallen.health, 0, "the fallen one is still down after the fight")
	assert_false(fallen.is_alive(), "until it is revived")
	_fallen_learn_from(&"quest")
	_fallen_learn_from(&"cache")


## A rune stone's reward or a cache ([param source]) paid with the first hero down, one XP short
## of level 2: every hero is given the XP, and the fallen one levels and stays down.
func _fallen_learn_from(source: StringName) -> void:
	var sim := Simulation.new(SEED)
	var run: Expedition = sim.expedition
	for hero: Hero in sim.party.heroes:
		hero.xp = Hero.xp_for_level(2) - 1
	var fallen: Hero = sim.party.heroes[0]
	fallen.health = 0
	var worker: int = sim.party.heroes[1].id
	if source == &"quest":
		run.work._quest = &"rune_stone"
		run.work._key = Vector2i(run.depth, 0)
		run.work._worker = worker
		run.work.step(run)
	else:
		run.side_path = 0
		run._side._opener = worker
		run._side._pay(run)
	sim.drain_events()
	assert_gt(fallen.xp, Hero.xp_for_level(2) - 1, "%s: the fallen one is given XP" % source)
	for hero: Hero in sim.party.heroes:
		assert_eq(hero.xp, fallen.xp, "%s: %s holds the same XP" % [source, hero.class_id])
	assert_eq(fallen.level, 2, "%s: the fallen one levelled" % source)
	assert_eq(fallen.health, 0, "%s: and stays down" % source)


# --- R6 ------------------------------------------------------------------------


func test_r6_old_saves_load() -> void:
	var data: Dictionary = _through_json(Simulation.new(SEED).to_save())
	assert_eq(SaveChecks.whole(data["version"]), 13, "the save's version is still 13")
	var heroes: Array = data["heroes"]
	heroes[0]["level"] = 60
	heroes[0]["xp"] = 86_730
	var power: TrainingDef = Content.training(Content.training_ids()[0])
	heroes[1]["level"] = 150
	heroes[1]["xp"] = 554_280
	heroes[1]["paragon"][String(power.id)] = 126
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "nothing refuses it")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	var sixty: Hero = loaded.party.heroes[0]
	assert_eq(sixty.level, 60, "the level-60 hero stays 60")
	assert_eq(sixty.xp, Hero.xp_for_level(60), "at the start of 60")
	var past: Hero = loaded.party.heroes[1]
	assert_eq(past.level, 100, "a level past the cap becomes the cap")
	assert_eq(past.xp, Hero.xp_for_level(100), "with the cap's XP")
	assert_true(past.paragon.is_empty(), "its paragon points given back")
	assert_eq(past.paragon.points(), 76, "all 76 unspent")
	var saved: Dictionary = _through_json(loaded.to_save())
	var again: Simulation = Simulation.from_save(saved)
	assert_not_null(again, "the new save loads")
	if again != null:
		assert_eq(_through_json(again.to_save()), saved, "and loads unchanged")
