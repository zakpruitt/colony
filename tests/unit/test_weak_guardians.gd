extends ColonyTest
## The guardians a test lowers are back before anything after the test runs: the next test's
## before_each sees the data's own numbers.

## The Slime King's health and damage as the data has them.
const KING := Vector2i(16_500, 42)

## The Slime King's numbers as each before_each saw them, in order.
var _seen: Array[Vector2i] = []


func before_each() -> void:
	super()
	var king: MonsterDef = Content.monster(&"slime_king")
	_seen.append(Vector2i(king.max_health, king.damage))


func test_a_lowered_guardian_is_weak() -> void:
	var first: Vector2i = _seen.back()
	assert_eq(first, KING, "the data's numbers as the test starts")
	WeakGuardians.lower(gut)
	var king: MonsterDef = Content.monster(&"slime_king")
	assert_eq(Vector2i(king.max_health, king.damage), WeakGuardians.WEAK[&"slime_king"], "weak")
	assert_eq(king.fury, 0.0, "and calm")
	assert_eq(
		Content.monster(&"deep_maw").max_health, WeakGuardians.WEAK[&"deep_maw"].x, "all four"
	)


func test_b_the_next_test_starts_with_the_data_numbers() -> void:
	assert_eq(_seen.size(), 2, "setup: the test before ran first")
	var next: Vector2i = _seen.back()
	assert_eq(next, KING, "before_each saw the data's numbers again")
	var maw: MonsterDef = Content.monster(&"deep_maw")
	assert_eq(Vector2i(maw.max_health, maw.damage), Vector2i(400_000, 210), "every guardian")
	assert_gt(maw.fury, 0.0, "and its fury")


func test_c_a_before_all_puts_them_back_itself() -> void:
	WeakGuardians.lower(gut)
	WeakGuardians.restore()
	var king: MonsterDef = Content.monster(&"slime_king")
	assert_eq(Vector2i(king.max_health, king.damage), KING, "restored at once")
