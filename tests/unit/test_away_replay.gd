extends ColonyTest
## AwayReplay steps the real simulation for the time away and counts what happened; AwayStory
## words its report.


func _saved() -> Dictionary:
	var sim := Simulation.new(Main.SIMULATION_SEED)
	for i: int in 2000:
		sim.step()
	return JSON.parse_string(JSON.stringify(sim.to_save()))


func test_a_slice_stops_at_its_budget() -> void:
	var replay := AwayReplay.new(Simulation.from_save(_saved()), 8.0 * 3600.0)
	assert_false(replay.run(2_000), "eight hours do not fit in 2 ms")
	assert_gt(replay.done_ticks, 0)
	assert_lt(replay.fraction(), 1.0)


func test_no_time_is_done_at_once() -> void:
	var replay := AwayReplay.new(Simulation.from_save(_saved()), 0.0)
	assert_true(replay.is_done())
	assert_true(replay.run(1_000))


func test_durations_read_as_hours_and_minutes() -> void:
	assert_eq(AwayStory.duration(30.0 * 60.0), "30m")
	assert_eq(AwayStory.duration(65.0 * 60.0), "1h 5m")
	assert_eq(AwayStory.duration(8.0 * 3600.0), "8h 0m")


func test_the_most_needed_microskill_was_missed_most_ties_to_the_first() -> void:
	var replay := AwayReplay.new(Simulation.from_save(_saved()), 0.0)
	var ids: Array[StringName] = Content.microskill_ids()
	assert_eq(replay.report.most_needed_microskill, &"", "nothing missed, nothing needed")
	replay._missed_by_skill = {3: 1, 1: 2, 4: 2}
	replay.run(1_000)
	assert_eq(replay.report.most_needed_microskill, ids[1], "the most missed; a tie to the first")
	replay._missed_by_skill = {3: 1, 1: 2, 4: 3}
	replay.run(1_000)
	assert_eq(replay.report.most_needed_microskill, ids[4])


func test_the_best_find_is_the_largest_then_gold_then_the_most() -> void:
	var replay := AwayReplay.new(Simulation.from_save(_saved()), 0.0)
	assert_eq(replay.report.best_find.x, -1, "no quest, no find")
	var ids: Array[StringName] = Content.quest_ids()
	var chest: int = ids.find(&"locked_chest")
	var stone: int = ids.find(&"rune_stone")
	# Each is told after the one before: the quest, its size, what it paid, and the best so far.
	for told: Array in [
		[stone, 0, 900, Vector3i(stone, 0, 900)],
		[chest, 0, 40, Vector3i(chest, 0, 40)],
		[stone, 0, 950, Vector3i(chest, 0, 40)],
		[chest, 0, 60, Vector3i(chest, 0, 60)],
		[stone, 2, 10, Vector3i(stone, 2, 10)],
		[chest, 1, 5000, Vector3i(stone, 2, 10)],
	]:
		var done := SimEvent.new(SimEvent.Kind.QUEST_DONE, 0, 1, told[0] as int, told[2] as int)
		done.grade = told[1] as int
		replay._count_quest(done)
		assert_eq(replay.report.best_find, told[3] as Vector3i, "after %s" % [told])
	assert_eq(replay.report.quests_done, 6)
	assert_eq(Vector2i(replay.report.quests_fine, replay.report.quests_grand), Vector2i.ONE)


func test_gold_gained_counts_what_was_earned_before_auto_buy_spent_it() -> void:
	var sim: Simulation = Simulation.from_save(_saved())
	sim.camp.set_auto_buy(true)
	sim.step()
	sim.drain_events()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.to_save()))
	var seconds: float = 1800.0
	var reference: Simulation = Simulation.from_save(saved)
	var earned: int = 0
	for i: int in GamePace.ticks_in(seconds):
		reference.step()
		for event: SimEvent in reference.drain_events():
			if event.kind == SimEvent.Kind.GOLD_GAINED:
				earned += event.amount
	var replay := AwayReplay.new(Simulation.from_save(saved), seconds)
	while not replay.run(1_000_000):
		pass
	assert_gt(replay.report.upgrades_bought, 0, "auto-buy spent some of it")
	assert_eq(replay.report.gold_gained, earned, "the report tells the gold earned")
