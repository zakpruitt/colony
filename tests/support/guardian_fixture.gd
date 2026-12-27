class_name GuardianFixture
extends FrameFixture
## A test of a guardian's move on screen: the whole main scene in the real fight of the guardian
## that has it, a tick a frame at the game's pace ([method _met_with], [method _play_on]). Nobody
## falls, as no blow can fell anyone, and the heroes hold their abilities back, so a wind-up
## ([method _begin_move]) runs to its end unless the test ends it.

const MOVES: Array[StringName] = [&"royal_slam", &"quake", &"grave_chill", &"ember_breath"]
## Ticks into the fight before a test begins: the heroes are at their places by then.
const SETTLE: int = 40
const FAR: int = 1_000_000
## Everyone's health in such a fight: a guardian fells a hero of a young party with one blow.
const NEVER_FALLS: int = 100_000_000

## A tick in seconds on the wall.
var _tick_seconds: float = GamePace.real_of_ticks(1)
## What the world was told since [method _begin_move] last cleared it.
var _told: Array[SimEvent] = []
## The guardian [method _met_with] last put the party before.
var _boss_id: int = -1

# --- Helpers -------------------------------------------------------------------


## The main scene in the fight with the guardian that has [param move], everyone at their places.
func _met_with(move: StringName) -> Main:
	var area: AreaDef = ShowcaseGuardians.area_of(move)
	var main: Main = _main(ROOM_LARGE)
	main.ui.set_process(false)
	var sim: Simulation = main.simulation
	set_party_level(sim, area.level_at(area.guardian_stage) + 2)
	if sim.expedition.place != area.id:
		sim.expedition.travel.open[area.id] = true
		sim.set_destination(area.id, 1)
		var arrived: bool = step_until(
			sim,
			func() -> bool:
				return (
					sim.expedition.place == area.id
					and sim.expedition.state != Expedition.State.JOURNEYING
				),
			LIMIT_TICKS
		)
		assert_true(arrived, "setup: in %s" % area.id)
	before_guardian(sim, area.guardian_stage)
	assert_true(
		_until(main, func() -> bool: return _boss(main) != null), "setup: %s's fight" % move
	)
	_boss_id = _boss(main).id
	for fighter: Combatant in sim.expedition.battle.fighters():
		fighter.max_health = NEVER_FALLS
	main.world.sim_event.connect(func(event: SimEvent) -> void: _told.append(event))
	_play_on(main, SETTLE)
	return main


func _boss(main: Main) -> Combatant:
	return CombatEffects.battle_guardian(main.simulation)


## Plays [param ticks] frames of a tick, everyone kept whole and every ability held back.
func _play_on(main: Main, ticks: int) -> void:
	for i: int in ticks:
		var battle: Battle = main.simulation.expedition.battle
		if battle != null:
			for fighter: Combatant in battle.heroes + battle.monsters:
				if fighter.is_alive():
					fighter.health = fighter.max_health
				for ability: AbilityDef in fighter.abilities:
					fighter.action_ready_tick[ability.id] = FAR
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		main.world.ambience.advance(_tick_seconds)  # the room comes out of the dark


## Has the guardian of [param main] begin [param move] now; returns the ticks of its wind-up.
func _begin_move(main: Main, move: StringName) -> int:
	var boss: Combatant = _boss(main)
	for i: int in 60:
		if boss.state == Combatant.State.IDLE and boss.statuses.is_empty():
			break
		_play_on(main, 1)
	for i: int in 60:
		_told.clear()
		boss.action_ready_tick[move] = 0
		_frame(main, 1, _tick_seconds, [&"effects", &"hud"])
		boss.action_ready_tick[move] = FAR
		if boss.pending_action != null and boss.pending_action.id == move:
			return ticks_in(Content.ability(move).windup)
	fail_test("setup: %s begins" % move)
	return 0


## Every piece on the effects layer under [param budget].
func _pieces_of(main: Main, budget: StringName) -> Array[Node2D]:
	return main.world.fx.nodes(budget)


## What the landing shows, each part and how many of it.
func _landing_parts(main: Main) -> Dictionary[String, int]:
	var parts: Dictionary[String, int] = {}
	for piece: Node2D in _pieces_of(main, GuardianLook.LANDING):
		var part: String = "something else"
		if piece is RoyalSlamLook.Burst:
			part = "burst"
		elif piece is QuakeLook.Crack:
			part = "crack"
		elif piece is GraveChillLook.Shaft:
			part = "shaft"
		elif piece is EmberBreathLook.Sweep:
			part = "sweep"
		parts[part] = parts.get(part, 0) + 1
	for piece: Node2D in _pieces_of(main, GuardianLook.CLING):
		var frost: bool = (piece as FxCling).what() == FxCling.Kind.FROST
		var part: String = "frost" if frost else "embers"
		parts[part] = parts.get(part, 0) + 1
	return parts


## The parts [param move]'s landing should show when it hits [param hit] heroes.
static func _parts_due(move: StringName, hit: int) -> Dictionary[String, int]:
	match move:
		&"royal_slam":
			return {"burst": 1}
		&"quake":
			return {"crack": 1}
		&"grave_chill":
			return {"shaft": hit, "frost": hit}
	return {"sweep": 1, "embers": hit}
