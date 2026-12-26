extends HudFixture
## Spec 103: "side quests" become quests, in what the player reads, the code and the data, and
## quests and gates share one base definition, [JobDef].

const ROGUE_ID: int = 2

# --- R2 ------------------------------------------------------------------------


func test_r2_the_player_reads_quest() -> void:
	_sim = Simulation.new(1)
	_build_hud()
	_hud.advance(0.0)
	var shown: Array[String] = []
	shown.append_array(HelpPanel.IDEA)
	# The hero window's Hero tab tip.
	_ui.hero_windows.toggle(ROGUE_ID)
	var sheet: HeroWindow = _ui.hero_windows.front()
	assert_not_null(sheet, "a hero window is open")
	if sheet != null:
		var tip: String = _ui.tip.text_for(sheet.tab_buttons[HeroWindow.Page.HERO])
		assert_ne(tip, "", "the Hero tab has a tip")
		shown.append(tip)
	# The away story.
	var report := AwayReport.new()
	report.seconds = 600.0
	report.quests_done = 3
	report.quests_missed = 2
	var labels: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(report, _sim.party):
		labels.append(row.label)
		shown.append("%s %s" % [row.label, row.value])
	assert_has(labels, "Quests done", "the away story's row")
	assert_has(labels, "Quests missed", "and the misses'")
	# The tally window and the journal, each told of a quest done and two missed.
	var quest: int = Content.quest_ids().find(&"locked_chest")
	var skill: int = Content.microskill_ids().find(&"lockpicker")
	for event: SimEvent in [
		SimEvent.new(SimEvent.Kind.QUEST_DONE, 1, ROGUE_ID, quest, 40),
		SimEvent.new(SimEvent.Kind.QUEST_MISSED, 2, -1, quest, skill, false),
		SimEvent.new(SimEvent.Kind.QUEST_MISSED, 3, -1, quest, skill, true),
	]:
		_world.sim_event.emit(event)
	var tally: TallyWindow = _hud.tally
	tally.open()
	tally.spans.choose(Tally.Span.SESSION)
	_hud.advance(STEP)
	var rows: Array[String] = tally.text.rows()
	assert_has(rows, "Rogue: 1 quest", "the tally's line")
	shown.append_array(rows)
	var journal: Array[String] = _hud.journal.lines()
	assert_eq(journal.size(), 3, "a journal line each")
	shown.append_array(journal)
	for text: String in shown:
		assert_false(text.to_lower().contains("side quest"), "no side quest in: %s" % text)


# --- R4 ------------------------------------------------------------------------


func test_r4_quests_and_gates_are_jobs() -> void:
	var jobs: Array[Resource] = []
	for id: StringName in Content.quest_ids():
		jobs.append(Content.quest(id))
	for id: StringName in Content.gate_ids():
		jobs.append(Content.gate(id))
	assert_eq(jobs.size(), Content.quest_ids().size() + Content.gate_ids().size())
	for job: Resource in jobs:
		assert_true(job is JobDef, "%s is a JobDef" % job.resource_path)
		if job is QuestDef:
			assert_eq((job as JobDef).work_range(), Vector2(8.0, 18.0), "a quest: 8 to 18 seconds")
		elif job is JobDef:
			assert_eq((job as JobDef).work_range(), Vector2(3.0, 6.0), "a gate: 3 to 6 seconds")
		if job is JobDef:
			assert_eq((job as JobDef).validate(), PackedStringArray(), "and sound")
	var quest: QuestDef = Content.quest(Content.quest_ids()[0]).duplicate()
	var gate: GateDef = Content.gate(Content.gate_ids()[0]).duplicate()
	for job: JobDef in [quest, gate]:
		var unknown: JobDef = job.duplicate()
		unknown.microskill = &"juggling"
		assert_eq(
			unknown.validate(), PackedStringArray(["microskill juggling does not exist"]), "unknown"
		)
		var none: JobDef = job.duplicate()
		none.microskill = &""
		assert_eq(none.validate(), PackedStringArray(["microskill is empty"]), "no microskill")
		var span: Vector2 = job.work_range()
		for seconds: float in [span.y + 3.0, span.x - 0.5]:
			var slow: JobDef = job.duplicate()
			slow.work_seconds = seconds
			assert_eq(
				slow.validate(),
				PackedStringArray(
					["work_seconds %s is outside %s to %s" % [seconds, span.x, span.y]]
				),
				"work out of range"
			)
		var unnamed: JobDef = job.duplicate()
		unnamed.display_name = ""
		unnamed.description = ""
		assert_eq(
			unnamed.validate(),
			PackedStringArray(["display_name is empty", "description is empty"]),
			"naming"
		)
	quest.reward_factor = 0.0
	quest.miss_damage = 1.0
	assert_eq(
		quest.validate(),
		PackedStringArray(
			["reward_factor 0.0 is not above 0", "miss_damage 1.0 is outside 0 to below 1"]
		),
		"a quest's own checks follow"
	)
