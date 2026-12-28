extends ColonyTest
## The guardians a test lowers are back before anything after the test runs: the next test's
## before_each sees the data's own numbers.

## The Slime King's numbers as each before_each saw them, in order.
var _seen: Array[Vector2i] = []


func before_each() -> void:
	super()
	_seen.append(_numbers_of(Content.monster(&"slime_king")))


## A monster's health and damage.
static func _numbers_of(def: MonsterDef) -> Vector2i:
	return Vector2i(def.max_health, def.damage)


## Guardian [param id] as its file has it, whatever was done to the one the game shares.
static func _in_the_data(id: StringName) -> MonsterDef:
	var path: String = Content.monster(id).resource_path
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MonsterDef


func test_a_lowered_guardian_is_weak() -> void:
	var first: Vector2i = _seen.back()
	assert_eq(first, _numbers_of(_in_the_data(&"slime_king")), "the data's as the test starts")
	WeakGuardians.lower(gut)
	var king: MonsterDef = Content.monster(&"slime_king")
	assert_eq(_numbers_of(king), WeakGuardians.WEAK[&"slime_king"], "weak")
	assert_ne(_numbers_of(king), first, "which it was not")
	assert_eq(king.fury, 0.0, "and calm")
	assert_eq(
		Content.monster(&"deep_maw").max_health, WeakGuardians.WEAK[&"deep_maw"].x, "all four"
	)


func test_b_the_next_test_starts_with_the_data_numbers() -> void:
	assert_eq(_seen.size(), 2, "setup: the test before ran first")
	var next: Vector2i = _seen.back()
	assert_eq(next, _seen[0], "before_each saw the data's numbers again")
	for id: StringName in WeakGuardians.WEAK:
		var def: MonsterDef = Content.monster(id)
		assert_eq(_numbers_of(def), _numbers_of(_in_the_data(id)), "%s is itself again" % id)
		assert_gt(def.fury, 0.0, "%s: and its fury" % id)


func test_c_a_before_all_puts_them_back_itself() -> void:
	WeakGuardians.lower(gut)
	WeakGuardians.restore()
	assert_eq(_numbers_of(Content.monster(&"slime_king")), _seen[0], "restored at once")
