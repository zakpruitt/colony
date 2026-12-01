extends ColonyTest
## Spec 141: the summon system goes. No script under sim/, game/ or tools/ says summon, the
## ability effects keep their kinds and numbers without it, and the data holds no summon. R1 is
## the unedited suite; R4 is Zak's reading of the docs.

## The folders whose files are read, whole.
const READ_DIRS: Array[String] = ["res://sim", "res://game", "res://tools"]
## The scripts of the summon system, which no longer exist, with their uids.
const GONE_FILES: Array[String] = [
	"res://sim/defs/summon_def.gd",
	"res://sim/defs/summon_def.gd.uid",
	"res://sim/combat/battle_summons.gd",
	"res://sim/combat/battle_summons.gd.uid",
	"res://game/world/summon_sprites.gd",
	"res://game/world/summon_sprites.gd.uid",
]
## The kinds of file read, scripts, scenes, shaders and data alike.
const READ_EXTENSIONS: Array[String] = [
	"gd", "tres", "py", "tscn", "gdshader", "gdshaderinc", "json", "cfg", "md", "txt"
]
## Every kind of effect there is, by the number an ability file stores.
const KINDS: Dictionary[String, int] = {
	"DAMAGE": 0,
	"HEAL": 1,
	"PUSH": 2,
	"REVIVE": 3,
	"STATUS": 4,
}
## The word, in any form: summon, summons, summoned, summoner, SUMMON_ENDED, SummonSprites.
const WORD: String = "(?i)summon"


func test_r2_no_summon_code() -> void:
	var word := RegEx.create_from_string(WORD)
	_check_word(word)
	var files: Dictionary[String, String] = {}
	for folder: String in READ_DIRS:
		_files_in(folder, files)
	assert_gt(files.size(), 100, "the files were read")
	var kinds: Dictionary[String, bool] = {}
	for path: String in files:
		kinds[path.get_extension()] = true
	for kind: String in ["gd", "tscn", "gdshader", "py"]:
		assert_true(kinds.has(kind), "the .%s files were read" % kind)
	var found: Array[String] = []
	for path: String in files:
		var text: String = files[path]
		var hit: RegExMatch = word.search(text)
		if hit != null:
			var line: int = text.substr(0, hit.get_start()).count("\n") + 1
			found.append("%s:%d says %s" % [path, line, hit.get_string()])
	assert_eq(found, [] as Array[String], "\n".join(found))
	var does: Dictionary = {}
	for key: String in AbilityEffect.Does.keys():
		does[key] = AbilityEffect.Does[key]
	assert_eq(does, KINDS as Dictionary, "the kinds of effect, each with its number as before")
	for path: String in GONE_FILES:
		assert_false(FileAccess.file_exists(path), "%s is gone" % path)
	var sheets: String = "res://assets/sprites/summons"
	assert_false(DirAccess.dir_exists_absolute(sheets), "the placeholder's folder is gone")


func test_r3_the_data_holds_no_summon() -> void:
	var read: int = 0
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		var effects: Array[AbilityEffect] = ability.effects.duplicate()
		for augment: AugmentDef in ability.augments:
			effects.append_array(augment.adds)
		for effect: AbilityEffect in effects:
			read += 1
			assert_has(KINDS.values(), int(effect.does), "%s: an effect of a kind that exists" % id)
	assert_gt(read, 20, "the abilities' effects were read")
	# A field an effect does not have is one an ability file cannot name.
	var fields: Array[String] = []
	for property: Dictionary in AbilityEffect.new().get_property_list():
		fields.append(property["name"])
	assert_true(fields.has("revive_share"), "the field list was read")
	for gone: String in ["summon", "count", "summon_cap"]:
		assert_false(fields.has(gone), "an effect has no %s field" % gone)
	var texts: Dictionary[String, String] = {}
	_texts_in("res://data", texts)
	var problems: Array[String] = []
	var word := RegEx.create_from_string(WORD)
	for path: String in texts:
		if word.search(texts[path]) != null:
			problems.append("%s names a summon" % path)
		if path.get_extension() != "tres":
			continue
		var def: ContentDef = load(path) as ContentDef
		if def == null:
			continue
		for problem: String in def.validate():
			problems.append("%s: %s" % [path, problem])
	assert_gt(texts.size(), 50, "the data was read")
	assert_eq(problems, [] as Array[String], "\n".join(problems))


## Every file of [constant READ_EXTENSIONS] under [param folder] and the folders in it, its text by
## its path, into [param into].
static func _files_in(folder: String, into: Dictionary[String, String]) -> void:
	for child: String in DirAccess.get_directories_at(folder):
		_files_in(folder.path_join(child), into)
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in READ_EXTENSIONS:
			into[folder.path_join(file)] = FileAccess.get_file_as_string(folder.path_join(file))


## Checks [param word] finds lines like those the summon system had, and passes over others.
func _check_word(word: RegEx) -> void:
	for line: String in [
		"\t\tSimEvent.Kind.SUMMON_ENDED:",
		"## The summoner's id for a summon; -1 for a hero or a monster.",
		"var summons: SummonSprites",
		"\tif target.is_summon():",
	]:
		assert_not_null(word.search(line), "the word scan finds: %s" % line)
	for line: String in [
		'\treturn "Healing %s" % name',
		"## The sum on its line, under the moon.",
		'var summary: String = "Sum: on"',
	]:
		assert_null(word.search(line), "the word scan passes over: %s" % line)
