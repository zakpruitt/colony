extends SidePathFixture
## Acceptance tests for specs/271-the-notice-board/spec.md, one per requirement.

const SEED: int = 7
const TONIC: StringName = &"tonic"
const FIREBRICK: StringName = &"firebrick"
const OTHER_AREA: StringName = &"claypits"
## The level the party is raised to before it opens a cache: every hero can open every gate.
const SKILLED: int = 12
## R1's table: kind, count, gold in kills, material, material count.
const TABLE: Array[Array] = [
	[RequestDef.Kind.KILLS, 120, 65, &"", 0],
	[RequestDef.Kind.KILLS, 300, 165, TONIC, 3],
	[RequestDef.Kind.CHAMPIONS, 2, 90, &"", 0],
	[RequestDef.Kind.CHAMPIONS, 5, 240, FIREBRICK, 5],
	[RequestDef.Kind.CACHES, 3, 75, &"", 0],
	[RequestDef.Kind.CACHES, 8, 225, TONIC, 3],
	[RequestDef.Kind.QUESTS, 4, 75, &"", 0],
	[RequestDef.Kind.QUESTS, 10, 215, FIREBRICK, 5],
	[RequestDef.Kind.GUARDIAN, 1, 180, TONIC, 3],
]
## Game minutes a place waits after a hand-in, and after a request is taken down.
const PAID_WAIT: int = 60 * 60 * Simulation.TICKS_PER_SECOND
const DISMISSED_WAIT: int = 180 * 60 * Simulation.TICKS_PER_SECOND
## The state hash of a new game of [constant SEED], new and after 3000 ticks, and its save's keys,
## as test_268 holds them.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
const TODAY_HASHES: Array[int] = [908131921, 1891354870]
const TODAY_KEYS: Array[String] = [
	"area",
	"areas",
	"artifacts",
	"auto_buy",
	"auto_push",
	"bench",
	"deepest_depth",
	"forage_kept",
	"gathered",
	"gold",
	"guardian_order",
	"guardians_beaten",
	"heroes",
	"last_stable_depth",
	"mastery",
	"open_areas",
	"pace",
	"pets",
	"resources",
	"seed",
	"side_paths",
	"skills",
	"target_depth",
	"tick",
	"upgrades",
	"version",
	"wardrobe",
]
const BOARD_KINDS: Array[SimEvent.Kind] = [
	SimEvent.Kind.REQUEST_POSTED,
	SimEvent.Kind.REQUEST_DONE,
	SimEvent.Kind.REQUEST_PAID,
	SimEvent.Kind.REQUEST_DISMISSED,
]

# --- Helpers -------------------------------------------------------------------


## A new game of [param seed_value] whose first area's guardian is beaten by hand, [param also]
## open as well; not yet stepped.
static func _beaten(seed_value: int = SEED, also: StringName = &"") -> Simulation:
	var sim := Simulation.new(seed_value)
	sim.expedition.travel.guardians_beaten[sim.expedition.place] = true
	if also != &"":
		sim.expedition.travel.open[also] = true
	return sim


## A game of [method _beaten] stepped once, so its board is open and full; its events drained.
static func _open_game() -> Simulation:
	var sim: Simulation = _beaten(SEED, OTHER_AREA)
	sim.step()
	sim.drain_events()
	return sim


## The board's events among [param events].
static func _board_events(events: Array[SimEvent]) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in events:
		if BOARD_KINDS.has(e.kind):
			found.append(e)
	return found


## The first request of [param kind], with a material when [param with_material].
static func _request_of(kind: RequestDef.Kind, with_material: bool = false) -> RequestDef:
	for id: StringName in Content.request_ids():
		var def: RequestDef = Content.request(id)
		if def.kind == kind and (def.material != &"") == with_material:
			return def
	return null


## An event that counts for a request of [param kind].
static func _event_for(kind: RequestDef.Kind, tick: int) -> SimEvent:
	var by_kind: Dictionary[int, SimEvent.Kind] = {
		RequestDef.Kind.KILLS: SimEvent.Kind.DIED,
		RequestDef.Kind.CHAMPIONS: SimEvent.Kind.CHAMPION_SLAIN,
		RequestDef.Kind.CACHES: SimEvent.Kind.CACHE_OPENED,
		RequestDef.Kind.QUESTS: SimEvent.Kind.QUEST_DONE,
		RequestDef.Kind.GUARDIAN: SimEvent.Kind.GUARDIAN_SLAIN,
	}
	var source: int = Expedition.FIRST_MONSTER_ID + 5 if kind == RequestDef.Kind.KILLS else 1
	return SimEvent.new(by_kind[kind], tick, source, -1, 0)


## What handing [param def], a request for [param area], in pays in [param sim] now: that many
## average kills of the stage the party is on, grown by the gold upgrades and by [param area]'s
## mastery.
static func _gold_of(sim: Simulation, def: RequestDef, area: StringName) -> int:
	var run: Expedition = sim.expedition
	var value: Vector2 = QuestDef.kill_value(run.level_at(run.depth))
	var base: int = maxi(roundi(def.gold_kills * value.x), 1)
	var factor: float = sim.upgrades.multiplier(UpgradeDef.Stat.GOLD)
	return roundi(base * factor * run.mastery.bonus(area))


## Applies the board alone, with no events, from [param from] to [param to], both included.
static func _apply_quiet(sim: Simulation, from: int, to: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	var none: Array[SimEvent] = []
	for t: int in range(from, to + 1):
		events.append_array(sim.requests.apply(t, none))
	return events


## Each place's answers, for comparing two boards.
static func _answers(requests: Requests) -> Array:
	var all: Array = [requests.is_open(), requests.waiting()]
	for place: int in Requests.PLACES:
		(
			all
			. append(
				[
					requests.request_at(place),
					requests.area_at(place),
					requests.progress_at(place),
					requests.done_at(place),
					requests.wait_at(place),
				]
			)
		)
	return all


# --- R1 ------------------------------------------------------------------------


func test_r1_requests_as_data() -> void:
	var defs: Array[RequestDef] = []
	for id: StringName in Content.request_ids():
		defs.append(Content.request(id))
	assert_gte(defs.size(), 9, "nine requests at least")
	for row: Array in TABLE:
		var found: bool = false
		for def: RequestDef in defs:
			found = (
				found
				or (
					def.kind == row[0]
					and def.count == row[1]
					and def.gold_kills == row[2]
					and def.material == row[3]
					and def.material_count == row[4]
				)
			)
		assert_true(found, "a request of kind %d, count %d" % [row[0], row[1]])
	for kind: int in RequestDef.Kind.values():
		var lines: Dictionary[String, bool] = {}
		for def: RequestDef in defs:
			if def.kind == kind:
				lines[def.line] = true
		assert_gte(lines.size(), 2, "kind %d has two lines at least" % kind)
	for def: RequestDef in defs:
		assert_eq(def.validate(), PackedStringArray(), "%s validates" % def.id)
		assert_true(def.line.contains("{area}"), "%s names its area" % def.id)
		assert_lte(def.line.length(), 70, "%s's line is short" % def.id)
		assert_gte(def.weight, 1, "%s can be drawn" % def.id)
	var base: RequestDef = _request_of(RequestDef.Kind.KILLS)
	var refusals: Array[Array] = [
		["kind", 9, "kind 9 is not a kind of request"],
		["material", &"clay", "material: unknown material 'clay'"],
		["count", 0, "count 0 is below 1: a request asks for something"],
		["weight", 0, "weight 0 is below 1: a request can be drawn"],
		["line", "", "line is empty: a request says who asks"],
		["material_count", 3, "material_count 3 without a material"],
	]
	for refusal: Array in refusals:
		var bad: RequestDef = base.duplicate() as RequestDef
		bad.set(refusal[0] as String, refusal[1])
		assert_eq(
			bad.validate(), PackedStringArray([refusal[2] as String]), "refused: %s" % refusal[0]
		)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_board() -> void:
	var sim := Simulation.new(SEED)
	var before: Array[SimEvent] = _board_events(run_ticks(sim, 200))
	assert_false(sim.requests.is_open(), "shut before a guardian falls")
	assert_eq(before.size(), 0, "nothing posted before")
	for place: int in Requests.PLACES:
		assert_eq(sim.requests.request_at(place), &"", "place %d empty before" % place)

	sim.expedition.travel.guardians_beaten[sim.expedition.place] = true
	sim.expedition.travel.open[OTHER_AREA] = true
	sim.step()
	var posted: Array[SimEvent] = _board_events(sim.drain_events())
	assert_true(sim.requests.is_open(), "open once a guardian is beaten")
	assert_eq(posted.size(), Requests.PLACES, "three posted on the step after")
	var ids: Dictionary[StringName, bool] = {}
	for place: int in Requests.PLACES:
		if place < posted.size():
			assert_eq(posted[place].kind, SimEvent.Kind.REQUEST_POSTED, "posted")
			assert_eq(posted[place].source_id, place, "naming its place")
			assert_eq(posted[place].tick, sim.tick, "on that step")
			assert_eq(
				posted[place].target_id,
				Content.request_ids().find(sim.requests.request_at(place)),
				"naming its request"
			)
		ids[sim.requests.request_at(place)] = true
		assert_true(
			sim.expedition.travel.is_open(sim.requests.area_at(place)),
			"place %d's area is open" % place
		)
	assert_eq(ids.size(), Requests.PLACES, "all different")
	assert_false(ids.has(&""), "none empty")

	# Many boards: GUARDIAN only where a guardian is beaten; materials only from built workshops.
	var areas_seen: Dictionary[StringName, bool] = {}
	var materials_seen: Dictionary[StringName, bool] = {}
	var guardians_seen: int = 0
	for seed_value: int in range(1, 41):
		var game: Simulation = _beaten(seed_value, OTHER_AREA)
		game.works.restore_workshop(&"kiln", 1, 0, 0, 0)
		game.step()
		for place: int in Requests.PLACES:
			var def: RequestDef = Content.request(game.requests.request_at(place))
			var area: StringName = game.requests.area_at(place)
			areas_seen[area] = true
			if def == null:
				fail_test("seed %d: place %d is empty" % [seed_value, place])
				continue
			if def.kind == RequestDef.Kind.GUARDIAN:
				guardians_seen += 1
				assert_true(game.expedition.travel.is_beaten(area), "a guardian request: beaten")
			if def.material != &"":
				materials_seen[def.material] = true
	assert_true(areas_seen.has(OTHER_AREA), "the other open area is drawn")
	assert_true(areas_seen.has(&"mossy_hollow"), "and the first")
	assert_gt(guardians_seen, 0, "guardian requests are drawn")
	assert_true(materials_seen.has(FIREBRICK), "the kiln's firebrick is paid")
	assert_false(materials_seen.has(TONIC), "tonics, which nothing built makes, are not")

	var twin_a: Simulation = _beaten(11, OTHER_AREA)
	var twin_b: Simulation = _beaten(11, OTHER_AREA)
	twin_a.step()
	twin_b.step()
	assert_eq(_answers(twin_a.requests), _answers(twin_b.requests), "twins of a seed post the same")


# --- R3 ------------------------------------------------------------------------


func test_r3_counting() -> void:
	for kind: int in RequestDef.Kind.values():
		var sim: Simulation = _open_game()
		var here: StringName = sim.expedition.place
		var def: RequestDef = _request_of(kind as RequestDef.Kind)
		sim.requests.restore(0, def.id, here, 0, 0)
		sim.requests.restore(1, def.id, OTHER_AREA, 0, 0)
		var events: Array[SimEvent] = [_event_for(kind as RequestDef.Kind, sim.tick + 1)]
		sim.requests.apply(sim.tick + 1, events)
		assert_eq(sim.requests.progress_at(0), 1, "kind %d: one in its area" % kind)
		assert_eq(sim.requests.progress_at(1), 0, "kind %d: none in another" % kind)

	# A hero's death is no kill.
	var game: Simulation = _open_game()
	var kills: RequestDef = _request_of(RequestDef.Kind.KILLS)
	game.requests.restore(0, kills.id, game.expedition.place, 0, 0)
	var hero_died: Array[SimEvent] = [SimEvent.new(SimEvent.Kind.DIED, 1, 1, -1, 0)]
	game.requests.apply(game.tick + 1, hero_died)
	assert_eq(game.requests.progress_at(0), 0, "a hero's death is not counted")

	# Nothing on the step a request is posted counts, of any kind.
	var fresh: Simulation = _beaten()
	var everything: Array[SimEvent] = []
	for kind: int in RequestDef.Kind.values():
		everything.append(_event_for(kind as RequestDef.Kind, 1))
	var posted: Array[SimEvent] = _board_events(fresh.requests.apply(1, everything))
	assert_eq(posted.size(), Requests.PLACES, "posted on that step")
	for place: int in Requests.PLACES:
		assert_eq(fresh.requests.progress_at(place), 0, "place %d counts nothing of it" % place)

	# Counted through the simulation: kills, and a cache opened.
	var played: Simulation = _open_game()
	played.requests.restore(0, kills.id, played.expedition.place, 0, 0)
	var counted: int = 0
	for e: SimEvent in run_ticks(played, 3000):
		if e.kind == SimEvent.Kind.DIED and e.source_id >= Expedition.FIRST_MONSTER_ID:
			counted += 1
	assert_gt(counted, 0, "(and after)")
	assert_eq(played.requests.progress_at(0), mini(counted, kills.count), "every kill after")
	_check_caches_played()

	# Done on the step of the last, with the event, and no further.
	var last: Simulation = _open_game()
	last.requests.restore(0, kills.id, last.expedition.place, kills.count - 1, 0)
	var t: int = last.tick + 1
	var one: Array[SimEvent] = [_event_for(RequestDef.Kind.KILLS, t)]
	var done: Array[SimEvent] = _board_events(last.requests.apply(t, one))
	assert_true(last.requests.done_at(0), "done on the step of its last")
	assert_eq(done.size(), 1, "one event")
	if done.size() == 1:
		assert_eq(done[0].kind, SimEvent.Kind.REQUEST_DONE, "it is done")
		assert_eq(done[0].source_id, 0, "naming its place")
		assert_eq(done[0].target_id, Content.request_ids().find(kills.id), "and its request")
		assert_eq(done[0].tick, t, "on that step")
	var more: Array[SimEvent] = _board_events(last.requests.apply(t + 1, one))
	assert_eq(more.size(), 0, "nothing more after")
	assert_eq(last.requests.progress_at(0), kills.count, "and nothing counts past its count")


## A party that opens a cache on its way to stage 2 moves a caches request of its area by each
## cache opened, and one of another area by none.
func _check_caches_played() -> void:
	var ahead: Vector2i = _find(1, false)
	var going: Simulation = winding_simulation(ahead.x)
	raise_party(going, SKILLED)
	var here: StringName = going.expedition.place
	going.expedition.travel.guardians_beaten[here] = true
	going.expedition.travel.open[OTHER_AREA] = true
	going.step()
	var caches: RequestDef = _request_of(RequestDef.Kind.CACHES)
	going.requests.restore(0, caches.id, here, 0, 0)
	going.requests.restore(1, caches.id, OTHER_AREA, 0, 0)
	_stand_before(going, 1, ahead.y, 1)
	going.set_target_depth(2)
	var run: Expedition = going.expedition
	var events: Array[SimEvent] = _events_until(going, func() -> bool: return run.depth == 2, 6000)
	var opened: int = _of_kind(events, SimEvent.Kind.CACHE_OPENED).size()
	assert_gt(opened, 0, "(the party opened a cache)")
	assert_eq(going.requests.progress_at(0), mini(opened, caches.count), "each cache opened here")
	assert_eq(going.requests.progress_at(1), 0, "none for another area")


# --- R4 ------------------------------------------------------------------------


func test_r4_handing_in() -> void:
	var sim: Simulation = _open_game()
	var def: RequestDef = _request_of(RequestDef.Kind.KILLS, true)
	var plain: RequestDef = _request_of(RequestDef.Kind.KILLS)
	sim.requests.restore(0, def.id, sim.expedition.place, def.count, 0)
	sim.requests.restore(1, plain.id, sim.expedition.place, 0, 0)
	sim.requests.restore(2, plain.id, OTHER_AREA, plain.count, 0)
	var gold: int = _gold_of(sim, def, sim.expedition.place)
	assert_gt(gold, 0, "(it pays gold)")
	var before: int = sim.party.gold
	sim.requests.hand_in(0)
	assert_eq(sim.requests.request_at(0), def.id, "nothing before the next step")
	sim.step()
	var events: Array[SimEvent] = sim.drain_events()
	var earned: int = 0
	for e: SimEvent in events:
		if e.kind == SimEvent.Kind.GOLD_GAINED:
			earned += e.amount
	var paid: Array[SimEvent] = _board_events(events)
	assert_eq(paid.size(), 1, "one event")
	if paid.size() == 1:
		assert_eq(paid[0].kind, SimEvent.Kind.REQUEST_PAID, "paid")
		assert_eq(paid[0].source_id, 0, "naming its place")
		assert_eq(paid[0].target_id, Content.request_ids().find(def.id), "and its request")
		assert_eq(paid[0].amount, gold, "with the gold")
	assert_eq(sim.party.gold - before - earned, gold, "the gold is given")
	assert_eq(sim.works.material(def.material), def.material_count, "the material is given")
	assert_eq(sim.requests.request_at(0), &"", "the place is empty")
	assert_eq(sim.requests.wait_at(0), PAID_WAIT, "for 60 game minutes")
	var paid_tick: int = sim.tick
	var quiet: Array[SimEvent] = _board_events(
		_apply_quiet(sim, paid_tick + 1, paid_tick + PAID_WAIT - 1)
	)
	assert_eq(quiet.size(), 0, "nothing posted while it waits")
	assert_eq(sim.requests.request_at(0), &"", "still empty a tick before")
	assert_eq(sim.requests.wait_at(0), 1, "one tick to go")
	var filled: Array[SimEvent] = _board_events(
		_apply_quiet(sim, paid_tick + PAID_WAIT, paid_tick + PAID_WAIT)
	)
	assert_eq(filled.size(), 1, "filled on the tick after")
	if filled.size() == 1:
		assert_eq(filled[0].kind, SimEvent.Kind.REQUEST_POSTED, "posted")
		assert_eq(filled[0].source_id, 0, "in that place")
	assert_ne(sim.requests.request_at(0), &"", "a request there again")

	# One not done, and an empty place, are not handed in.
	var game: Simulation = _open_game()
	game.requests.restore(1, plain.id, game.expedition.place, 5, 0)
	game.requests.restore(2, &"", &"", 0, 500)
	game.requests.hand_in(1)
	game.requests.hand_in(2)
	var none: Array[SimEvent] = []
	var nothing: Array[SimEvent] = _board_events(game.requests.apply(game.tick + 1, none))
	assert_eq(nothing.size(), 0, "nothing happens")
	assert_eq(game.requests.request_at(1), plain.id, "the one not done stays")
	assert_eq(game.requests.progress_at(1), 5, "as far as it was")
	assert_eq(game.requests.wait_at(2), 499, "the empty place waits on")

	# A done one waits, whatever the time.
	assert_eq(sim.requests.request_at(2), plain.id, "(a done one at place 2)")
	_apply_quiet(sim, paid_tick + PAID_WAIT + 1, paid_tick + PAID_WAIT + 100_000)
	assert_eq(sim.requests.request_at(2), plain.id, "it is there 100,000 ticks later")
	assert_true(sim.requests.done_at(2), "still done")


# --- R5 ------------------------------------------------------------------------


func test_r5_taking_one_down() -> void:
	var sim: Simulation = _open_game()
	var def: RequestDef = _request_of(RequestDef.Kind.QUESTS)
	sim.requests.restore(0, def.id, sim.expedition.place, 1, 0)
	sim.requests.restore(1, def.id, OTHER_AREA, def.count, 0)
	sim.requests.dismiss(0)
	sim.requests.dismiss(1)
	assert_eq(sim.requests.request_at(0), def.id, "nothing before the next step")
	sim.step()
	var down: Array[SimEvent] = _board_events(sim.drain_events())
	assert_eq(down.size(), 1, "one event")
	if down.size() == 1:
		assert_eq(down[0].kind, SimEvent.Kind.REQUEST_DISMISSED, "taken down")
		assert_eq(down[0].source_id, 0, "naming its place")
		assert_eq(down[0].target_id, Content.request_ids().find(def.id), "and its request")
	assert_eq(sim.requests.request_at(0), &"", "the place is empty")
	assert_eq(sim.requests.wait_at(0), DISMISSED_WAIT, "for 180 game minutes")
	assert_eq(sim.requests.request_at(1), def.id, "a done one is not taken down")
	assert_true(sim.requests.done_at(1), "and stays done")
	var from: int = sim.tick
	var quiet: Array[SimEvent] = _board_events(
		_apply_quiet(sim, from + 1, from + DISMISSED_WAIT - 1)
	)
	assert_eq(quiet.size(), 0, "nothing posted while it waits")
	assert_eq(sim.requests.request_at(0), &"", "still empty a tick before")
	var filled: Array[SimEvent] = _board_events(
		_apply_quiet(sim, from + DISMISSED_WAIT, from + DISMISSED_WAIT)
	)
	assert_eq(filled.size(), 1, "then filled")
	assert_ne(sim.requests.request_at(0), &"", "a request there again")


# --- R6 ------------------------------------------------------------------------


func test_r6_asked() -> void:
	var shut := Simulation.new(SEED)
	assert_false(shut.requests.is_open(), "a new game's board is shut")
	assert_eq(shut.requests.waiting(), 0, "nothing waits on it")
	var sim: Simulation = _open_game()
	var here: StringName = sim.expedition.place
	var going: RequestDef = _request_of(RequestDef.Kind.CACHES)
	var done: RequestDef = _request_of(RequestDef.Kind.CHAMPIONS, true)
	sim.requests.restore(0, &"", &"", 0, 1234)
	sim.requests.restore(1, going.id, OTHER_AREA, 2, 0)
	sim.requests.restore(2, done.id, here, done.count, 0)
	sim.expedition.mastery.restore(OTHER_AREA, AreaMastery.KILLS * 9)
	assert_true(sim.requests.is_open(), "open")
	assert_eq(
		_answers(sim.requests),
		[
			true,
			1,
			[&"", &"", 0, false, 1234],
			[going.id, OTHER_AREA, 2, false, 0],
			[done.id, here, done.count, true, 0],
		],
		"each place's answers"
	)
	assert_eq(sim.requests.gold_at(0), 0, "an empty place pays nothing")
	assert_eq(
		sim.requests.gold_at(1),
		_gold_of(sim, going, OTHER_AREA),
		"one in progress: what it would pay, grown by its own area's mastery"
	)
	assert_ne(
		sim.requests.gold_at(1),
		_gold_of(sim, going, here),
		"(not by the mastery of the area the party is in)"
	)
	assert_eq(sim.requests.gold_at(2), _gold_of(sim, done, here), "a done one: what it pays")
	assert_gt(sim.requests.gold_at(2), sim.requests.gold_at(1), "(a bigger request pays more)")


# --- R7 ------------------------------------------------------------------------


func test_r7_saved() -> void:
	var sim: Simulation = _open_game()
	var going: RequestDef = _request_of(RequestDef.Kind.KILLS)
	var done: RequestDef = _request_of(RequestDef.Kind.GUARDIAN)
	sim.requests.restore(0, going.id, sim.expedition.place, 17, 0)
	sim.requests.restore(1, done.id, sim.expedition.place, done.count, 0)
	sim.requests.restore(2, &"", &"", 0, 4321)
	var saved: Dictionary = _through_json(sim.to_save())
	assert_true(saved.has("requests"), "an open board is saved")
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "and loads")
	var loaded: Simulation = Simulation.from_save(saved)
	if loaded == null:
		return
	assert_eq(_answers(loaded.requests), _answers(sim.requests), "the same board")
	assert_eq(loaded.requests.hash_parts(), sim.requests.hash_parts(), "the same hash parts")

	# An old save, a guardian beaten in it: the board opens at once, and fills.
	var old: Dictionary = saved.duplicate(true)
	old.erase("requests")
	var opened: Simulation = Simulation.from_save(old)
	assert_not_null(opened, "a save without it loads")
	if opened != null:
		assert_true(opened.requests.is_open(), "with the board open")
		opened.step()
		for place: int in Requests.PLACES:
			assert_ne(opened.requests.request_at(place), &"", "place %d filled" % place)
	var never := Simulation.new(SEED)
	run_ticks(never, 10)
	var shut: Simulation = Simulation.from_save(_through_json(never.to_save()))
	assert_false(shut.requests.is_open(), "a save with no guardian beaten loads shut")

	var good: Dictionary = saved["requests"]
	var not_open: Dictionary = good.duplicate(true)
	not_open["open"] = "yes"
	var refusals: Array[Array] = [
		["not a board", "requests: not a board (open, places)"],
		[not_open, "requests.open: missing or not true or false"],
		[{"open": true, "places": []}, "requests.places: not a list of 3 places"],
	]
	var going_id: String = String(going.id)
	var bad_places: Array[Array] = [
		[{"request": "no_such", "area": "claypits", "progress": 0, "wait": 0}, ".request: unknown"],
		[{"request": going_id, "area": "nowhere", "progress": 0, "wait": 0}, ".area: unknown"],
		[{"request": going_id, "area": "claypits", "progress": -1, "wait": 0}, ".progress: -1"],
		[{"request": going_id, "area": "claypits", "progress": 9999, "wait": 0}, ".progress: 9999"],
		[{"request": "", "area": "", "progress": 0, "wait": "soon"}, ".wait: missing"],
		[{"request": going_id, "area": "ember_deep", "progress": 0, "wait": 0}, ".area: 'ember"],
		[
			{
				"request": String(_request_of(RequestDef.Kind.GUARDIAN, true).id),
				"area": "claypits",
				"progress": 0,
				"wait": 0
			},
			".area: the guardian of 'claypits'"
		],
	]
	for row: Array in bad_places:
		var board: Dictionary = good.duplicate(true)
		(board["places"] as Array)[0] = row[0]
		refusals.append([board, "requests.places[0]" + (row[1] as String)])
	for refusal: Array in refusals:
		var bad: Dictionary = saved.duplicate(true)
		bad["requests"] = refusal[0]
		var problems: PackedStringArray = Simulation.save_problems(bad)
		var named: String = refusal[1]
		assert_eq(problems.size(), 1, "one problem for %s" % named)
		if problems.size() == 1:
			assert_true(problems[0].begins_with(named), "%s, not %s" % [named, problems[0]])

	var fresh := Simulation.new(SEED)
	var hashes: Array[int] = [fresh.state_hash()]
	run_ticks(fresh, 3000)
	hashes.append(fresh.state_hash())
	assert_eq(hashes, TODAY_HASHES, "a shut board's state hash is today's")
	var keys: Array = fresh.to_save().keys()
	keys.sort()
	assert_eq(keys, TODAY_KEYS as Array, "a shut board's save keys are today's")


# --- R8 ------------------------------------------------------------------------


func test_r8_unchanged() -> void:
	var giving: Simulation = _beaten()
	var keeping: Simulation = _beaten()
	var def: RequestDef = _request_of(RequestDef.Kind.QUESTS, true)
	for sim: Simulation in [giving, keeping]:
		sim.step()
		sim.requests.restore(0, def.id, sim.expedition.place, def.count, 0)
	var paid: int = 0
	for i: int in 30 * 60 * Simulation.TICKS_PER_SECOND:
		for place: int in Requests.PLACES:
			if giving.requests.done_at(place):
				giving.requests.hand_in(place)
		giving.step()
		keeping.step()
		for e: SimEvent in giving.drain_events():
			if e.kind == SimEvent.Kind.REQUEST_PAID:
				paid += 1
		keeping.drain_events()
	assert_gt(paid, 0, "(one run handed requests in)")
	assert_gt(giving.party.gold, keeping.party.gold, "(and has more gold)")
	assert_gt(giving.works.material(def.material), 0, "(and its store more)")
	for i: int in giving.party.heroes.size():
		assert_eq(
			giving.party.heroes[i].level, keeping.party.heroes[i].level, "hero %d's level" % i
		)
		assert_eq(giving.party.heroes[i].xp, keeping.party.heroes[i].xp, "hero %d's XP" % i)
	assert_eq(giving.expedition.depth, keeping.expedition.depth, "the stage")
	assert_eq(giving.expedition.deepest_depth, keeping.expedition.deepest_depth, "the furthest")
	for id: StringName in Content.resource_ids():
		assert_eq(giving.party.resource(id), keeping.party.resource(id), "the %s" % id)
	assert_eq(
		giving.expedition.hash_parts(), keeping.expedition.hash_parts(), "the expedition's state"
	)
