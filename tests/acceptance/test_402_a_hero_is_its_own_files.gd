extends CampFixture
## Acceptance tests for specs/402-a-hero-is-its-own-files/spec.md, one per requirement. R6 is held
## by [code]python tools/dev.py runs --only=test_parties[/code]; R5, R7 and R8 by the suite and the
## diff.
##
## The classes tried are the test's own, copies of one the game has, so that each test holds
## whichever of the game's are finished. A file of one is put under its name in the engine's cache
## ([method _put_files]): the game finds it there as it finds one of the project's.

const DRAWER: String = "res://game/effects/classes/%s_drawer.gd"
const PICTURES: String = "res://assets/sprites/ui/pictures_%s.png"
const FIGURE: String = "res://assets/sprites/heroes/%s.png"
const SHOWCASE: PackedScene = preload("res://game/dev/showcase.tscn")
const DEMO: PackedScene = preload("res://game/entities/character_demo.tscn")
const PREVIEW: PackedScene = preload("res://game/dev/camp_preview.tscn")
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const KNIGHT: StringName = &"knight"
const ROGUE: StringName = &"rogue"
## A class with a drawer and pictures under its name, and one with neither.
const FILED: StringName = &"test_filed"
const BARE: StringName = &"test_bare"
## A class a cache may hold, and three of its role that none holds.
const FOUND: StringName = &"test_found"
const UNSEEN: Array[StringName] = [&"test_unseen_a", &"test_unseen_b", &"test_unseen_c"]
const UNBUILT: StringName = &"test_unbuilt"
## Classes with figures of their own, more than one row of the cast demo has room for.
const FIGURES: Array[StringName] = [
	&"test_figure_a", &"test_figure_b", &"test_figure_c", &"test_figure_d", &"test_figure_e"
]
const DRAWER_CODE: String = """
extends ClassDrawer

func _init() -> void:
	for ability: StringName in Content.hero_class(class_id()).abilities:
		add_look(ability, AbilityLook.new())

func class_id() -> StringName:
	return &"%s"
"""
## The caches rolled: so many of so many colonies.
const ROLL_SEEDS: int = 40
const ROLL_CACHES: int = 25
## The eight classes with a figure to come, by id: the role, the skill and its level, the area it
## has a knack for, its artifact, that one's picture, and the gold and the resource it asks for.
const EIGHT: Dictionary[StringName, Array] = {
	&"shellback":
	[
		HeroClassDef.Role.TANK,
		&"strongarm",
		3,
		&"mossy_hollow",
		"Shellback's Old Shell",
		&"shellbacks_old_shell",
		500,
		&"glowcaps",
		40
	],
	&"charmer":
	[
		HeroClassDef.Role.TANK,
		&"strongarm",
		3,
		&"ember_deep",
		"Charmer's Flute",
		&"charmers_flute",
		1400,
		&"embers",
		25
	],
	&"reaper":
	[
		HeroClassDef.Role.DAMAGE,
		&"lockpicker",
		2,
		&"mossy_hollow",
		"Reaper's Hourglass",
		&"reapers_hourglass",
		1000,
		&"old_bones",
		30
	],
	&"enforcer":
	[
		HeroClassDef.Role.DAMAGE,
		&"lockpicker",
		2,
		&"claypits",
		"Enforcer's Puck",
		&"enforcers_puck",
		600,
		&"clay",
		30
	],
	&"lamplighter":
	[
		HeroClassDef.Role.SUPPORT,
		&"trapspotter",
		3,
		&"old_crypt",
		"Lamplighter's Matchbox",
		&"lamplighters_matchbox",
		800,
		&"old_bones",
		30
	],
	&"clockmaker":
	[
		HeroClassDef.Role.SUPPORT,
		&"trapspotter",
		3,
		&"ember_deep",
		"Clockmaker's Key",
		&"clockmakers_key",
		1600,
		&"embers",
		25
	],
	&"druid":
	[
		HeroClassDef.Role.HEALER,
		&"mender",
		3,
		&"old_crypt",
		"Druid's Acorn",
		&"druids_acorn",
		700,
		&"glowcaps",
		40
	],
	&"shepherd":
	[
		HeroClassDef.Role.HEALER,
		&"mender",
		3,
		&"claypits",
		"Shepherd's Bell",
		&"shepherds_bell",
		900,
		&"clay",
		30
	],
}

## The files put under a class's name, held for as long as they are to stand there, and the
## colours put among the game's.
var _files: Array[Resource] = []
var _sheets: Array[String] = []
var _colours: Array[StringName] = []


func after_each() -> void:
	super()
	if _files.is_empty():
		return
	# What was read of them is read again from what the game has.
	for path: String in _sheets:
		PixelSheet._cache.erase(path)
	for named: StringName in _colours:
		Deepglow._by_name.erase(named)
	_sheets.clear()
	_colours.clear()
	_files.clear()
	_forget_pictures()


# --- Helpers -------------------------------------------------------------------


## The pictures are read afresh when one is next asked for.
static func _forget_pictures() -> void:
	UiIcon._loaded = false
	UiIcon._pictures.clear()


## Puts [param file] at [param path], as if the project had it.
func _put_file(path: String, file: Resource) -> void:
	file.take_over_path(path)
	_files.append(file)
	assert_true(ResourceLoader.exists(path), "setup: %s stands there" % path)


## Puts a sheet at [param path] whose parts [param named] are those of the one at [param like], in
## order.
func _put_sheet(path: String, like: String, named: Array[StringName]) -> void:
	var theirs: PixelSheet = PixelSheet.load_sheet(like)
	var made := PixelSheet.new()
	made.category = theirs.category
	made.palette = theirs.palette
	made.size = theirs.size
	made.pivot = theirs.pivot
	for i: int in named.size():
		var part: StringName = StringName(theirs.part_names[i])
		made.part_names.append(String(named[i]))
		made._parts[named[i]] = theirs.part(part)
		made._part_pivots[named[i]] = theirs.part_pivot(part)
		made._eyes[named[i]] = theirs.eyes(part)
	_put_file(path, ImageTexture.create_from_image((load(like) as Texture2D).get_image()))
	PixelSheet._cache[path] = made
	_sheets.append(path)


## Puts a sheet of a figure, and its three colours, under the name of class [param class_id]:
## the Knight's.
func _put_figure(class_id: StringName) -> void:
	var parts: Array[StringName] = []
	for part: String in PixelSheet.load_sheet(FIGURE % KNIGHT).part_names:
		parts.append(StringName(part))
	_put_sheet(FIGURE % class_id, FIGURE % KNIGHT, parts)
	for tone: String in ["", "_hot", "_dim"]:
		var named := StringName(class_id + tone)
		Deepglow._by_name[named] = Deepglow.colour(StringName(KNIGHT + tone))
		_colours.append(named)


## Puts a drawer that takes its four abilities, and a picture for each, under the name of class
## [param class_id].
func _put_files(class_id: StringName) -> void:
	var drawer := GDScript.new()
	drawer.source_code = DRAWER_CODE % class_id
	assert_eq(drawer.reload(), OK, "setup: the drawer compiles")
	_put_file(DRAWER % class_id, drawer)
	_put_sheet(PICTURES % class_id, PICTURES % KNIGHT, Content.hero_class(class_id).abilities)


## Class [param class_id], [param named], a copy of [param like] that no cache holds.
func _add_unseen(like: StringName, class_id: StringName, named: String) -> HeroClassDef:
	var def: HeroClassDef = add_class_like(like, class_id, named)
	def.artifact_chance = 0.0
	return def


## Class [param class_id], [param named], a copy of [param like] with no abilities, that no cache
## holds.
func _add_unbuilt(like: StringName, class_id: StringName, named: String) -> HeroClassDef:
	var def: HeroClassDef = _add_unseen(like, class_id, named)
	for ability_id: StringName in def.abilities:
		_put_content(Content.Kind.ABILITIES, ability_id, null)
	def.abilities = []
	return def


## What the Camp shows of its heroes in [param room] and what it counts them by, with the hero of
## [constant FOUND] at camp.
func _camp_tells(room: Vector2i) -> Array:
	var main: Main = await _heroes_on(room, [FOUND])
	var told: Array = [main.simulation.roster.still_hidden(), CampRank.most()]
	for label: Label in _shown_labels(main.hud.shop):
		told.append([label.text, label.get_global_rect()])
	for row: RosterRow in main.hud.shop.heroes.rows:
		for card: RosterCard in [row.going] + row.beside:
			told.append([card.class_id, card.get_global_rect()])
	main.free()
	return told


## Fighter [param id] of [param main] uses [param ability] on [param target] and strikes it, told
## to the world, and a frame of what then shows.
func _tell_use(main: Main, id: int, ability: StringName, target: int) -> void:
	for kind: SimEvent.Kind in [SimEvent.Kind.ABILITY_USED, SimEvent.Kind.HIT]:
		var event := SimEvent.new(kind, main.simulation.tick, id, target, 5)
		event.ability_id = ability
		main.simulation._events.append(event)
	_frame(main, 0, STEP, [&"effects"])


# --- R2 ------------------------------------------------------------------------


func test_r2_a_class_no_cache_holds_is_not_in_play() -> void:
	keep_classes(Party.STARTING_CLASSES)
	add_class_like(ROGUE, FOUND, "Found")
	assert_eq(classes_in_play().size(), 5, "setup: the four and the one to find")
	var before: Array[Array] = []
	for room: Vector2i in ROOMS:
		before.append(await _camp_tells(room))
	for class_id: StringName in UNSEEN:
		var def: HeroClassDef = _add_unseen(ROGUE, class_id, "Unseen")
		assert_eq(def.validate(), PackedStringArray(), "%s may stand in the data" % class_id)
		assert_false(def.in_play(), "%s is not in play" % class_id)
	assert_eq(classes_in_play().size(), 5, "the five are, still")
	assert_true(Content.hero_class(KNIGHT).in_play(), "one a new game starts with is")
	for i: int in ROOMS.size():
		assert_eq(await _camp_tells(ROOMS[i]), before[i], "the Camp in %s, as before" % ROOMS[i])

	var found: Dictionary[StringName, int] = {}
	for seed_value: int in range(1, ROLL_SEEDS + 1):
		var sim := Simulation.new(seed_value)
		for cache: int in ROLL_CACHES:
			sim.expedition.side_path = cache
			ArtifactFinds.on_cache(sim.expedition, 1)
			var told: Array[SimEvent] = sim.expedition.drain_events()
			for event: SimEvent in _of_kind(told, SimEvent.Kind.ARTIFACT_FOUND):
				var class_id: StringName = Content.hero_class_ids()[event.target_id]
				found[class_id] = found.get(class_id, 0) + 1
			sim.party.artifacts.clear()
	assert_eq(found.keys(), [FOUND], "%d caches held: %s" % [ROLL_SEEDS * ROLL_CACHES, found])
	var full := Simulation.new(1)
	full.party.artifacts.append(FOUND)
	for class_id: StringName in UNSEEN:
		assert_false(full.roster.is_hidden(class_id), "%s is not out there" % class_id)
	assert_eq(full.roster.still_hidden(), 0, "nobody is left to find")
	assert_eq(ArtifactFinds._candidates(full.party), [] as Array[StringName], "nor rolled for")

	# A test, a tool or a scene may still put one in the party: it fights and is drawn.
	var played := Simulation.new(1)
	var hero: Hero = stand_in(played.party, UNSEEN[0])
	var main: Main = _main_of(played)
	main.save_store = null  # it would save again once the class is gone from the data
	hero = main.simulation.party.hero(hero.id)
	assert_eq(hero.class_id, UNSEEN[0], "it is in the party")
	assert_not_null(_into_fight(main), "setup: a fight")
	var blows: Array[int] = [0]
	main.world.sim_event.connect(
		func(event: SimEvent) -> void:
			blows[0] += 1 if event.kind == SimEvent.Kind.HIT and event.source_id == hero.id else 0
	)
	assert_true(_until(main, func() -> bool: return blows[0] > 0, LIMIT_TICKS_90_S), "it strikes")
	var figure: CharacterSprite = main.world.character(hero.id)
	assert_not_null(figure, "it is drawn")
	if figure != null:
		assert_eq(figure._sheet, PixelSheet.load_sheet(FIGURE % ROGUE), "as the one it looks like")


# --- R3 ------------------------------------------------------------------------


func test_r3_an_unfinished_class_stands_in_the_data() -> void:
	var def: HeroClassDef = _add_unbuilt(KNIGHT, UNBUILT, "Unbuilt")
	assert_false(def.is_finished(), "with no abilities it is not finished")
	assert_false(def.in_play(), "nor in play")
	assert_eq(def.validate(), PackedStringArray(), "and may stand in the data")
	assert_does_not_have(finished_classes(), UNBUILT, "nor among the finished")
	def.artifact_chance = 0.12
	assert_true(def.in_play(), "a cache may hold it now")
	assert_true(_told_of(def.validate(), "abilities"), "which is a problem: %s" % [def.validate()])
	var starter: HeroClassDef = Content.hero_class(KNIGHT).duplicate() as HeroClassDef
	assert_true(starter.is_finished(), "the Knight is finished")
	starter.abilities = []
	assert_true(_told_of(starter.validate(), "abilities"), "one a new game starts with, too")

	# With its four it is held to everything; finished, it may wait to be brought into play.
	var whole: HeroClassDef = add_class_like(KNIGHT, BARE, "Bare")
	assert_true(whole.is_finished() and whole.in_play(), "with four and a chance, both")
	whole.artifact_chance = 0.0
	assert_true(whole.is_finished() and not whole.in_play(), "with none, finished alone")
	assert_eq(whole.validate(), PackedStringArray(), "which is no problem")
	for chance: float in [-0.1, 1.01]:
		whole.artifact_chance = chance
		assert_true(_told_of(whole.validate(), "artifact_chance"), "a chance of %s is" % chance)
	whole.artifact_chance = 0.12

	for class_id: StringName in Content.hero_class_ids():
		var held: HeroClassDef = Content.hero_class(class_id)
		if class_id != UNBUILT:
			assert_eq(held.validate(), PackedStringArray(), "%s is usable" % class_id)
			assert_true(
				held.is_finished() or not held.in_play(), "%s waits for its four" % class_id
			)
		var figure: CharacterSprite = CharacterSprite.for_hero(class_id)
		assert_not_null(figure, "%s has a figure" % class_id)
		if figure != null:
			add_child_autofree(figure)
			var before: Transform2D = rig_of(figure).transform
			figure.play_attack(0.3, false)
			advance_for(figure, 0.2)
			assert_ne(rig_of(figure).transform, before, "%s: and it moves" % class_id)


## Whether a line of [param problems] is of [param field].
static func _told_of(problems: PackedStringArray, field: String) -> bool:
	for problem: String in problems:
		if problem.begins_with(field + ":"):
			return true
	return false


# --- R4 ------------------------------------------------------------------------


func test_r4_the_eight_stand_in_the_data() -> void:
	for class_id: StringName in EIGHT:
		var def: HeroClassDef = Content.hero_class(class_id)
		assert_not_null(def, "%s stands in the data" % class_id)
		if def == null:
			continue
		assert_eq(
			[
				def.role,
				def.natural_skill(),
				def.skill_level(),
				def.knack,
				def.artifact_name,
				def.artifact_picture,
				def.recruit_gold,
				def.recruit_resource,
				def.recruit_resource_count
			],
			EIGHT[class_id],
			"%s: role, skill, area, artifact and price" % class_id
		)
		assert_eq(def.display_name.to_lower(), String(class_id), "%s: its name" % class_id)
		assert_eq(def.validate(), PackedStringArray(), "%s is usable" % class_id)
		# Its table says how far it is built: the lane that draws its abilities writes them there.
		var table: ClassTable = ClassTable.of(class_id)
		assert_not_null(table, "%s has a table" % class_id)
		if table == null:
			continue
		var chance: float = table.fields().get("artifact_chance", 0.0)
		assert_eq(def.is_finished(), not table.abilities().is_empty(), "%s: finished" % class_id)
		assert_eq(def.in_play(), chance > 0.0, "%s: in play" % class_id)
