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
	ClassDrawers._scripts.erase(FILED)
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


# --- R1 ------------------------------------------------------------------------


func test_r1_a_drawer_and_pictures_are_found_by_id() -> void:
	add_class_like(KNIGHT, FILED, "Filed")
	add_class_like(KNIGHT, BARE, "Bare")
	_put_files(FILED)
	_forget_pictures()
	var main: Main = _main(ROOM_LARGE)
	# The world and the screen stand and no tick has been played: what is not here by now would be
	# read in a fight.
	assert_eq(main.simulation.tick, 0, "setup: nothing has been played")
	assert_true(UiIcon._loaded, "the pictures are read with the screen")
	var drawers: ClassDrawers = main.world.class_drawers
	for class_id: StringName in Content.hero_class_ids():
		var drawn: bool = ResourceLoader.exists(DRAWER % class_id)
		var pictured: bool = ResourceLoader.exists(PICTURES % class_id)
		var drawer: ClassDrawer = drawers.drawer(class_id)
		assert_eq(drawer != null, drawn, "%s: a drawer, if it has the file" % class_id)
		if drawer != null:
			assert_eq(drawer.class_id(), class_id, "%s: the drawer is its own" % class_id)
		assert_eq(
			UiIcon.class_sheet(class_id),
			PICTURES % class_id if pictured else "",
			"%s: its sheet of pictures, if it has the file" % class_id
		)
		for ability: StringName in Content.hero_class(class_id).abilities:
			assert_eq(drawers.takes(ability), drawn, "%s: drawn by its class's" % ability)
			assert_eq(UiIcon._pictures.has(ability), pictured, "%s: its picture is read" % ability)
	for class_id: StringName in finished_classes():
		if class_id != BARE:
			assert_not_null(drawers.drawer(class_id), "%s has a drawer" % class_id)
			assert_ne(UiIcon.class_sheet(class_id), "", "%s has pictures" % class_id)

	# Each fights: the one's use goes to its drawer, the other's is a ring on the floor.
	var party: Party = main.simulation.party
	stand_in(party, FILED)
	stand_in(party, BARE, ROGUE_PLACE)
	var battle: Battle = _into_fight(main)
	assert_not_null(battle, "setup: a fight")
	if battle == null:
		return
	var read: int = UiIcon._pictures.size()
	var foe: int = battle.monsters[0].id
	var rings: Callable = main.effects.ability_effects.rings
	for place: int in [0, ROGUE_PLACE]:
		var hero: Hero = party.heroes[place]
		var before: int = (rings.call() as Array).size()
		_tell_use(main, hero.id, hero.def().abilities[0], foe)
		var more: int = (rings.call() as Array).size() - before
		assert_eq(more, 1 if hero.class_id == BARE else 0, "%s: rings" % hero.class_id)
	assert_eq(UiIcon._pictures.size(), read, "no picture is read in a fight")

	# A slot for a thing with no picture is a plain frame, and an artifact's the one all share.
	var bare: HeroClassDef = Content.hero_class(BARE)
	bare.artifact_picture = &"test_trinket"
	assert_null(UiIcon.new(bare.abilities[0]).picture_rect.texture, "a plain frame")
	var shared: Texture2D = UiIcon.picture(RosterCard.SHARED_ARTIFACT)
	assert_not_null(shared, "setup: there is a shared picture")
	assert_eq(RosterCard.artifact_of(bare), shared, "its artifact's placeholder")


func test_r1_a_moment_for_each_finished_class() -> void:
	add_class_like(KNIGHT, BARE, "Bare")
	_add_unbuilt(KNIGHT, UNBUILT, "Unbuilt")
	var wanted: Array[String] = []
	for class_id: StringName in finished_classes():
		wanted.append("%s_actions" % class_id)
	assert_has(wanted, "%s_actions" % BARE, "setup: the made class is finished")
	var shown: Array[String] = []
	for moment: StringName in Showcase.names():
		if String(moment).ends_with("_actions"):
			shown.append(String(moment))
			var named: String = String(moment).trim_suffix("_actions")
			var def: HeroClassDef = Content.hero_class(StringName(named))
			assert_not_null(def, "%s is a class's" % moment)
			if def != null:
				var says: String = Showcase.caption(moment)
				assert_string_contains(says, def.display_name.to_upper(), "the caption names it")
	assert_eq(shown, wanted, "a moment for each, in the classes' order, and none unbuilt")

	var showcase: Showcase = SHOWCASE.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var moment: StringName = StringName("%s_actions" % BARE)
	showcase.skip_to(moment)
	assert_eq(showcase.moment(), moment, "its moment begins")
	assert_not_null(hero_of(showcase.main.simulation.party, BARE), "with its hero in the party")
	var start: float = showcase.elapsed
	while showcase.moment() == moment and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS:
		showcase.advance(1.0 / 30.0)
	assert_true(showcase.evidence.get(moment, false) as bool, "and its four abilities are seen")


## Every class with a figure of its own stands in the cast demo, a row of them at a time, under its
## name; and the camp preview brings as many no new game starts with as the camp has places for.
func test_r1_the_demo_and_the_preview_take_the_heroes_there_are() -> void:
	for class_id: StringName in FIGURES:
		add_class_like(KNIGHT, class_id, "Figure").looks_like = &""
		_put_figure(class_id)
	var wanted: Array[StringName] = classes_drawn()
	assert_gt(wanted.size(), 8, "setup: more than a row of them")
	var demo: CharacterDemo = DEMO.instantiate() as CharacterDemo
	add_child_autofree(demo)
	demo.set_process(false)
	var stood: Array[StringName] = []
	for cycle: int in wanted.size():
		if stood.size() == wanted.size():
			break
		stood.append_array(_row_of_the_demo(demo))
		demo.advance(CharacterDemo.CYCLE_SECONDS)
	stood.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_eq(stood, wanted, "each stands in it once")

	var preview: Node = PREVIEW.instantiate()
	add_child_autofree(preview)
	preview.set_process(false)
	var at_camp: Array[StringName] = []
	for hero: Hero in (preview.get("main") as Main).simulation.party.bench:
		at_camp.append(hero.class_id)
	var others: Array[StringName] = Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return not Party.STARTING_CLASSES.has(id)
	)
	assert_eq(at_camp, others.slice(0, CampScene.SEATS), "a full camp no new game starts with")


## The classes of the heroes [param demo] shows now, from the left: each whole on the screen, clear
## of the one before it, over its name.
func _row_of_the_demo(demo: CharacterDemo) -> Array[StringName]:
	var row: Array[StringName] = []
	var names: Dictionary[float, String] = {}
	for label: Label in demo.find_children("*", "Label", true, false):
		if not label.is_queued_for_deletion():
			names[label.position.x + label.size.x / 2.0] = label.text
	var last: float = 0.0
	for figure: CharacterSprite in demo.characters():
		var class_id: StringName = HeroLooks.class_drawn_by(figure.look.sheet_path)
		if class_id == &"":
			continue
		row.append(class_id)
		assert_gt(figure.position.x, last, "%s: right of the one before" % class_id)
		assert_lt(figure.position.x, CharacterDemo.SCREEN.x, "%s: on the screen" % class_id)
		last = figure.position.x
		var named: String = names.get(figure.position.x, "")
		assert_eq(named, String(class_id).replace("_", " "), "%s: over its name" % class_id)
	return row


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
	# What it goes without its table has to say: left out and unsaid, it is asked for.
	var unsaid := ClassTable.new()
	assert_true(unsaid.has_ribbon(), "a ribbon, unless its table says it has none")
	for flag: String in ["has_extras", "has_outfits"]:
		assert_true(_told_of(unsaid.problems(whole), "%s: %s" % [BARE, flag]), "%s: asked" % flag)
		assert_false(
			_told_of(unsaid.problems(def), "%s: %s" % [UNBUILT, flag]), "%s: not yet" % flag
		)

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
		var drawn_as: HeroClassDef = Content.hero_class(def.look())
		assert_not_null(drawn_as, "%s is drawn as a class there is" % class_id)
		if drawn_as != null:
			assert_eq(drawn_as.role, def.role, "%s: as one of its role" % class_id)
		# Its table says how far it is built: the lane that draws its abilities writes them there.
		var table: ClassTable = ClassTable.of(class_id)
		assert_not_null(table, "%s has a table" % class_id)
		if table == null:
			continue
		var chance: float = table.fields().get("artifact_chance", 0.0)
		assert_eq(def.is_finished(), not table.abilities().is_empty(), "%s: finished" % class_id)
		assert_eq(def.in_play(), chance > 0.0, "%s: in play" % class_id)
