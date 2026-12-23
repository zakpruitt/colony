extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/297-nothing-asked-is-forgotten/spec.md, one per requirement.

const SEED: int = 5
const FIELDED: int = 2
const BENCHED: int = 5
const NEXT: StringName = &"claypits"


func before_each() -> void:
	_sim = Simulation.new(SEED)


## The game of [param sim] saved, written as text, read back and loaded.
func _reloaded(sim: Simulation) -> Simulation:
	var data: Dictionary = JSON.parse_string(JSON.stringify(sim.to_save()))
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	return Simulation.from_save(data)


## A hero of the first class not in the party on the bench, its artifact found.
func _bench_one(sim: Simulation) -> Hero:
	for id: StringName in Content.hero_class_ids():
		if sim.party.has_class(id):
			continue
		var made := Hero.new(BENCHED, Content.hero_class(id))
		made.upgrades = sim.party.upgrades
		made.health = made.max_health()
		sim.party.artifacts.append(id)
		sim.party.bench.append(made)
		return made
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_a_waiting_swap_is_kept() -> void:
	assert_false(_sim.to_save().has("plans"), "nothing waits, nothing is written")
	var coming: Hero = _bench_one(_sim)
	var leaving: StringName = _sim.party.hero(FIELDED).class_id
	_sim.roster.swap(BENCHED, FIELDED)
	assert_eq(_sim.roster.waiting().size(), 1, "setup: it waits for a rest")
	var loaded: Simulation = _reloaded(_sim)
	assert_eq(loaded.roster.waiting().size(), 1, "it still waits")
	if loaded.roster.waiting().size() != 1:
		return
	var asked: Vector2i = loaded.roster.waiting()[0]
	assert_eq(loaded.party.hero(asked.x).class_id, coming.class_id, "the same hero coming")
	assert_eq(loaded.party.hero(asked.y).class_id, leaving, "for the same one")
	loaded.expedition.state = Expedition.State.RESTING
	loaded.roster.apply(loaded.tick)
	assert_true(
		loaded.party.heroes.any(func(hero: Hero) -> bool: return hero.class_id == coming.class_id),
		"and is made at the next rest"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_waiting_journey_is_kept() -> void:
	_sim.expedition.travel.open[NEXT] = true
	_sim.set_destination(NEXT, 3)
	assert_eq(_sim.expedition.travel.pending_area, NEXT, "setup: not left yet")
	var loaded: Simulation = _reloaded(_sim)
	assert_eq(loaded.expedition.travel.pending_area, NEXT, "it is still asked for")
	assert_eq(loaded.expedition.travel.pending_stage, 3, "to the same stage")
	loaded.step()
	assert_eq(loaded.expedition.state, Expedition.State.JOURNEYING, "and the party leaves")
	assert_eq(loaded.expedition.area, NEXT, "for it")
	_sim.expedition.command_target_depth(4)
	assert_eq(_reloaded(_sim).expedition.target_depth, 4, "a stage asked for is kept too")


# --- R3 ------------------------------------------------------------------------


func test_r3_bad_plans_are_refused() -> void:
	var refusals: Array[Array] = [
		[[], "plans: not a dictionary of plans"],
		[{"swaps": 3}, "plans.swaps: not a list of swaps"],
		[{"swaps": [["knight"]]}, "plans.swaps[0]: not two hero classes"],
		[{"swaps": [["knight", "no_such"]]}, "plans.swaps[0]: not two hero classes"],
		[{"area": "no_such", "stage": 1}, "plans.area: unknown area 'no_such'"],
		[{"area": "claypits", "stage": 0}, "plans.stage: below 1"],
	]
	for refusal: Array in refusals:
		var data: Dictionary = _sim.to_save()
		data["plans"] = refusal[0]
		var problem: String = refusal[1]
		assert_eq(Simulation.save_problems(data), PackedStringArray([problem]), problem)
	# A swap of heroes no longer where it says, and a closed area, are only dropped.
	var stale: Dictionary = _sim.to_save()
	stale["plans"] = {"swaps": [["knight", "mage"]], "area": "claypits", "stage": 1}
	var loaded: Simulation = Simulation.from_save(stale)
	assert_eq(loaded.roster.waiting().size(), 0, "no swap of two who both go down")
	assert_eq(loaded.expedition.travel.pending_area, &"", "no journey to a closed area")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_beaten_guardian_is_not_a_goal_again() -> void:
	var stage: int = Expedition.GUARDIAN_EVERY
	for depth: int in [stage, 2 * stage]:
		var sim := Simulation.new(SEED)
		_stand_at(sim, depth)
		assert_eq(_guardian_goals(_reloaded(sim)), 1, "stage %d: a goal until it is beaten" % depth)
		sim.expedition.travel.note_beaten(sim.expedition.area, depth)
		assert_eq(_guardian_goals(_reloaded(sim)), 0, "stage %d: and never again" % depth)
	# A save that says only that the area's guardian fell means its first.
	var old := Simulation.new(SEED)
	_stand_at(old, stage)
	old.expedition.travel.guardians_beaten[old.expedition.area] = true
	assert_false(old.to_save().has("guardian_stages"), "setup: no stage in the save")
	assert_eq(_guardian_goals(_reloaded(old)), 0, "an older save knows it too")
	_stand_at(old, 2 * stage)
	assert_eq(_guardian_goals(_reloaded(old)), 1, "but not the next one")


func test_r4_a_fight_won_is_what_counts() -> void:
	for hero: Hero in _sim.party.heroes:
		hero.gain_xp(Hero.xp_for_level(60) - hero.xp)
		hero.health = hero.max_health()
	var stage: int = 2 * Expedition.GUARDIAN_EVERY
	before_guardian(_sim, stage)
	assert_eq(_sim.expedition.travel.beaten_stage(_sim.expedition.area), 0, "setup: none yet")
	for i: int in LIMIT_TICKS_5_MIN:
		_sim.step()
		if _sim.expedition.travel.is_beaten(_sim.expedition.area):
			break
	assert_eq(_sim.expedition.travel.beaten_stage(_sim.expedition.area), stage, "its stage is kept")


func _stand_at(sim: Simulation, depth: int) -> void:
	sim.expedition.deepest_depth = depth
	sim.expedition.last_stable_depth = depth
	sim.expedition.target_depth = depth


## How many of the goals shown over [param sim] are a guardian's.
func _guardian_goals(sim: Simulation) -> int:
	_make_hud(sim)
	_hud.advance(STEP)
	var count: int = 0
	for goal: Goals.Goal in _hud.goals.applicable():
		count += int(goal.kind == Goals.Kind.GUARDIAN)
	return count


# --- R5 ------------------------------------------------------------------------


func test_r5_a_draught_says_what_it_raises() -> void:
	var tab := HeroStatsTab.new(_sim, _sim.party.heroes[0].id, 400.0)
	add_child_autofree(tab)
	tab.refresh()
	assert_false(tab.line(&"stat_damage").contains("draught"), "none runs")
	for id: StringName in Content.draught_ids():
		var def: DraughtDef = Content.draught(id)
		_sim.draughts.restore(id, 100)
		tab.refresh()
		var words: String = "+%d%% %s" % [roundi(def.amount * 100.0), def.display_name]
		var damage: bool = def.stat == UpgradeDef.Stat.DAMAGE
		var health: bool = def.stat == UpgradeDef.Stat.HEALTH
		assert_eq(tab.line(&"stat_damage").contains(words), damage, "%s by Damage" % id)
		assert_eq(tab.line(&"stat_health").contains(words), health, "%s by Health" % id)
