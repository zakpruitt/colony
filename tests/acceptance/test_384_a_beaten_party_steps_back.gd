extends HudFixture
## Acceptance tests for specs/384-a-beaten-party-steps-back/spec.md, one per requirement: where a
## beaten party stands up, where a saved one does, and the lines that say so.

const SEED: int = 384
## The area's last safe stage, one nearer the top the party was sent to, and one past it.
const SAFE: int = 12
const SENT: int = 3
const PAST: int = 14
## A guardian's stage nearer the top than the safe one, and a stage between that and the next
## guardian's, for a party on its way up.
const GUARDED: int = 5
const ON_ITS_WAY: int = 9
## The weak party's level, the game minutes it plays, and the most falls it may have in them. (It
## had over a hundred while it stood up on the stage that beat it.)
const WEAK: int = 6
const PLAYED_MINUTES: int = 30
const MOST_FALLS: int = 10


func before_each() -> void:
	super()
	_make_hud(Simulation.new(SEED))


# --- Helpers -------------------------------------------------------------------


## Puts the party on [param stage] of an area safe to [constant SAFE], heading for
## [param target], Auto off.
func _heading(stage: int, target: int) -> Expedition:
	_hunting_on(stage, SAFE)
	_sim.expedition.target_depth = target
	_hud.advance(STEP)
	return _sim.expedition


## Plays until the beaten party stands again. Returns the stages PARTY_REVIVED tells; empty when it
## does not stand up.
func _stands_up() -> Array[int]:
	var told: Array[int] = []
	for event: SimEvent in run_until_told(_sim, SimEvent.Kind.PARTY_REVIVED, ticks_in(30)):
		if event.kind == SimEvent.Kind.PARTY_REVIVED:
			told.append(event.amount)
	return told


## The party [method Simulation.from_save] stands up from what the one playing saves now.
func _loaded() -> Expedition:
	var loaded: Simulation = Simulation.from_save(_through_json(_sim.to_save()))
	assert_not_null(loaded, "setup: it loads")
	return loaded.expedition if loaded != null else null


# --- R1 ------------------------------------------------------------------------


func test_r1_it_steps_back_to_the_last_safe_stage_before() -> void:
	var stands: Dictionary[int, int] = {
		1: 1, SENT: SENT - 1, SAFE: SAFE - 1, SAFE + 1: SAFE, PAST: SAFE
	}
	for fell: int in stands:
		var e: Expedition = _heading(fell, fell)
		assert_eq(e.falls_back_to(), stands[fell], "on %d: it says so before" % fell)
		assert_true(_lose_next_fight(), "setup: beaten on %d" % fell)
		var place: Vector3 = e.revival_place()
		assert_eq(int(place.y), stands[fell], "fallen on %d: where the world will show it" % fell)
		assert_eq(_stands_up(), [stands[fell]] as Array[int], "fallen on %d: told" % fell)
		assert_eq(e.depth, stands[fell], "fallen on %d: it stands" % fell)
		assert_eq(e.target_depth, stands[fell], "fallen on %d: and stays" % fell)
		assert_eq(e.x, place.x, "fallen on %d: at the doorway" % fell)
		assert_eq(e.last_stable_depth, SAFE, "fallen on %d: the safe stage is what it was" % fell)


func test_r1_a_weak_party_finds_the_stage_it_can_hold() -> void:
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK)
	put_on_stage(sim, SAFE, SAFE, SAFE)
	var falls: int = 0
	for event: SimEvent in run_ticks(sim, ticks_in(60.0 * PLAYED_MINUTES)):
		falls += int(event.kind == SimEvent.Kind.PARTY_WIPED)
	assert_between(falls, 1, MOST_FALLS, "falls in %d game minutes" % PLAYED_MINUTES)
	assert_lt(sim.expedition.depth, SAFE, "it is nearer the top")
	for hero: Hero in sim.party.heroes:
		assert_gt(hero.level, WEAK + 1, "%s has grown there" % hero.def().display_name)


# --- R2 ------------------------------------------------------------------------


func test_r2_one_its_guardian_beat_stays() -> void:
	for safe: int in [SAFE, GUARDED - 1]:
		assert_true(_guardian_wipe(GUARDED), "setup: beaten by the guardian")
		var e: Expedition = _sim.expedition
		# The fixture leaves the stage before it as the last held.
		assert_eq(e.falls_back_to(), GUARDED - 1, "past the safe stage: back to it")
		_make_hud(Simulation.new(SEED))
		_sim.set_guardian_order(_sim.expedition.guardian_order)
		before_guardian(_sim, GUARDED, 0.0, true, true)
		_sim.expedition.last_stable_depth = safe
		assert_true(_lose_next_fight(), "setup: beaten by it again")
		e = _sim.expedition
		assert_true(e.wariness.is_wary(), "setup: wary of it")
		var stands: int = mini(GUARDED, safe)
		assert_eq(_stands_up(), [stands] as Array[int], "safe to %d" % safe)
		assert_eq(e.depth, stands, "safe to %d: it hunts where it is" % safe)


# --- R3 ------------------------------------------------------------------------


func test_r3_one_on_its_way_up_goes_on_up() -> void:
	var e: Expedition = _heading(ON_ITS_WAY, SENT)
	assert_true(_lose_next_fight(), "setup: beaten")
	var fell: int = e.depth
	assert_between(fell, SENT + 1, ON_ITS_WAY, "setup: on its way up")
	assert_eq(_stands_up(), [fell - 1] as Array[int], "a stage nearer")
	assert_eq(e.target_depth, SENT, "it still goes where it was sent")
	_heading(SENT, SAFE)
	assert_true(_lose_next_fight(), "setup: beaten on its way down")
	fell = e.depth
	assert_eq(_stands_up(), [fell - 1] as Array[int], "a step back")
	assert_eq(e.target_depth, fell - 1, "and it stays there")
	_heading(ON_ITS_WAY, SENT)
	assert_true(_lose_next_fight(), "setup: beaten")
	_sim.set_target_depth(SAFE + 1)
	assert_true(_until_standing(), "setup: it stands")
	assert_eq(e.target_depth, SAFE + 1, "a stage asked for while it is down wins, as before")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_saved_game_stands_it_up_where_it_was_sent() -> void:
	_heading(SENT, SENT)
	var loaded: Expedition = _loaded()
	assert_eq([loaded.depth, loaded.target_depth], [SENT, SENT], "hunting nearer the top")
	assert_eq(loaded.x, Arrival.column(loaded.labyrinth, SENT), "at its doorway")
	assert_eq(loaded.last_stable_depth, SAFE, "the area is still safe to where it was")
	_heading(PAST, PAST)
	loaded = _loaded()
	assert_eq([loaded.depth, loaded.target_depth], [SAFE, PAST], "past the safe stage: as before")
	for fell: int in [SENT, PAST]:
		_heading(fell, fell)
		assert_true(_lose_next_fight(), "setup: beaten")
		loaded = _loaded()
		assert_true(_until_standing(), "setup: it stands")
		var e: Expedition = _sim.expedition
		assert_eq(
			[loaded.depth, loaded.target_depth],
			[e.depth, e.target_depth],
			"saved while down on %d: where it would have stood up" % fell
		)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_screen_says_so() -> void:
	var place: String = "Mossy Hollow %d"
	for fell: int in [1, SENT, SAFE, PAST]:
		_heading(fell, fell)
		var back_to: int = clampi(fell - 1, 1, SAFE)
		var tip: String = "This stage is safe: a wipe comes back here."
		var end: String = "; regrouping there"
		if back_to != fell:
			tip = "A wipe comes back to stage %d." % back_to
			end = "; falling back to " + place % back_to
		assert_eq(HudFrame.road_reason(_sim.expedition), tip, "the road's tooltip on %d" % fell)
		assert_true(_lose_next_fight(), "setup: beaten on %d" % fell)
		var line: String = _hud.journal.sentence_of(0)
		assert_string_starts_with(line, "Beaten on " + place % fell)
		assert_string_ends_with(line, end)
		assert_true(_until_standing(), "setup: it stands")
	_heading(SENT, SENT)
	var safe_line: String = _ladder().ladder.hover_parts(SAFE)[0]
	assert_eq(safe_line, place % SAFE + ": the last safe stage", "a party above it stays above")
	_heading(PAST, PAST)
	safe_line = _ladder().ladder.hover_parts(SAFE)[0]
	assert_eq(safe_line, place % SAFE + ": safe, the party falls back here", "one past it does not")
