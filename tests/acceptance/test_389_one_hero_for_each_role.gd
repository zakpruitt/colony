extends HudFixture
## Acceptance tests for specs/389-one-hero-for-each-role/spec.md, one per requirement. R6 is held by
## the tables of [code]python tools/dev.py runs --only=test_sim_hours[/code].

const ROLE := HeroClassDef.Role
## Each role's word, the front of the line first.
const WORDS: Array[String] = ["Tank", "Damage", "Support", "Healer"]
## The words two of the roles had, in lower case.
const GONE_WORDS: Array[String] = ["striker", "caster"]
const WIKI_FOLDER: String = "res://docs/wiki"
const STARTERS: Array[StringName] = [&"knight", &"rogue", &"bard", &"cleric"]
const STAR_CHART: StringName = &"mages_star_chart"
## What the Mage asks: gold, a resource and how much of it.
const MAGE_ASKS: Array = [300, &"glowcaps", 40]
## The rolls R4 counts: so many caches of so many colonies that have found nobody.
const ROLL_SEEDS: int = 40
const ROLL_CACHES: int = 100
## How far from its share of them each class's finds may fall, as a part of that share.
const ROLL_SLACK: float = 0.25
const HERO: int = 1
const HURT: int = 2
const FOE: int = 10
## What a saved colony holds that a new one does not.
const SAVED_GOLD: int = 777
const SAVED_TICKS: int = 50

# --- Helpers -------------------------------------------------------------------


## Every order [param classes] can be given in.
static func _orders(classes: Array[StringName]) -> Array[Array]:
	if classes.size() < 2:
		return [classes]
	var found: Array[Array] = []
	for i: int in classes.size():
		var rest: Array[StringName] = classes.duplicate()
		rest.remove_at(i)
		for order: Array in _orders(rest):
			var whole: Array[StringName] = [classes[i]]
			whole.append_array(order)
			found.append(whole)
	return found


## The role of a hero of [param class_id], as its table has it.
static func _role_of(class_id: StringName) -> HeroClassDef.Role:
	return ClassTable.of(class_id).value_of("role") as HeroClassDef.Role


## The words of the roles of heroes of [param classes] as they stand when a fight begins, the one
## nearest the monsters first: the party comes in [param from_left], or from the right.
static func _roles_in_line(classes: Array[StringName], from_left: bool) -> String:
	var heroes: Array[Combatant] = []
	for class_id: StringName in classes:
		heroes.append(Combatant.from_hero(Content.hero_class(class_id), 1, heroes.size() + 1))
	var foe: Combatant = Combatant.from_monster(make_monster_def(), 1, FOE)
	var battle := Battle.new(heroes, [foe], 0.0, 16.0, from_left, SimRng.new(1))
	var line: Array[Combatant] = battle.heroes.duplicate()
	line.sort_custom(func(a: Combatant, b: Combatant) -> bool: return (a.x > b.x) == from_left)
	return ", ".join(line.map(func(hero: Combatant) -> String: return WORDS[hero.role]))


## The classes of [param heroes], in order.
static func _classes_of(heroes: Array[Hero]) -> Array[StringName]:
	var classes: Array[StringName] = []
	for hero: Hero in heroes:
		classes.append(hero.class_id)
	return classes


## The class whose artifact cache [param cache] of [param sim]'s stage holds, &"" for none, rolled
## as if the party stood on that side path.
static func _found_in(sim: Simulation, cache: int) -> StringName:
	var on: int = sim.expedition.side_path
	sim.expedition.side_path = cache
	ArtifactFinds.on_cache(sim.expedition, HERO)
	sim.expedition.side_path = on
	var told: Array[SimEvent] = _of_kind(
		sim.expedition.drain_events(), SimEvent.Kind.ARTIFACT_FOUND
	)
	return &"" if told.is_empty() else Content.hero_class_ids()[told[0].target_id]


# --- R1 ------------------------------------------------------------------------


func test_r1_four_roles() -> void:
	var filled: Array[String] = []
	for class_id: StringName in Content.hero_class_ids():
		var role: HeroClassDef.Role = Content.hero_class(class_id).role
		assert_eq(WORDS[role], WORDS[_role_of(class_id)], "the %s's role" % class_id)
		if classes_in_play().has(class_id) and not filled.has(WORDS[role]):
			filled.append(WORDS[role])
	for word: String in WORDS:
		assert_has(filled, word, "a hero in play for each role")

	var heroes_page: String = FileAccess.get_file_as_string(WIKI_FOLDER + "/heroes.html")
	for party: Array in class_parties():
		var sim := Simulation.new(1)
		for place: int in party.size():
			stand_in(sim.party, party[place] as StringName, place)
		_make_hud(sim)
		for hero: Hero in sim.party.heroes:
			var shown: HeroWindow = _open(hero.id)
			_hud.advance(STEP)
			var word: String = WORDS[_role_of(hero.class_id)]
			var named: String = hero.def().display_name
			assert_eq(shown.readout.line(&"role"), word, "the %s's window" % named)
			if not hero.def().in_play():
				continue
			var row: String = '<a href="#%s">%s</a></td><td>%s</td>' % [hero.class_id, named, word]
			assert_true(heroes_page.contains(row), "the %s's row in the wiki: %s" % [named, word])

	for party: Array in class_parties():
		var classes: Array[StringName] = []
		classes.assign(party)
		var lines: Dictionary[String, bool] = {}
		for order: Array in _orders(classes):
			for from_left: bool in [true, false]:
				lines[_roles_in_line(order, from_left)] = true
		assert_eq(
			lines.keys(), ["Tank, Damage, Support, Healer"], "%s, whoever is named first" % [party]
		)

	for file: String in DirAccess.get_files_at(WIKI_FOLDER):
		if not file.ends_with(".html"):
			continue
		var page: String = FileAccess.get_file_as_string(WIKI_FOLDER.path_join(file)).to_lower()
		for word: String in GONE_WORDS:
			assert_false(page.contains(word), "no %s in the wiki's %s" % [word, file])


# --- R2 ------------------------------------------------------------------------


func test_r2_a_new_game_starts_with_one_of_each() -> void:
	assert_eq(Party.STARTING_CLASSES, STARTERS, "the four a new game gives")
	_make_hud(Simulation.new(2))
	var party: Party = _sim.party
	assert_eq(_classes_of(party.heroes), STARTERS, "a new game's four, in order")
	var ids: Array[int] = []
	var words: Array[String] = []
	for hero: Hero in party.heroes:
		ids.append(hero.id)
		words.append(WORDS[hero.def().role])
	assert_eq(ids, [1, 2, 3, 4] as Array[int], "their ids")
	assert_eq(words, WORDS, "one of each role, the tank in front")
	var framed: Array[int] = []
	for frame: HeroFrameView in _hud.frames:
		framed.append(frame.hero_id)
	assert_eq(framed, ids, "their frames, in the same order")
	assert_eq(party.bench.size() + party.artifacts.size(), 0, "nobody at camp, nobody found")
	assert_true(_sim.roster.is_hidden(&"mage"), "the Mage among those still to find")
	assert_eq(_sim.roster.still_hidden(), classes_to_find().size(), "all in play but the four")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_mage_is_recruited() -> void:
	var def: HeroClassDef = Content.hero_class(&"mage")
	assert_eq(def.artifact_name, "Mage's Star Chart", "what brings it")
	assert_eq(def.artifact_picture, STAR_CHART, "the chart's picture")
	assert_true(UiIcon.has_picture(STAR_CHART), "is drawn")
	if UiIcon.has_picture(STAR_CHART):
		var chart: PackedByteArray = Pictures.shown(RosterCard.artifact_of(def)).get_data()
		for other: StringName in [&"artifact", &"tinkers_wrench", &"witch_doctors_mask"]:
			var theirs: PackedByteArray = Pictures.shown(UiIcon.picture(other)).get_data()
			assert_ne(chart, theirs, "and is its own, not %s" % other)
	assert_eq(
		[def.recruit_gold, def.recruit_resource, def.recruit_resource_count], MAGE_ASKS, "its price"
	)

	# Found in the first cache that holds it.
	var sim := Simulation.new(1)
	var cache: int = 0
	while cache < ROLL_CACHES and _found_in(sim, cache) != &"mage":
		sim.party.artifacts.clear()
		cache += 1
	assert_eq(sim.party.artifacts, [&"mage"] as Array[StringName], "found in a cache")
	assert_true(sim.roster.is_waiting(&"mage"), "it waits at camp")

	for short: Array in [[299, 40], [300, 39]]:
		sim.party.gold = short[0] as int
		sim.party.set_resource(&"glowcaps", short[1] as int)
		sim.roster.recruit(&"mage")
		run_ticks(sim, 1)
		assert_eq(sim.party.bench.size(), 0, "%d gold and %d glowcaps are not enough" % short)
	sim.party.gold = 300
	sim.party.set_resource(&"glowcaps", 40)
	sim.roster.recruit(&"mage")
	var told: Array[SimEvent] = run_ticks(sim, 1)
	assert_eq(_of_kind(told, SimEvent.Kind.HERO_RECRUITED).size(), 1, "its price is enough")
	assert_eq([sim.party.gold, sim.party.resource(&"glowcaps")], [0, 0], "and is paid")
	assert_eq(_classes_of(sim.party.bench), [&"mage"] as Array[StringName], "it sits on the bench")
	assert_eq(_classes_of(sim.party.heroes), STARTERS, "the four go on")


# --- R4 ------------------------------------------------------------------------


func test_r4_as_easy_to_find() -> void:
	var chances: Dictionary[StringName, float] = {}
	for class_id: StringName in Content.hero_class_ids():
		var def: HeroClassDef = Content.hero_class(class_id)
		var table: ClassTable = ClassTable.of(class_id)
		var chance: float = table.value_of("artifact_chance")
		assert_eq(def.artifact_chance, chance, "the %s's artifact" % class_id)
		assert_eq(
			[def.recruit_gold, def.recruit_resource, def.recruit_resource_count],
			[
				table.value_of("recruit_gold"),
				table.value_of("recruit_resource"),
				table.value_of("recruit_resource_count")
			],
			"what the %s asks" % class_id
		)
		if chance > 0.0:
			chances[class_id] = chance
	assert_has(chances, &"mage", "a cache may hold the Mage's")

	var found: Dictionary[StringName, int] = {}
	for seed_value: int in range(1, ROLL_SEEDS + 1):
		var sim := Simulation.new(seed_value)
		for cache: int in ROLL_CACHES:
			var class_id: StringName = _found_in(sim, cache)
			found[class_id] = found.get(class_id, 0) + 1
			sim.party.artifacts.clear()
	for class_id: StringName in chances:
		var share: float = ROLL_SEEDS * ROLL_CACHES * chances[class_id]
		var times: float = found.get(class_id, 0)
		assert_almost_eq(times, share, share * ROLL_SLACK, "how often the %s is found" % class_id)


# --- R5 ------------------------------------------------------------------------


func test_r5_only_the_cleric_strikes_to_mend() -> void:
	assert_true(Content.hero_class(&"cleric").strikes_mend, "the Cleric's strikes mend")
	for class_id: StringName in Content.hero_class_ids():
		var mends: bool = ClassTable.of(class_id).value_of("strikes_mend")
		var def: HeroClassDef = Content.hero_class(class_id)
		assert_eq(def.strikes_mend, mends, "whether the %s's strikes mend" % class_id)
		var hurt: Combatant = Combatant.from_hero(
			make_hero_def(ROLE.TANK, {"windup": 100.0}), 1, HURT
		)
		hurt.health = 50
		var foe: Combatant = Combatant.from_monster(
			make_monster_def({"windup": 100.0, "max_health": 10_000}), 1, FOE
		)
		var hero: Combatant = Combatant.from_hero(def, 1, HERO)
		var battle := Battle.new([hurt, hero], [foe], 0.0, 16.0, true, SimRng.new(1))
		var struck: Array[SimEvent] = []
		for i: int in LIMIT_TICKS_90_S:
			battle.step()
			for event: SimEvent in battle.drain_events():
				if event.source_id != HERO:
					continue
				if event.kind in [SimEvent.Kind.HEALED, SimEvent.Kind.HIT, SimEvent.Kind.MISSED]:
					struck.append(event)
			if not struck.is_empty():
				break
		assert_eq(struck.size(), 1, "the %s strikes" % class_id)
		if struck.is_empty():
			continue
		assert_eq(struck[0].target_id, HURT if mends else FOE, "whom the %s strikes" % class_id)
		assert_eq(struck[0].kind == SimEvent.Kind.HEALED, mends, "a heal, by the %s" % class_id)
		assert_eq(hurt.health > 50, mends, "the hurt hero, by the %s" % class_id)

	var mender: HeroClassDef = make_hero_def(ROLE.HEALER, {"strikes_mend": true, "heal_power": 1})
	assert_eq(mender.validate(), PackedStringArray(), "one whose strikes mend, and heals")
	mender.heal_power = 0
	var problems: PackedStringArray = mender.validate()
	assert_eq(problems.size(), 1, "with no healing it is refused: %s" % problems)
	assert_string_contains("\n".join(problems), "heal_power")
	mender.role = ROLE.TANK
	assert_eq(mender.validate(), problems, "whatever its role")
	mender.role = ROLE.HEALER
	mender.strikes_mend = false
	assert_eq(mender.validate(), PackedStringArray(), "a healer whose strikes hurt needs none")


# --- R7 ------------------------------------------------------------------------


func test_r7_an_older_save_is_set_aside() -> void:
	assert_eq(Simulation.SAVE_VERSION, 15, "the save's version")
	var sim := Simulation.new(3)
	run_ticks(sim, SAVED_TICKS)
	sim.party.gold = SAVED_GOLD
	var data: Dictionary = _through_json(sim.to_save())
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "today's save loads")
	# The same game as version 13 saved it: the Mage was the third hero a new game gave.
	data["version"] = 13
	data["heroes"][2]["class"] = "mage"
	assert_eq(
		Simulation.save_problems(data),
		PackedStringArray(["version: version 13, not 15"]),
		"one of version 13 is refused, for its version"
	)
	assert_null(Simulation.from_save(data), "and does not load")

	var text: String = JSON.stringify(data)
	var main: Main = main_on_save(text)
	var fresh: Simulation = main.simulation
	assert_eq([fresh.tick, fresh.party.gold], [0, 0], "a new game begins")
	assert_eq(_classes_of(fresh.party.heroes), STARTERS, "with the new four")
	run_ticks(fresh, SAVED_TICKS)
	assert_eq(fresh.tick, SAVED_TICKS, "and plays")
	main.save_now()
	var aside: String = save_path() + SaveStore.REFUSED_SUFFIX
	assert_true(FileAccess.file_exists(aside), "the older save is set aside")
	if FileAccess.file_exists(aside):
		assert_eq(FileAccess.get_file_as_string(aside), text, "as it was")
	main.free()
