extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/201-loose-ends-of-the-room-round/spec.md, one per requirement (R1's
## rule is tried in tools/tests/, R5 is the rest of the suite): a fight ended by hand, a chamber
## looked at, an expedition made alone, and the stage list's answers no other test holds.

const SEED: int = 1
## R3's run: its length, and the state hash at the end of each of its minutes and the fingerprint
## of its events, as the unchanged code played them.
const RUN_MINUTES: int = 20
const RUN_HASHES: Array[int] = [
	3621998613,
	1689366097,
	2048568955,
	2458210489,
	3018687947,
	2806828759,
	1100222215,
	3834725889,
	3128658198,
	2909828823,
	1143626242,
	2850633686,
	1080229989,
	3000928153,
	3347752153,
	2002827096,
	1902394191,
	266691271,
	812348893,
	4126926065,
]
const RUN_EVENTS: int = 3528158516
## R2: ticks the run is read through, and how many chambers are looked at in each.
const READ_TICKS: int = 600
const READS_A_TICK: int = 1000
## R4: the party's stage, deeper than the list is long, and the furthest it has been, far enough
## below for the list to scroll the party's row to its top.
const DEEP: int = 23
const DEEPEST: int = 40

# --- R1 ------------------------------------------------------------------------


func test_r1_a_fight_ended_by_hand_leaves_the_chamber_right() -> void:
	var ended := Simulation.new(SEED)
	raise_party(ended, 10)
	assert_true(_to_a_fight(ended), "the party meets its first fight")
	var e: Expedition = ended.expedition
	var room := Vector2i(e.depth, e.chamber().index)
	ended.drain_events()
	end_fight(ended)
	assert_null(e.battle, "no battle")
	assert_eq(e.state, Expedition.State.TRAVELLING, "the party travels on")
	assert_eq(e.chambers.fought, Vector2i(0, -1), "no chamber is thought fought in")
	assert_false(e.chambers.is_populated(room.x, room.y), "the chamber is empty")
	assert_gt(ChamberRules.refill_tick(e, room.x, room.y), ended.tick, "cleared, refilling later")
	var x: float = e.x
	ended.step()
	var told: Array[SimEvent] = _of_kind(ended.drain_events(), SimEvent.Kind.ENCOUNTER_ENDED)
	assert_eq(told.size(), 1, "the end of the fight is told")
	if told.size() == 1:
		assert_eq(told[0].amount, room.y, "of its chamber")
		assert_true(told[0].flag, "as won")
	assert_eq(e.state, Expedition.State.TRAVELLING, "the next step walks on")
	assert_ne(e.x, x, "and the party moves")
	var next_ended: Array = _next_fight(ended)

	var won := Simulation.new(SEED)
	raise_party(won, 10)
	assert_true(_to_a_fight(won), "the same fight in a run that plays it")
	var done: bool = step_until(
		won, func() -> bool: return won.expedition.battle == null, LIMIT_TICKS_3_MIN
	)
	assert_true(done, "the fight ends")
	assert_false(won.expedition.chambers.is_populated(room.x, room.y), "won: the chamber is empty")
	var next_won: Array = _next_fight(won)
	assert_false(next_won.is_empty(), "a next fight in the run that won")
	assert_eq(next_ended, next_won, "the next fight starts as in the run where the fight was won")


# --- R2 ------------------------------------------------------------------------


func test_r2_looking_at_a_chamber_changes_nothing() -> void:
	var read := Simulation.new(SEED)
	var left := Simulation.new(SEED)
	var asked: int = 0
	var cleared: bool = false
	for i: int in READ_TICKS:
		read.step()
		left.step()
		var e: Expedition = read.expedition
		var rooms: int = e.labyrinth.level(e.depth).chambers.size()
		for n: int in READS_A_TICK:
			var held: ChamberState = e.chambers.kept(e.depth, n % rooms)
			cleared = cleared or held.cleared_tick >= 0
			asked += 1
		assert_eq(read.state_hash(), left.state_hash(), "tick %d: the same state" % read.tick)
		if read.state_hash() != left.state_hash():
			return
	assert_eq(asked, READ_TICKS * READS_A_TICK, "asked a thousand times a tick")
	assert_true(cleared, "the run cleared a chamber the reads saw")


# --- R3 ------------------------------------------------------------------------


func test_r3_an_expedition_made_alone_knows_its_progress() -> void:
	var party := Party.new()
	var run := Expedition.new(Labyrinth.new(SEED, ""), party, SimRng.new(SEED).fork("expedition"))
	run.last_stable_depth = 3
	run.deepest_depth = 5
	assert_eq(run.travel.progress_of(run.area), Vector2i(3, 5), "the area it is in")
	for area: StringName in Content.area_ids():
		if area != run.area:
			assert_eq(run.travel.progress_of(area), Vector2i(1, 0), "%s: never entered" % area)


func test_r3_a_run_is_what_it_was() -> void:
	var sim: Simulation = winding_simulation(SEED)
	var hashes: Array[int] = []
	var lines: PackedStringArray = []
	var fights: int = 0
	for minute: int in RUN_MINUTES:
		for i: int in ticks_in(60.0):
			sim.step()
			for e: SimEvent in sim.drain_events():
				lines.append(
					(
						"%d %d %d %d %d %s"
						% [e.kind, e.tick, e.source_id, e.target_id, e.amount, e.ability_id]
					)
				)
				if e.kind == SimEvent.Kind.ENCOUNTER_STARTED:
					fights += 1
		for area: StringName in Content.area_ids():
			lines.append("%s %s" % [area, sim.expedition.travel.progress_of(area)])
		hashes.append(sim.state_hash())
	assert_eq(hashes, RUN_HASHES, "the state hash at each minute's end")
	assert_eq("\n".join(lines).hash(), RUN_EVENTS, "the run's events, %d of them" % lines.size())
	assert_gt(fights, 20, "the party fights through the run: %d fights" % fights)
	assert_gt(sim.expedition.deepest_depth, 2, "and goes deeper than the first stages")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_up_arrow_sits_in_the_caption() -> void:
	var list: StageList = _deep_list()
	list.scroll.by(2)
	_settle()
	assert_true(list.scroll.points_up(), "setup: the party above the view")
	var size: Vector2 = StageList.ARROW_SIZE
	var at := Vector2(
		StageList.WIDTH - StageList.PADDING - size.x,
		floorf((StageList.CAPTION_HEIGHT - size.y) / 2.0)
	)
	assert_eq(list.layout.arrow_rect(), Rect2(at, size), "right of the caption, in its row")


func test_r4_the_down_arrow_sits_on_the_bottom_edge() -> void:
	var list: StageList = _deep_list()
	list.scroll.by(-6)
	_settle()
	assert_false(list.scroll.points_up(), "setup: the party below the view")
	var size: Vector2 = StageList.ARROW_SIZE
	var at := Vector2(
		floorf((StageList.RAIL_LEFT + StageList.RAIL_RIGHT + 1.0 - size.x) / 2.0),
		list.size.y - size.y
	)
	assert_eq(list.layout.arrow_rect(), Rect2(at, size), "under the rail, on the panel's edge")


func test_r4_the_partys_row_on_top_points_up() -> void:
	var list: StageList = _deep_list()
	list.scroll.by(StageList.ABOVE)
	_settle()
	assert_false(list.scroll.is_following(), "setup: scrolled away")
	assert_eq(list.scroll.first(), DEEP, "the party's row is the top row")
	assert_true(list.scroll.points_up(), "the arrow points up, back to the party's view")


func test_r4_a_rung_eases_and_a_long_jump_snaps() -> void:
	var list: StageList = _deep_list()
	var scroll: StageScroll = list.scroll
	var start: float = scroll.top
	scroll.by(1)
	_hud.advance(STEP)
	assert_gt(scroll.top, start, "a frame after a scroll of one rung: on its way")
	assert_lt(scroll.top, start + 1.0, "and not there yet")
	for i: int in 60:
		_hud.advance(STEP)
	assert_eq(scroll.top, start + 1.0, "there within a second")
	var far: int = StageList.RUNGS + 2
	scroll.by(far)
	_hud.advance(STEP)
	assert_eq(scroll.top, start + 1.0 + far, "a jump longer than the list: there a frame later")


func test_r4_the_diamond_sits_in_its_rung() -> void:
	var list: StageList = _deep_list()
	var rung: Rect2 = list.layout.rung_rect(DEEP)
	var diamond: Rect2 = list.layout.mark_rect(DEEP, &"diamond")
	var middle: float = floorf((StageList.RAIL_LEFT + StageList.RAIL_RIGHT + 1.0) / 2.0)
	var box := Rect2(middle - 6.0, rung.position.y + StageList.PITCH / 2.0 - 6.0, 13.0, 12.0)
	assert_eq(diamond, box, "on the rail, in the middle of the party's row")
	assert_true(rung.encloses(diamond), "within the row")
	assert_false(list.layout.mark_rect(DEEP + 1, &"diamond").has_area(), "not on another row")


# --- Helpers -------------------------------------------------------------------


## Steps [param sim] until a fight is on; true if one began.
func _to_a_fight(sim: Simulation) -> bool:
	return step_until(sim, func() -> bool: return sim.expedition.battle != null, LIMIT_TICKS_3_MIN)


## Steps [param sim] until its next fight begins: [depth, chamber, each monster's id and kind],
## or empty if none began.
func _next_fight(sim: Simulation) -> Array:
	for i: int in LIMIT_TICKS_3_MIN:
		sim.step()
		var battle: Battle = sim.expedition.battle
		if battle != null:
			var found: Array = [sim.expedition.depth, sim.expedition.chamber().index]
			for monster: Combatant in battle.monsters:
				found.append([monster.id, monster.def_id])
			return found
	return []


## The stage list over a party on stage [constant DEEP], its view settled on the party's row.
func _deep_list() -> StageList:
	var sim := Simulation.new(SEED)
	_make_hud(sim, true, Vector2i(960, 540))
	_ui.set_process(false)
	_ui.tip.set_process(false)
	_hunting_on(DEEP, DEEP - 2)
	sim.expedition.deepest_depth = DEEPEST
	_settle()
	assert_eq(_ladder().scroll.first(), DEEP - StageList.ABOVE, "setup: the party's row in view")
	return _ladder()
