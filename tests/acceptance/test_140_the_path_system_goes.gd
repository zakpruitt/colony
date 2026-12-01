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
## The folders whose scripts are read.
const READ_DIRS: Array[String] = ["res://sim", "res://game", "res://tools"]


func test_r2_no_path_code() -> void:
	var pattern := RegEx.create_from_string("\\b(%s)\\b" % "|".join(PackedStringArray(GONE_NAMES)))
	# A hero's path XP was read as `<hero>.ranks.<method>`.
	var member := RegEx.create_from_string("\\.ranks\\b")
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
	assert_true(grown.spend_paragon(TrainingDef.Stat.POWER) or grown.paragon_points() == 0)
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
	var good: Dictionary = _through_json(Simulation.new(3).to_save())
	assert_not_null(Simulation.from_save(good), "the version 13 save loads")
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
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var main: Main = make_main()
	main.save_store = SaveStore.new(path)
	add_child(main)
	assert_eq(main.simulation.tick, 0, "%s: a new game starts" % what)
	assert_eq(main.simulation.party.gold, 0, "%s: with no gold" % what)
	assert_eq(FileAccess.get_file_as_string(path), text, "%s: the file is kept" % what)
	main.save_now()
	var kept: String = FileAccess.get_file_as_string(main.save_store.backup_path())
	assert_eq(kept, text, "%s: kept as the backup once the new game saves" % what)
	main.free()
	_delete_saved_files()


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
