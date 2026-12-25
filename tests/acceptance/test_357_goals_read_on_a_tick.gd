extends HudFixture
## Acceptance tests for specs/357-goals-read-on-a-tick/spec.md: R1 and R2. R3 is the pull
## request's measure and R4 the older tests.

const SEED: int = 357
const AWAY: StringName = &"claypits"
const GUARDIAN_STAGE: int = 5
const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const LOCKPICKER: StringName = &"lockpicker"
## Frames played between two steps: more than the game ever has there.
const STILL_FRAMES: int = 30
## How far a goal's bar may stand from a fresh one: the Camp's moves by hundredths of its price.
const BAR_STEP: float = 0.0101

## Goals that hear all the tracker hears and are never advanced: what it should show now.
var _fresh: Goals


func after_each() -> void:
	# What the played frames freed goes now, not into a list of orphans.
	await get_tree().process_frame
	await get_tree().process_frame
	super()


## The HUD over [param sim] and [member _fresh] beside it.
func _follow_goals(sim: Simulation) -> void:
	_make_hud(sim)
	_fresh = Goals.new()
	add_child_autofree(_fresh)
	_fresh.setup(sim, _world, null, null, _hud.area_map)


# --- R1 ------------------------------------------------------------------------


## [param edit] is made with no step: the goals do one full reading in the next frame, and none in
## the frame after it.
func _assert_read_once(what: String, edit: Callable) -> void:
	var before: int = _hud.goals.readings
	edit.call()
	_hud.goals.advance(STEP)
	assert_eq(_hud.goals.readings - before, 1, "%s: read in the next frame" % what)
	_hud.goals.advance(STEP)
	assert_eq(_hud.goals.readings - before, 1, "%s: and only then" % what)


func test_r1_between_two_steps_the_goals_work_nothing_out() -> void:
	_make_hud(Simulation.new(SEED))
	_frame()
	var before: int = _hud.goals.readings
	for i: int in STILL_FRAMES:
		_frame(0)
	assert_eq(_hud.goals.readings, before, "nothing moved between two steps")
	_frame()
	assert_eq(_hud.goals.readings, before + 1, "a step: read once")
	for i: int in STILL_FRAMES:
		_frame(0)
	assert_eq(_hud.goals.readings, before + 1, "and still again")


func test_r1_what_moves_without_a_step_is_read() -> void:
	_make_hud(Simulation.new(SEED))
	_frame()
	var e: Expedition = _sim.expedition
	var hero: Hero = _sim.party.heroes[0]
	# Another of its class, grown, for the nodes to take.
	var raised: Hero = Simulation.new(SEED).party.heroes[0]
	raise(raised, 10)
	var kinds: Dictionary[String, Callable] = {
		"target stage": func() -> void: e.target_depth += 1,
		"Auto": func() -> void: _sim.set_auto_push(not e.auto_push),
		"guardian order": func() -> void: e.guardian_order = Expedition.GuardianOrder.HOLD,
		"stage": func() -> void: e.depth += 1,
		"a loss to a guardian": func() -> void: e.wariness.begin(e, GUARDIAN_STAGE),
		"gold": func() -> void: _sim.party.gold += 1,
		"a hero's skill": func() -> void: _sim.set_skill(hero.id, LOCKPICKER),
		"a hero's XP": func() -> void: hero.gain_xp(1),
		"a hero's talents": func() -> void: hero.set_talents(_spent_nodes(raised)),
		"a skill's practice": func() -> void: _sim.party.skills.train(LOCKPICKER, 1),
		"a workshop's level": func() -> void: _sim.works.restore_workshop(KILN, 1, 0, 0, 0),
		"a great work's stage": func() -> void: _sim.works.great.restore(BEACON, 1),
		"an area to visit": func() -> void: _hud.area_map.news.to_visit.append(AWAY),
		"an area visited": func() -> void: _hud.area_map.news.visited[AWAY] = true,
	}
	for what: String in kinds:
		_assert_read_once(what, kinds[what])
	var before: int = _hud.goals.readings
	press(KEY_G)
	assert_false(_hud.goals.is_shown(), "G hides them at once")
	assert_eq(_hud.goals.readings, before + 1, "G: read once")


# --- R2 ------------------------------------------------------------------------


## True, or a failed test, as the goals shown, but for the ones celebrating, are a fresh reading's.
func _is_up_to_date(what: String) -> bool:
	var celebrating: Array[String] = []
	var shown: Array[Goals.Goal] = []
	for i: int in _hud.goals.count():
		if _hud.goals.is_finished(i):
			celebrating.append(_hud.goals.goal_at(i).key)
		else:
			shown.append(_hud.goals.goal_at(i))
	var wanted: Array[Goals.Goal] = []
	for goal: Goals.Goal in _fresh.applicable():
		if not celebrating.has(goal.key) and wanted.size() + celebrating.size() < Goals.MOST:
			wanted.append(goal)
	var right: bool = shown.size() == wanted.size()
	for i: int in shown.size() if right else 0:
		right = right and _goal_words(shown[i]) == _goal_words(wanted[i])
		right = right and absf(shown[i].progress - wanted[i].progress) < BAR_STEP
	if not right:
		fail_test(
			"%s, tick %d: %s for %s" % [what, _sim.tick, _all_words(shown), _all_words(wanted)]
		)
	return right


static func _goal_words(goal: Goals.Goal) -> String:
	return " | ".join([goal.key, goal.sentence, goal.detail, goal.hint, "%d" % goal.hero_id])


static func _all_words(goals: Array[Goals.Goal]) -> Array[String]:
	var all: Array[String] = []
	for goal: Goals.Goal in goals:
		all.append("%s (%.3f)" % [_goal_words(goal), goal.progress])
	return all


## Plays a tick a frame, the goals up to date in each, until [param done] is true (true), or for
## [param ticks] ticks, or until they are not (false). Notes each state met in [param met].
func _play_up_to_date(
	what: String, ticks: int, met: Dictionary[Expedition.State, bool], done: Callable
) -> bool:
	for i: int in ticks:
		_frame()
		met[_sim.expedition.state] = true
		if not _is_up_to_date(what):
			return false
		if done.call():
			return true
	return false


## [param command] is given with no step: the goals are up to date in the frame after it, and in
## the one after the step that follows.
func _give(what: String, command: Callable) -> void:
	command.call()
	_frame(0)
	_is_up_to_date("%s, before a step" % what)
	_frame()
	_is_up_to_date("%s, after a step" % what)


func test_r2_a_goal_is_never_late_in_any_state() -> void:
	var met: Dictionary[Expedition.State, bool] = {}
	var never: Callable = func() -> bool: return false
	_follow_goals(Simulation.new(SEED))
	var level: int = _sim.party.heroes[0].level
	_play_up_to_date("a new party", 1500, met, never)
	assert_gt(_sim.party.heroes[0].level, level, "a level gained on the way")
	# Weak enough to be hurt, rest and fall, on stages with quests and a guardian.
	set_party_level(_sim, 4)
	_hunting_on(3, 3)
	_give("Auto on", func() -> void: _sim.set_auto_push(true))
	_play_up_to_date("a weak party", 3000, met, never)
	assert_true(_guardian_wipe(GUARDIAN_STAGE), "setup: beaten by the guardian")
	_give("a target", func() -> void: _sim.set_target_depth(GUARDIAN_STAGE + 1))
	_play_up_to_date("a wary party", 1000, met, never)
	_give("Hold", func() -> void: _sim.set_guardian_order(Expedition.GuardianOrder.HOLD))
	_give(
		"a skill",
		func() -> void: _sim.set_skill(_sim.party.heroes[0].id, _sim.party.heroes[1].skill)
	)
	_sim.expedition.travel.open[AWAY] = true
	_give("a journey", func() -> void: _sim.set_destination(AWAY, 1))
	_play_up_to_date("a journey", 1000, met, never)
	for state: String in Expedition.State:
		var which: Expedition.State = Expedition.State[state]
		assert_true(met.has(which), "the run meets %s" % state)


func test_r2_a_goal_is_never_late_when_something_is_bought_built_or_beaten() -> void:
	var met: Dictionary[Expedition.State, bool] = {}
	_follow_goals(Simulation.new(SEED))
	raise_party(_sim, 40)
	before_guardian(_sim, GUARDIAN_STAGE, 0.0, true, true)
	_frame()
	assert_ne(_line("Beat the %s" % _guardian_name(GUARDIAN_STAGE)), -1, "setup: its goal shows")
	var beaten: Callable = func() -> bool:
		return _sim.expedition.travel.beaten_stage(_sim.expedition.place) >= GUARDIAN_STAGE
	assert_true(_play_up_to_date("the guardian", 3000, met, beaten), "a guardian beaten")

	var upgrade: StringName = Content.upgrade_ids()[0]
	_sim.party.gold = 1_000_000
	for id: StringName in Content.resource_ids():
		_sim.party.set_resource(id, 1000)
	_frame()
	var rank: int = _sim.upgrades.rank(upgrade)
	_give("a purchase", func() -> void: _sim.camp.buy_upgrade(upgrade))
	assert_eq(_sim.upgrades.rank(upgrade), rank + 1, "an upgrade bought")

	var hero: Hero = _sim.party.heroes[0]
	var node: StringName = AbilityTree.open(hero.def(), hero.talents())[0]
	_give("a talent", func() -> void: _sim.training.take_talent(hero.id, node))
	assert_has(hero.talents(), node, "a talent point spent")

	for area: StringName in Content.area_ids():
		_sim.expedition.travel.open[area] = true
	_give("a workshop", func() -> void: _sim.works.build(KILN))
	assert_eq(_sim.works.level(KILN), 1, "a workshop built")
	_sim.works.restore_material(&"firebrick", Content.great_work(BEACON).stage_prices[0])
	_frame()
	_give("a great work", func() -> void: _sim.works.raise(BEACON))
	assert_eq(_sim.works.stage(BEACON), 1, "a great work begun")
	_play_up_to_date("after it", 300, met, func() -> bool: return false)
