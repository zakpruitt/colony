extends ColonyTest
## Acceptance tests for specs/331-content-checks-that-catch/spec.md: each definition here is a
## sound one of the game's with one mistake in it.

const AREA: StringName = &"mossy_hollow"
const MONSTER: StringName = &"goblin"
const HERO_CLASS: StringName = &"knight"

# --- Helpers -------------------------------------------------------------------


## [param sound]'s problems with [param field] set to [param value]; the game's own definition is
## left as it was, and has none.
func _problems_with(sound: ContentDef, field: String, value: Variant) -> PackedStringArray:
	assert_eq(sound.validate(), PackedStringArray(), "%s is sound" % sound.key())
	var changed: ContentDef = sound.duplicate() as ContentDef
	changed.set(field, value)
	var took: bool = changed.get(field) == value
	assert_true(took, "%s took %s" % [field, value])
	return changed.validate()


## [param field] at [param value] is refused, by a line that names the file's id and the field.
func _assert_refused(sound: ContentDef, field: String, value: Variant) -> void:
	var problems: PackedStringArray = _problems_with(sound, field, value)
	var named: bool = false
	for problem: String in problems:
		if problem.contains(String(sound.key())) and problem.contains(field):
			named = true
	assert_true(named, "%s %s is refused by name: %s" % [field, value, problems])


func _assert_taken(sound: ContentDef, field: String, value: Variant) -> void:
	assert_eq(
		_problems_with(sound, field, value), PackedStringArray(), "%s %s is fine" % [field, value]
	)


## The first request that pays in a material.
func _paying_request() -> RequestDef:
	for id: StringName in Content.request_ids():
		if Content.request(id).material != &"":
			return Content.request(id)
	return null


# --- Requirements --------------------------------------------------------------


func test_r1_an_area_has_someone_on_its_first_stage() -> void:
	var area: AreaDef = Content.area(AREA)
	var late: Array[int] = [2, 2, 2, 3]
	var one: Array[int] = [2, 2, 1, 3]
	_assert_refused(area, "monster_stages", late)
	_assert_taken(area, "monster_stages", one)


func test_r1_a_stage_with_no_monster_beside_it_is_nobody() -> void:
	var beyond: Array[int] = [2, 2, 2, 3, 1]
	_assert_refused(Content.area(AREA), "monster_stages", beyond)


func test_r2_nothing_of_a_monster_is_negative() -> void:
	var monster: MonsterDef = Content.monster(MONSTER)
	for field: String in ["gold_min", "gold_max", "xp", "armor"]:
		_assert_refused(monster, field, -1)
	_assert_refused(monster, "windup", -0.1)
	for field: String in ["gold_min", "xp", "armor"]:
		_assert_taken(monster, field, 0)
	_assert_taken(monster, "windup", 0.0)


func test_r2_nothing_of_a_hero_class_is_negative() -> void:
	var hero_class: HeroClassDef = Content.hero_class(HERO_CLASS)
	var numbers: Array[String] = ["health_per_level", "damage_per_level", "heal_per_level"]
	numbers.append_array(["armor", "heal_power"])
	for field: String in numbers:
		_assert_refused(hero_class, field, -1)
		_assert_taken(hero_class, field, 0)
	_assert_refused(hero_class, "windup", -0.1)
	_assert_taken(hero_class, "windup", 0.0)


func test_r2_a_request_that_names_a_material_asks_for_some() -> void:
	var request: RequestDef = _paying_request()
	_assert_refused(request, "material_count", 0)
	_assert_refused(request, "material_count", -2)
	_assert_taken(request, "material_count", 1)


func test_r3_a_guardian_stands_where_the_goals_look() -> void:
	var area: AreaDef = Content.area(AREA)
	for stage: int in [1, Expedition.GUARDIAN_EVERY - 1, Expedition.GUARDIAN_EVERY + 1]:
		_assert_refused(area, "guardian_stage", stage)
	_assert_taken(area, "guardian_stage", Expedition.GUARDIAN_EVERY)
	_assert_taken(area, "guardian_stage", 2 * Expedition.GUARDIAN_EVERY)


func test_r4_todays_content_passes() -> void:
	var checked: Dictionary[String, int] = {}
	for kind: Dictionary in Content.KINDS:
		var folder: String = kind["folder"]
		var dir: String = Content.DATA_DIR.path_join(folder)
		checked[folder] = 0
		for file: String in ResourceLoader.list_directory(dir):
			if file.get_extension() != "tres":
				continue
			var def: ContentDef = load(dir.path_join(file)) as ContentDef
			assert_eq(def.validate(), PackedStringArray(), "%s/%s validates" % [folder, file])
			checked[folder] += 1
	for folder: String in checked:
		assert_gt(checked[folder], 0, "%s has definitions" % folder)
