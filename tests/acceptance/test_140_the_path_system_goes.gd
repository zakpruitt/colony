extends ColonyTest
## Spec 140: the path system goes. No script names it, a save is version 13 with no path XP, and a
## save of any other version is refused.

## The names of the path system, each read as a whole word.
const GONE_NAMES: Array[String] = [
	"TalentTreeDef",
	"SkillPathDef",
	"PathRanks",
	"PathTraining",
	"PATH_RANKED",
	"talent_tree",
	"TalentTreeView",
	"TalentNode",
	"PathBanner",
	"RankBar",
	"RankStanding",
	"RankTag",
	"PathColours",
	"NextStrip",
	"WordTint",
	"HeroTalentsTab",
]
## The scripts of the path system, which no longer exist.
const GONE_FILES: Array[String] = [
	"res://sim/defs/talent_tree_def.gd",
	"res://sim/defs/skill_path_def.gd",
	"res://sim/party/path_ranks.gd",
	"res://sim/expedition/path_training.gd",
	"res://game/ui/windows/talent_tree_view.gd",
	"res://game/ui/windows/talent_node.gd",
	"res://game/ui/windows/path_banner.gd",
	"res://game/ui/windows/rank_bar.gd",
	"res://game/ui/windows/rank_standing.gd",
	"res://game/ui/windows/rank_tag.gd",
	"res://game/ui/windows/path_colours.gd",
	"res://game/ui/windows/next_strip.gd",
	"res://game/ui/windows/word_tint.gd",
	"res://game/ui/windows/hero_talents_tab.gd",
]
## Words that speak of the path system, in a comment or a string: "path" beside a word of
## talents, classes, skills, ranks or tiers, never a stage's course or a file's path.
const PATH_WORDS: String = (
	"(?i)\\bpath (ranks?|xp|trees?|tiers?|banners?|colou?rs?)\\b"
	+ "|\\b(skill|talent|class's|hero's|starters') paths?\\b"
	+ "|\\b(three|each|other|first) paths?\\b"
	+ "|\\bclass(?!'s)\\b[^.]{0,15}\\bpaths?\\b"
	+ "|\\bpaths? (of|in) (its|the|a) (class|tree)\\b"
	+ "|\\bcapstone"
)
## The folders whose scripts are read.
const READ_DIRS: Array[String] = ["res://sim", "res://game", "res://tools"]
## What the refused saves hold that a new game does not.
const SAVED_GOLD: int = 777
const SAVED_TICKS: int = 50


func test_r2_no_path_code() -> void:
	var pattern := RegEx.create_from_string("\\b(%s)\\b" % "|".join(PackedStringArray(GONE_NAMES)))
	# A hero's path XP was read as `<hero>.ranks.<method>`.
	var member := RegEx.create_from_string("\\.ranks\\b")
	var words := RegEx.create_from_string(PATH_WORDS)
	_check_words(words)
	var found: Array[String] = []
	var read: int = 0
	for path: String in _scripts():
		read += 1
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			var hit: RegExMatch = pattern.search(lines[i])
			if hit != null:
				found.append("%s:%d names %s" % [path, i + 1, hit.get_string()])
			if member.search(lines[i]) != null:
				found.append("%s:%d reads a hero's ranks" % [path, i + 1])
			var said: RegExMatch = words.search(lines[i])
			if said != null and not path.get_file().begins_with("test_140"):
				found.append('%s:%d says "%s"' % [path, i + 1, said.get_string()])
	assert_gt(read, 100, "the scripts were read")
	assert_eq(found, [] as Array[String], "no script names the path system")
	for path: String in GONE_FILES:
		assert_false(FileAccess.file_exists(path), "%s is gone" % path)
	assert_false(DirAccess.dir_exists_absolute("res://data/talents"), "data/talents is gone")
	assert_false(Content.Kind.keys().has("TALENTS"), "Content has no talents kind")
	for row: Dictionary in Content.KINDS:
		var folder: String = row["folder"]
		assert_ne(folder, "talents", "no kind reads a talents folder")
	var methods: Array[String] = []
	for method: Dictionary in (Content as Script).get_script_method_list():
		methods.append(method["name"])
	assert_true(methods.has("ability"), "the method list was read")
	assert_false(methods.has("talent_tree"), "Content.talent_tree() is gone")
	assert_false(SimEvent.Kind.keys().has("PATH_RANKED"), "no PATH_RANKED event")
	var hero := Hero.new(1, Content.hero_class(&"knight"))
	var members: Array[String] = []
	for property: Dictionary in hero.get_property_list():
		members.append(property["name"])
	assert_true(members.has("talents_changed"), "the member list was read")
	assert_false(members.has("ranks"), "Hero.ranks is gone")


func test_r3_a_save_is_version_13() -> void:
	assert_eq(Simulation.SAVE_VERSION, 13, "the save's version")
	var sim := Simulation.new(5)
	var grown: Hero = sim.party.heroes[0]
	raise(grown, 12)
	_spend_talents(grown)
	assert_true(grown.paragon.spend(TrainingDef.Stat.POWER) > 0 or grown.paragon.points() == 0)
	var saved: Dictionary = _through_json(sim.to_save())
	var version: float = saved["version"]
	assert_eq(version, 13.0, "a new game's save is version 13")
	for field: String in ["heroes", "bench"]:
		for hero: Variant in saved.get(field, []) as Array:
			assert_false((hero as Dictionary).has("paths"), "a saved hero has no paths field")
	assert_false((saved["heroes"][0]["talents"] as Array).is_empty(), "the grown hero's nodes")
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "it loads")
	var loaded: Simulation = Simulation.from_save(saved)
	assert_not_null(loaded, "the save loads")
	if loaded == null:
		return
	var again: Simulation = Simulation.from_save(_through_json(loaded.to_save()))
	assert_not_null(again, "and loads again")
	if again == null:
		return
	assert_eq(_through_json(again.to_save()), saved, "the same save after a round trip")
	assert_eq(again.state_hash(), loaded.state_hash(), "the same state hash after a round trip")
	assert_eq(loaded.party.heroes[0].talents(), grown.talents(), "the nodes came back")


func test_r3_an_older_save_is_refused() -> void:
	# Gold, time and a seed no new game has, so a loaded file shows.
	var played := Simulation.new(3)
	played.party.gold = SAVED_GOLD
	for i: int in SAVED_TICKS:
		played.step()
	var good: Dictionary = _through_json(played.to_save())
	assert_not_null(Simulation.from_save(good), "the version 13 save loads")
	var loaded: Main = _main_on(good)
	assert_eq(loaded.simulation.party.gold, SAVED_GOLD, "a Main loads the version 13 save")
	assert_eq(loaded.simulation.tick, SAVED_TICKS, "at its time")
	loaded.free()
	_delete_saved_files()
	for version: int in [0, 1, 9, 12, 14]:
		var data: Dictionary = good.duplicate(true)
		data["version"] = version
		_check_refused(data, "version %d" % version, ["version", str(version)])
	var with_paths: Dictionary = good.duplicate(true)
	(with_paths["heroes"][0] as Dictionary)["paths"] = [0, 0, 0]
	_check_refused(with_paths, "a version 13 save with paths", ["paths"])


## Checks [param data] is refused with a problem naming every word of [param named], and that a
## [Main] given it as its save starts a new game and keeps the file.
func _check_refused(data: Dictionary, what: String, named: Array) -> void:
	assert_null(Simulation.from_save(data), "%s is refused" % what)
	var naming: bool = false
	for problem: String in Simulation.save_problems(data):
		var all: bool = true
		for word: Variant in named:
			all = all and problem.contains(word as String)
		naming = naming or all
	assert_true(naming, "%s: a problem names it: %s" % [what, Simulation.save_problems(data)])
	var path: String = save_path()
	var text: String = JSON.stringify(data)
	var main: Main = _main_on(data)
	assert_eq(main.simulation.tick, 0, "%s: a new game starts" % what)
	assert_eq(main.simulation.party.gold, 0, "%s: with no gold" % what)
	var seed_value: int = main.simulation.to_save()["seed"]
	assert_eq(seed_value, Main.SIMULATION_SEED, "%s: from a new game's seed" % what)
	assert_eq(FileAccess.get_file_as_string(path), text, "%s: the file is kept" % what)
	main.save_now()
	var kept: String = FileAccess.get_file_as_string(main.save_store.backup_path())
	assert_eq(kept, text, "%s: kept as the backup once the new game saves" % what)
	main.free()
	_delete_saved_files()


## Checks [param words] finds lines like those the path system left, and passes over a course
## and a file's path.
func _check_words(words: RegEx) -> void:
	for line: String in [
		"# The class and its path once one is chosen, then the statuses.",
		'help="spend talent points (the first path, then the others)"',
		"## The starters' path trees, measured on dev.",
		'## "capstone_at", always null.',
		"## A hero's path XP in each of its three paths.",
	]:
		assert_not_null(words.search(line), "the word scan finds: %s" % line)
	for line: String in [
		"## Exploring a side path, its gate's path.",
		"## Like [SaveStore] it takes its path when created.",
		"# A path from the base passes, and so does a game class's default path.",
		"## The distance along the stage's path to the next room.",
	]:
		assert_null(words.search(line), "the word scan passes over: %s" % line)


## A [Main] in the tree whose save file holds [param data].
func _main_on(data: Dictionary) -> Main:
	var path: String = save_path()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var main: Main = make_main()
	main.save_store = SaveStore.new(path)
	add_child(main)
	return main


## Every script under [constant READ_DIRS]: GDScript and Python.
func _scripts() -> Array[String]:
	var found: Array[String] = []
	var dirs: Array[String] = READ_DIRS.duplicate()
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			if not sub.begins_with("."):
				dirs.append(dir.path_join(sub))
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() in ["gd", "py"]:
				found.append(dir.path_join(file))
	return found
