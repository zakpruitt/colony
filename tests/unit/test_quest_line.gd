extends HudFixture
## The journal's line for a quest done writes its reward as every other line writes a number.


func test_a_large_reward_is_grouped() -> void:
	_sim = Simulation.new(1)
	_build_hud()
	for id: StringName in Content.quest_ids():
		var quest: int = Content.quest_ids().find(id)
		_world.sim_event.emit(SimEvent.new(SimEvent.Kind.QUEST_DONE, _sim.tick, 0, quest, 12345))
		var line: String = _hud.journal.sentence_of(0)
		assert_string_contains(line, "12,345", "%s: %s" % [id, line])
