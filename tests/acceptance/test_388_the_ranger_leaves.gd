extends SidePathFixture
## Acceptance tests for specs/388-the-ranger-leaves/spec.md, one per requirement. R5 is held by the
## recorded games ([code]test_380_recorded_games[/code]) and by the hours of
## [code]python tools/dev.py runs --only=test_sim_hours[/code].

## The Ranger, and what was its own: its abilities, looks and artifact.
const GONE: StringName = &"ranger"
const GONE_ABILITIES: Array[StringName] = [&"longshot", &"skyward_volley", &"pounce", &"thornsnare"]
const GONE_LOOKS: Array[StringName] = [
	&"ranger_autumn", &"ranger_frostpine", &"longshot_nightbloom"
]
const GONE_ARTIFACT: StringName = &"rangers_whistle"
## The rolls R1 looks at: so many caches of so many colonies.
const ROLL_SEEDS: int = 40
const ROLL_CACHES: int = 25
const BARD_ID: int = 3
## The ticks of a Hidden Crack's 3 seconds of work: by a natural, and by one who is not.
const CRACK: StringName = &"hidden_crack"
const CRACK_NATURAL: int = 24
const CRACK_PLAIN: int = 30
## What a saved colony holds that a new one does not, and how one may know a class, by the place
## in the save that names it.
const SAVED_GOLD: int = 777
const SAVED_TICKS: int = 50
const KNOWN_AS: Dictionary[String, String] = {
	"going down": "heroes[2].class", "benched": "bench[0].class", "only found": "artifacts[0]"
}

# --- Helpers -------------------------------------------------------------------


## [param ids] as text, sorted.
static func _sorted_names(ids: Array) -> PackedStringArray:
	var names: PackedStringArray = []
	for id: StringName in ids:
		names.append(String(id))
	names.sort()
	return names


## [param sim]'s party opens the Hidden Crack at [param found] ([method _first_of_gate]). Returns
## who began it, the ticks it was given and the ticks it took.
func _crack_opened(sim: Simulation, found: Vector3i) -> Array[int]:
	_stand_before(sim, found.y, found.z, 1)
	var working: Callable = func() -> bool: return sim.expedition.state == Expedition.State.WORKING
	var events: Array[SimEvent] = _events_until(sim, working, 200)
	events.append_array(_events_until(sim, func() -> bool: return not working.call(), 200))
	var began: Array[SimEvent] = _of_kind(events, SimEvent.Kind.GATE_STARTED)
	var ended: Array[SimEvent] = _of_kind(events, SimEvent.Kind.GATE_OPENED)
	assert_eq([began.size(), ended.size()], [1, 1], "the crack is opened, once")
	if began.size() != 1 or ended.size() != 1:
		return []
	return [began[0].source_id, began[0].amount, ended[0].tick - began[0].tick]


## The text of the save of a colony that knows the Tinker as [param known] says
## ([constant KNOWN_AS]).
func _saved_with_a_tinker(known: String) -> String:
	var sim := Simulation.new(3)
	run_ticks(sim, SAVED_TICKS)
	sim.party.gold = SAVED_GOLD
	if known == "going down":
		stand_in(sim.party, &"tinker")
	elif known == "benched":
		bench_hero(sim, Content.hero_class(&"tinker"))
	sim.party.artifacts.assign([&"tinker"])
	return JSON.stringify(sim.to_save())


# --- R1 ------------------------------------------------------------------------


func test_r1_the_ranger_is_no_class() -> void:
	assert_does_not_have(Content.hero_class_ids(), GONE, "the classes")
	for ability: StringName in GONE_ABILITIES:
		assert_null(Content.ability(ability), "no %s" % ability)
	for look: StringName in GONE_LOOKS:
		assert_null(Content.cosmetic(look), "no %s to wear" % look)
	assert_null(Content.camp_talk(&"ranger_the_bats"), "nothing said of it by the fire")
	assert_null(Content.tale(&"ranger_deer"), "nor of a trip of its")
	var artifacts: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		artifacts.append(Content.hero_class(class_id).artifact_picture)
	assert_does_not_have(artifacts, GONE_ARTIFACT, "no class is brought by its whistle")
	var shown: Array[StringName] = []
	for moment: StringName in Showcase.names():
		if String(moment).ends_with(Showcase.CLASS_MOMENT):
			shown.append(StringName(String(moment).trim_suffix(Showcase.CLASS_MOMENT)))
	assert_eq(
		_sorted_names(shown),
		_sorted_names(finished_classes()),
		"the showcase shows each class, and no other"
	)

	var found: Dictionary[StringName, int] = {}
	for seed_value: int in range(1, ROLL_SEEDS + 1):
		var sim := Simulation.new(seed_value)
		for cache: int in ROLL_CACHES:
			sim.expedition.side_path = cache
			ArtifactFinds.on_cache(sim.expedition, ROGUE_ID)
			var told: Array[SimEvent] = sim.expedition.drain_events()
			for event: SimEvent in _of_kind(told, SimEvent.Kind.ARTIFACT_FOUND):
				var class_id: StringName = Content.hero_class_ids()[event.target_id]
				found[class_id] = found.get(class_id, 0) + 1
			sim.party.artifacts.clear()
	assert_eq(
		_sorted_names(found.keys()),
		_sorted_names(classes_to_find()),
		"what %d caches held: %s" % [ROLL_SEEDS * ROLL_CACHES, found]
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_nothing_is_kept_for_it() -> void:
	assert_null(ClassDrawers.script_of(GONE), "no drawer of its")
	# Each table with a row a class has rows of the classes there are, so one that goes takes its
	# rows; and a finished one has all it should.
	var tables: Dictionary[String, Dictionary] = {
		"a ribbon": HeroCloth.CLOTHS,
		"a material": HeroMaterial.KINDS,
		"idle extras": HeroSparks.EXTRAS,
	}
	for what: String in tables:
		for class_id: StringName in tables[what]:
			assert_has(Content.hero_class_ids(), class_id, "%s of a class there is" % what)
	for class_id: StringName in finished_classes():
		var table: ClassTable = ClassTable.of(class_id)
		var due: Dictionary[String, bool] = {
			"a ribbon": table.has_ribbon(),
			"a material": true,
			"idle extras": not table.extras().is_empty(),
		}
		for what: String in tables:
			var has: bool = tables[what].has(class_id)
			assert_eq(has, due[what], "the %s: %s, as its table says" % [class_id, what])
	# So does each material, and each way to draw an extra, have a class.
	var worn: Array = HeroMaterial.KINDS.values()
	for kind: String in HeroMaterial.Kind.keys():
		var number: int = HeroMaterial.Kind[kind]
		assert_true(kind == "NONE" or worn.has(number), "a class wears %s" % kind)
	var drawn: Dictionary[int, bool] = {}
	for rows: Array in HeroSparks.EXTRAS.values():
		for row: Dictionary in rows:
			drawn[row["look"] as int] = true
	for look: String in HeroSparks.Look.keys():
		var number: int = HeroSparks.Look[look]
		assert_true(drawn.has(number), "a class has an extra drawn as %s" % look)

	for tone: String in ["", "_hot", "_dim"]:
		for named: StringName in [GONE] + GONE_LOOKS:
			var colour: String = String(named) + tone
			assert_false(Deepglow.has_colour(StringName(colour)), "no colour named %s" % colour)
	for picture: StringName in GONE_ABILITIES + [GONE_ARTIFACT]:
		assert_false(UiIcon.has_picture(picture), "no picture of %s" % picture)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_tinker_spots_traps() -> void:
	var def: HeroClassDef = Content.hero_class(&"tinker")
	assert_eq([def.natural_skill(), def.skill_level()], [&"trapspotter", 3], "the Tinker's")
	assert_eq(Content.hero_class(&"rogue").natural_skill(), &"lockpicker", "the Rogue's stays")
	var naturals: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		naturals.append(Content.hero_class(class_id).natural_skill())
	for skill: StringName in Content.microskill_ids():
		assert_has(naturals, skill, "a class is born to %s" % skill)

	# Brought down from the bench, it opens the crack nobody in the party could.
	var found: Vector3i = _first_of_gate(CRACK)
	var sim: Simulation = winding_simulation(found.x)
	raise_party(sim, QUEST_LEVEL)
	var tinker: Hero = bench_hero(sim, def, QUEST_LEVEL)
	assert_eq(_lowest_with(sim, &"trapspotter"), -1, "setup: nobody going down spots traps")
	sim.roster.swap(tinker.id)
	run_until_told(sim, SimEvent.Kind.HERO_FIELDED, LIMIT_TICKS_5_MIN)
	assert_has(sim.party.heroes, tinker, "setup: it goes down")
	assert_eq(
		_crack_opened(sim, found),
		[tinker.id, CRACK_NATURAL, CRACK_NATURAL] as Array[int],
		"by the Tinker, at a natural's pace"
	)
	# One who only chose the skill takes longer.
	sim = winding_simulation(found.x)
	raise_party(sim, QUEST_LEVEL)
	sim.set_skill(BARD_ID, &"trapspotter")
	assert_eq(
		_crack_opened(sim, found),
		[BARD_ID, CRACK_PLAIN, CRACK_PLAIN] as Array[int],
		"by a Bard given the skill"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_a_save_with_a_ranger_is_set_aside() -> void:
	for known: String in KNOWN_AS:
		var good: String = _saved_with_a_tinker(known)
		var loaded: Dictionary = JSON.parse_string(good)
		assert_eq(
			Simulation.save_problems(loaded), PackedStringArray(), "%s: a Tinker's loads" % known
		)
		# The same save with a Ranger for its Tinker.
		var text: String = good.replace('"tinker"', '"%s"' % GONE)
		assert_ne(text, good, "%s: setup: the save names it" % known)
		var data: Dictionary = JSON.parse_string(text)
		var problems: PackedStringArray = Simulation.save_problems(data)
		assert_gt(problems.size(), 0, "%s: a Ranger's is refused" % known)
		for problem: String in problems:
			assert_true(problem.contains(GONE), "%s: for the Ranger: %s" % [known, problem])
		var where: bool = "\n".join(problems).contains(KNOWN_AS[known])
		assert_true(where, "%s: and says where: %s" % [known, problems])
		assert_null(Simulation.from_save(data), "%s: it does not load" % known)

		var main: Main = main_on_save(text)
		assert_eq(main.simulation.tick, 0, "%s: a new game begins" % known)
		assert_eq(main.simulation.party.gold, 0, "%s: with nothing of the old one" % known)
		run_ticks(main.simulation, SAVED_TICKS)
		assert_eq(main.simulation.tick, SAVED_TICKS, "%s: and plays" % known)
		main.save_now()
		var aside: String = save_path() + SaveStore.REFUSED_SUFFIX
		assert_true(FileAccess.file_exists(aside), "%s: the save is set aside" % known)
		if FileAccess.file_exists(aside):
			assert_eq(FileAccess.get_file_as_string(aside), text, "%s: as it was" % known)
		main.free()
		_delete_saved_files()
