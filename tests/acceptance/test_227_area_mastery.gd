extends MainFixture
## Spec 227, area mastery: the monsters killed in each area are counted, and the count earns
## that area twenty ranks, each adding 4% to the gold and resources the party is given there; a
## rank gained is told in the journal, and each area's row on the Map shows its rank.

const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const EMBER: StringName = &"ember_deep"
## What the map's tip says a rank of Mossy Hollow's mastery gives, before the kills.
const MOSSY_GIVES: String = "Each rank adds 4% to the gold and glowcaps found here. "
const FAT_PURSE: StringName = &"fat_purse"
const FORAGERS: StringName = &"foragers"
const LEVEL: int = 12
## A party that kills in Ember Deep, where a kill's gold is large enough to see 4% of.
const EMBER_LEVEL: int = 50
## A fresh game's state hash on seed [constant SEED], and that of a save of two minutes' play
## loaded, measured on dev before mastery.
const FRESH_HASH: int = 908131921
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const LOADED_HASH: int = 1186419944
## The journal's line for Mossy Hollow's rank 3.
const RANK_3_LINE: String = "Mossy Hollow mastered to rank 3: +12% gold and resources there"

# --- Helpers -------------------------------------------------------------------


## Steps [param sim] [param ticks] ticks and counts the monsters killed in each area, by the area
## the events have the party in, a guardian ten: the kills mastery should have counted.
static func _kills_by_area(sim: Simulation, ticks: int) -> Dictionary[StringName, int]:
	var counted: Dictionary[StringName, int] = {}
	var here: StringName = sim.expedition.place
	for i: int in ticks:
		sim.step()
		for event: SimEvent in sim.drain_events():
			match event.kind:
				SimEvent.Kind.AREA_CHANGED:
					here = Content.area_ids()[event.amount]
				SimEvent.Kind.DIED:
					if event.source_id >= Expedition.FIRST_MONSTER_ID:
						counted[here] = counted.get(here, 0) + 1
				SimEvent.Kind.GUARDIAN_SLAIN:
					counted[here] = counted.get(here, 0) + AreaMastery.GUARDIAN_KILLS - 1
	return counted


## The kills [param counted] has for [param area]; 0 for none.
static func _kills_in(counted: Dictionary[StringName, int], area: StringName) -> int:
	return counted.get(area, 0)


## The gold the first monster killed in Ember Deep gave, [param sim]'s party sent there at the
## start, raised, and arrived; -1 for none in two minutes there.
func _first_ember_gold(sim: Simulation) -> int:
	raise_party(sim, EMBER_LEVEL)
	sim.expedition.travel.open[EMBER] = true
	sim.set_destination(EMBER, 1)
	var arrived: Callable = func() -> bool:
		var e: Expedition = sim.expedition
		return e.place == EMBER and e.state != Expedition.State.JOURNEYING
	assert_true(step_until(sim, arrived, ticks_in(240.0)), "(the party reached Ember Deep)")
	sim.drain_events()
	for i: int in ticks_in(120.0):
		sim.step()
		for event: SimEvent in sim.drain_events():
			var killed: bool = event.source_id >= Expedition.FIRST_MONSTER_ID
			if event.kind == SimEvent.Kind.GOLD_GAINED and killed:
				return event.amount
	fail_test("no monster killed in two minutes")
	return -1


## One hero of a class not going down on [param sim]'s bench, at level 1.
static func _one_benched(sim: Simulation) -> void:
	var newest: int = 0
	for hero: Hero in sim.party.roster():
		newest = maxi(newest, hero.id)
	for class_id: StringName in Content.hero_class_ids():
		if not sim.party.has_class(class_id):
			var hero := Hero.new(newest + 1, Content.hero_class(class_id))
			hero.upgrades = sim.upgrades
			hero.health = hero.max_health()
			sim.party.bench.append(hero)
			if not sim.party.artifacts.has(class_id):
				sim.party.artifacts.append(class_id)
			return


## The problems a save of [param sim] has with its mastery set to [param mastery].
static func _mastery_problems(sim: Simulation, mastery: Variant) -> String:
	var data: Dictionary = sim.to_save()
	data["mastery"] = mastery
	return "\n".join(Simulation.save_problems(data))


## A save of two minutes' play on seed [constant SEED], before any rank, without the mastery.
func _old_save() -> Dictionary:
	var sim := Simulation.new(SEED)
	run_ticks(sim, ticks_in(120.0))
	assert_eq(sim.expedition.mastery.rank(MOSSY), 0, "(no rank in two minutes)")
	var data: Dictionary = _through_json(sim.to_save())
	data.erase("mastery")
	return data


## The map open in [param main] at 1280x720, laid out and drawn.
func _open_map(main: Main) -> AreaMapWindow:
	main.ui.windows.open_window(AreaMapWindow.ID)
	_frame(main, 0)
	await _frames()
	return main.hud.area_map


## A kill count a little into pixel [param pixel] of a bar [param wide] pixels from rank 5's
## 1,875 kills to rank 6's 2,700.
static func _pixel_from(pixel: int, wide: int) -> int:
	return 1875 + ceili(pixel * (2700.0 - 1875.0) / wide) + 1


## [param count] still frames of [param main], each drawn.
func _still_frames(main: Main, count: int) -> void:
	for i: int in count:
		_frame(main, 0)
		await get_tree().process_frame


# --- R1 ------------------------------------------------------------------------


func test_r1_kills_are_counted_by_area() -> void:
	var sim := Simulation.new(SEED)
	raise_party(sim, LEVEL)
	var mastery: AreaMastery = sim.expedition.mastery
	var counted: Dictionary[StringName, int] = _kills_by_area(sim, ticks_in(180.0))
	assert_gt(_kills_in(counted, MOSSY), 5, "monsters killed in Mossy Hollow")
	assert_eq(mastery.kills(MOSSY), _kills_in(counted, MOSSY), "each counted there")
	assert_eq(mastery.kills(CLAYPITS), 0, "none in the Claypits")
	sim.expedition.travel.open[CLAYPITS] = true
	sim.set_destination(CLAYPITS, 1)
	var more: Dictionary[StringName, int] = _kills_by_area(sim, ticks_in(300.0))
	assert_eq(sim.expedition.place, CLAYPITS, "(the party went to the Claypits)")
	assert_gt(_kills_in(more, CLAYPITS), 5, "monsters killed in the Claypits")
	assert_eq(mastery.kills(CLAYPITS), _kills_in(more, CLAYPITS), "counted in the Claypits")
	var mossy: int = _kills_in(counted, MOSSY) + _kills_in(more, MOSSY)
	assert_eq(mastery.kills(MOSSY), mossy, "Mossy Hollow's count kept apart")
	# A guardian counts ten.
	WeakGuardians.lower(gut)
	var fight := Simulation.new(SEED)
	raise_party(fight, LEVEL)
	ColonyTest.before_guardian(fight, Content.area(MOSSY).guardian_stage, 0.0, true, true)
	var slain: bool = false
	var before: int = fight.expedition.mastery.kills(MOSSY)
	var deaths: int = 0
	for i: int in ticks_in(240.0):
		fight.step()
		for event: SimEvent in fight.drain_events():
			if event.kind == SimEvent.Kind.DIED and event.source_id >= Expedition.FIRST_MONSTER_ID:
				deaths += 1
			slain = slain or event.kind == SimEvent.Kind.GUARDIAN_SLAIN
		if slain:
			break
	assert_true(slain, "the Slime King fell")
	var guardian: int = fight.expedition.mastery.kills(MOSSY) - before - (deaths - 1)
	assert_eq(guardian, 10, "a guardian counts ten")
	# Saved and loaded.
	var data: Dictionary = _through_json(sim.to_save())
	assert_true(data.has("mastery"), "saved under its key")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads")
	if loaded != null:
		assert_eq(loaded.expedition.mastery.kills(MOSSY), mossy, "Mossy Hollow's kills loaded")
		assert_eq(loaded.expedition.mastery.kills(CLAYPITS), _kills_in(more, CLAYPITS), "Claypits'")
		assert_eq(loaded.expedition.mastery.kills(EMBER), 0, "none elsewhere")
	# Refused by name.
	assert_string_contains(_mastery_problems(sim, {"nowhere": 3}), "mastery.nowhere")
	assert_string_contains(_mastery_problems(sim, {"claypits": -1}), "mastery.claypits")
	assert_string_contains(_mastery_problems(sim, {"claypits": 2.5}), "mastery.claypits")
	assert_string_contains(_mastery_problems(sim, "many"), "mastery")
	assert_eq(_mastery_problems(sim, {"claypits": 0}), "", "0 is no problem")
	# In the hash once there is a kill.
	var without: Dictionary = data.duplicate(true)
	without.erase("mastery")
	var forgot: Simulation = Simulation.from_save(without)
	assert_ne(Simulation.from_save(data).state_hash(), forgot.state_hash(), "kills are hashed")


# --- R2 ------------------------------------------------------------------------


func test_r2_twenty_ranks_with_a_knee() -> void:
	assert_eq(AreaMastery.KILLS, 75, "75 kills, as fitted")
	assert_eq(AreaMastery.RANKS, 20, "twenty ranks")
	assert_almost_eq(AreaMastery.SHARE, 0.04, 0.000001, "4% a rank")
	var mastery: AreaMastery = Simulation.new(SEED).expedition.mastery
	# Kills: the rank, and the kills its next asks.
	var table: Dictionary[int, Vector2i] = {
		0: Vector2i(0, 75),
		74: Vector2i(0, 75),
		75: Vector2i(1, 300),
		299: Vector2i(1, 300),
		300: Vector2i(2, 675),
		1875: Vector2i(5, 2700),
		29_999: Vector2i(19, 30_000),
		30_000: Vector2i(20, 0),
		1_000_000: Vector2i(20, 0),
	}
	for killed: int in table:
		mastery.restore(MOSSY, killed)
		assert_eq(mastery.kills(MOSSY), killed, "%d kills kept" % killed)
		assert_eq(mastery.rank(MOSSY), table[killed].x, "%d kills: the rank" % killed)
		assert_eq(mastery.next_at(MOSSY), table[killed].y, "%d kills: the next" % killed)
		var bonus: float = 1.0 + 0.04 * table[killed].x
		assert_almost_eq(mastery.bonus(MOSSY), bonus, 0.000001, "%d kills: the bonus" % killed)
	assert_eq(mastery.rank(CLAYPITS), 0, "another area's own")
	assert_eq(mastery.bonus(CLAYPITS), 1.0, "at 1")


# --- R3 ------------------------------------------------------------------------


func test_r3_what_a_rank_pays() -> void:
	var plain: int = _first_ember_gold(Simulation.new(SEED))
	assert_gt(plain, 50, "(a kill's gold is large enough)")
	var purse: float = 0.0
	# Kills in Ember Deep, where the party is, and in the Claypits.
	var cases: Array[Vector3i] = [
		Vector3i(0, 0, 0), Vector3i(1875, 0, 5), Vector3i(30_000, 0, 20), Vector3i(0, 30_000, 0)
	]
	for each: Vector3i in cases:
		var sim := Simulation.new(SEED)
		sim.upgrades.set_rank(FAT_PURSE, 5)
		purse = sim.upgrades.multiplier(UpgradeDef.Stat.GOLD)
		sim.expedition.mastery.restore(EMBER, each.x)
		sim.expedition.mastery.restore(CLAYPITS, each.y)
		var expected: int = roundi(plain * purse * (1.0 + 0.04 * each.z))
		var gold: int = _first_ember_gold(sim)
		assert_eq(
			gold, expected, "a kill's gold at rank %d here, %d kills there" % [each.z, each.y]
		)
	assert_almost_eq(purse, 1.25, 0.000001, "(Fat Purse 5)")
	# Fifty drops, with Foragers 5 and one hero benched (10%): the product exact, the fraction
	# kept to the next.
	var drop: int = ResourceDrops.amount_at(MonsterDef.Size.LARGE, 1)
	var rates: Dictionary[Vector3i, int] = {
		Vector3i(0, 0, 1): 110,
		Vector3i(1875, 0, 1): 132,
		Vector3i(30_000, 0, 1): 198,
		Vector3i(0, 30_000, 1): 110,
		Vector3i(1875, 0, 0): 120,
	}
	for each: Vector3i in rates:
		var sim := Simulation.new(SEED)
		if each.z == 1:
			_one_benched(sim)
			sim.upgrades.set_rank(FORAGERS, 5)
		sim.expedition.mastery.restore(MOSSY, each.x)
		sim.expedition.mastery.restore(CLAYPITS, each.y)
		var resource: StringName = Content.area(MOSSY).resource
		var what: String = "%d kills here, %d there, foragers %d" % [each.x, each.y, each.z]
		var wrong: String = ""
		for n: int in range(1, 51):
			ResourceDrops.on_quest(sim.expedition, -1, 1)
			var expected: int = n * drop * rates[each] / 100
			if wrong.is_empty() and sim.party.resource(resource) != expected:
				wrong = "drop %d: %d, not %d" % [n, sim.party.resource(resource), expected]
		assert_eq(wrong, "", "%s: the fraction kept to the next" % what)
		assert_eq(sim.party.resource(resource), 50 * drop * rates[each] / 100, what)
	# Rank 1 with Foragers' 10% is 1.144, not whole hundredths: fifty drops of 12 are 686.4,
	# the leftover of each kept to the hundredth (under 0.01 lost a drop), not 684 of 1.14.
	var exact := Simulation.new(SEED)
	_one_benched(exact)
	exact.upgrades.set_rank(FORAGERS, 5)
	exact.expedition.mastery.restore(MOSSY, AreaMastery.KILLS)
	assert_eq(ResourceDrops.amount_at(MonsterDef.Size.LARGE, 20), 12, "(a drop of 12)")
	for n: int in 50:
		ResourceDrops.on_quest(exact.expedition, -1, 20)
	assert_eq(exact.party.resource(Content.area(MOSSY).resource), 686, "the rate exact")
	# XP is not touched.
	var learned := Simulation.new(SEED)
	learned.expedition.mastery.restore(MOSSY, 30_000)
	var xp := Simulation.new(SEED)
	run_ticks(learned, ticks_in(60.0))
	run_ticks(xp, ticks_in(60.0))
	assert_eq(learned.party.heroes[0].xp, xp.party.heroes[0].xp, "the XP as without")


# --- R4 ------------------------------------------------------------------------


func test_r4_told_as_it_happens() -> void:
	var sim := Simulation.new(SEED)
	raise_party(sim, LEVEL)
	sim.expedition.mastery.restore(MOSSY, AreaMastery.KILLS - 1)
	var gained: Array[SimEvent] = []
	for i: int in ticks_in(120.0):
		sim.step()
		gained.append_array(_of_kind(sim.drain_events(), SimEvent.Kind.MASTERY_GAINED))
	assert_eq(gained.size(), 1, "MASTERY_GAINED once")
	if gained.size() == 1:
		assert_eq(gained[0].target_id, Content.area_ids().find(MOSSY), "for Mossy Hollow")
		assert_eq(gained[0].amount, 1, "rank 1")
	assert_eq(sim.expedition.mastery.rank(MOSSY), 1, "the rank held")
	# In the journal, once, and passing in the ticker.
	var main: Main = _main(ROOM_LARGE)
	var journal: Journal = main.hud.journal
	var area: int = Content.area_ids().find(MOSSY)
	var tick: int = main.simulation.tick
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.MASTERY_GAINED, tick, -1, area, 3))
	var written: int = 0
	for i: int in journal.count():
		written += 1 if journal.sentence_of(i) == RANK_3_LINE else 0
	assert_eq(written, 1, "written once: %s" % [journal.lines()])
	assert_eq(journal.ticker_text(), RANK_3_LINE, "in the ticker")
	# A stale one passes nothing.
	run_ticks(main.simulation, 100)
	var stale := SimEvent.new(SimEvent.Kind.MASTERY_GAINED, tick, -1, area, 4)
	main.world.sim_event.emit(stale)
	assert_eq(journal.ticker_text(), RANK_3_LINE, "a stale rank is not in the ticker")
	# Gained while away: in the report's summary.
	var away := Simulation.new(SEED)
	raise_party(away, LEVEL)
	away.expedition.mastery.restore(MOSSY, AreaMastery.KILLS - 1)
	var replay := AwayReplay.new(away, 600.0)
	while not replay.run(1_000_000):
		pass
	assert_eq(_kills_in(replay.report.mastery_ranks, MOSSY), 1, "the report keeps the rank")
	var said: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(replay.report, away.party):
		said.append(row.text())
	var line: String = "Mossy Hollow mastered to rank 1: +4% gold and resources there"
	assert_has(said, line, "the summary says it")


# --- R5 ------------------------------------------------------------------------


func test_r5_seen_on_the_map() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var mastery: AreaMastery = sim.expedition.mastery
	sim.expedition.travel.open[CLAYPITS] = true
	mastery.restore(MOSSY, 2200)
	var map: AreaMapWindow = await _open_map(main)
	var row: AreaMapRow = map.row(MOSSY)
	assert_true(row.mastery_label.is_visible_in_tree(), "Mossy Hollow's mastery shows")
	assert_eq(row.mastery_label.text, "Mastery 5: +20% gold here", "its rank and what it adds")
	var bar: MasteryBar = row.mastery_bar
	assert_true(bar.is_visible_in_tree(), "with its bar")
	var wide: int = int(bar.size.x)
	assert_gt(wide, 20, "(a bar of some width)")
	var filled: int = floori(wide * (2200.0 - 1875.0) / (2700.0 - 1875.0))
	assert_eq(bar.filled, filled, "filled toward the next rank")
	assert_eq(bar.drawn_rects.size(), 2, "drawn: its track and its fill")
	if bar.drawn_rects.size() == 2:
		assert_eq(bar.drawn_rects[1].size.x, float(filled), "the fill as wide")
		assert_eq(bar.drawn_rects[0].size.x, float(wide), "the track the whole bar")
	var tip: String = map.tip.text_for(row.mastery_label)
	assert_eq(
		tip,
		MOSSY_GIVES + "2,200 monsters slain here; rank 6 at 2,700",
		"its tip: what a rank gives, the kills and the next"
	)
	# An open area with none, and the last rank.
	assert_eq(
		map.row(CLAYPITS).mastery_label.text,
		"Mastery 0: next +4% gold",
		"none yet: what the first gives"
	)
	mastery.restore(CLAYPITS, 30_000)
	_frame(main, 0)
	await _frames()
	assert_eq(map.row(CLAYPITS).mastery_label.text, "Mastery 20: +80% gold here", "the last rank")
	assert_eq(map.row(CLAYPITS).mastery_bar.filled, wide, "its bar full")
	assert_eq(
		map.tip.text_for(map.row(CLAYPITS).mastery_label),
		(
			"Each rank adds 4% to the gold and clay found here. 30,000 monsters slain here;"
			+ " every rank earned"
		),
		"its tip"
	)
	# An area not opened shows nothing of it.
	var shut: AreaMapRow = map.row(EMBER)
	assert_false(shut.mastery_label.is_visible_in_tree(), "a shut area: no mastery")
	assert_false(shut.mastery_bar.is_visible_in_tree(), "and no bar")
	# Still frames reword nothing; a kill that moves no pixel neither.
	await _still_frames(main, 2)
	var worded: int = map.worded
	var draws: int = bar.draws
	await _still_frames(main, 120)
	assert_eq(map.worded, worded, "120 still frames: the map words nothing")
	assert_eq(bar.draws, draws, "and the bar draws nothing")
	# Kills within the pixel shown, then into the next one (a pixel is some kills wide).
	assert_lt(wide, 220, "(a pixel of the bar is three kills or more)")
	for kills: int in [_pixel_from(filled, wide), _pixel_from(filled, wide) + 1]:
		mastery.restore(MOSSY, kills)
		await _still_frames(main, 60)
		assert_eq(bar.filled, filled, "%d kills: the same pixel" % kills)
		assert_eq(map.worded, worded, "%d kills: a kill that moves no pixel words nothing" % kills)
		assert_eq(bar.draws, draws, "%d kills: and draws nothing" % kills)
		assert_eq(
			map.tip.text_for(row.mastery_label),
			(
				MOSSY_GIVES
				+ "%s monsters slain here; rank 6 at 2,700" % UiFormat.group_thousands(kills)
			),
			"%d kills: the tip says them" % kills
		)
	mastery.restore(MOSSY, _pixel_from(filled + 1, wide))
	await _still_frames(main, 2)
	assert_eq(map.worded, worded + 1, "the bar's pixel moves: worded once")
	assert_eq(bar.filled, filled + 1, "a pixel more")
	assert_eq(bar.draws, draws + 1, "drawn once")
	mastery.restore(MOSSY, 2700)
	await _still_frames(main, 2)
	assert_eq(row.mastery_label.text, "Mastery 6: +24% gold here", "a rank: reworded")


# --- R6 ------------------------------------------------------------------------


func test_r6_old_saves_load() -> void:
	assert_eq(Simulation.SAVE_VERSION, 13, "version 13")
	assert_eq(Simulation.new(SEED).state_hash(), FRESH_HASH, "a fresh game hashes as on dev")
	var data: Dictionary = _old_save()
	assert_false(data.has("mastery"), "(a save without it)")
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "no problem")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	for area: StringName in Content.area_ids():
		assert_eq(loaded.expedition.mastery.kills(area), 0, "%s at 0 kills" % area)
	assert_eq(loaded.state_hash(), LOADED_HASH, "hashed as on dev")
	# An empty mastery, or one of no kills, is the same as none.
	var none_yet: Array[Dictionary] = [{}, {"mossy_hollow": 0}, {"claypits": 0, "ember_deep": 0}]
	for mastery: Dictionary in none_yet:
		var saved: Dictionary = _old_save()
		saved["mastery"] = mastery
		assert_eq(Simulation.save_problems(saved), PackedStringArray(), "%s: no problem" % mastery)
		var kept: Simulation = Simulation.from_save(saved)
		assert_not_null(kept, "%s: it loads" % mastery)
		if kept != null:
			assert_eq(kept.state_hash(), LOADED_HASH, "%s: hashed as without it" % mastery)
