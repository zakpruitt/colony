extends ColonyTest
## Unit tests of AbilityTree's read-only questions about one node: its id, its ability and
## augment, whether an ability is known, what a closed node still needs, and the levels that pay.

const FIRST: StringName = FourAbilityClass.FIRST
const SECOND: StringName = FourAbilityClass.SECOND


func after_each() -> void:
	FourAbilityClass.take_out()
	super()


func after_all() -> void:
	FourAbilityClass.take_out()
	super()


func test_a_node_id_and_its_parts() -> void:
	FourAbilityClass.put()
	var id: StringName = AbilityTree.node_of(SECOND, &"b")
	assert_eq(id, &"test_bolt.b", "ability, a dot, augment")
	assert_eq(AbilityTree.ability_of(id), SECOND, "an augment's ability")
	assert_eq(AbilityTree.ability_of(SECOND), SECOND, "an ability is its own")
	var augment: AugmentDef = AbilityTree.augment_of(id)
	assert_not_null(augment, "the augment found")
	if augment != null:
		assert_eq(augment.id, &"b", "its id")
		assert_eq(augment.needs, &"a", "the one of the class")
	assert_null(AbilityTree.augment_of(SECOND), "an ability is no augment")
	assert_null(AbilityTree.augment_of(&"test_bolt.z"), "no such augment")
	assert_null(AbilityTree.augment_of(&"nothing.a"), "no such ability")


func test_known_abilities() -> void:
	var def: HeroClassDef = FourAbilityClass.put()
	var none: Array[StringName] = []
	assert_true(AbilityTree.is_known(def, none, FIRST), "the first from the start")
	assert_false(AbilityTree.is_known(def, none, SECOND), "the second not yet")
	assert_true(AbilityTree.is_known(def, [SECOND] as Array[StringName], SECOND), "once taken")
	assert_false(AbilityTree.is_known(def, [&"other"] as Array[StringName], &"other"), "not its")


func test_what_a_closed_node_still_needs() -> void:
	var def: HeroClassDef = FourAbilityClass.put()
	var none: Array[StringName] = []
	var b: StringName = AbilityTree.node_of(SECOND, &"b")
	var a: StringName = AbilityTree.node_of(SECOND, &"a")
	assert_eq(AbilityTree.still_needs(def, none, b), [SECOND, a], "its ability, then its need")
	assert_eq(AbilityTree.still_needs(def, none, a), [SECOND], "its ability alone")
	assert_eq(
		AbilityTree.still_needs(def, [SECOND] as Array[StringName], b), [a], "then its need alone"
	)
	assert_eq(AbilityTree.still_needs(def, [SECOND, a] as Array[StringName], b), [], "open")
	assert_eq(AbilityTree.still_needs(def, [SECOND, a, b] as Array[StringName], b), [], "taken")
	assert_eq(AbilityTree.still_needs(def, none, SECOND), [], "an ability needs nothing")
	var first_b: StringName = AbilityTree.node_of(FIRST, &"b")
	assert_eq(
		AbilityTree.still_needs(def, none, first_b),
		[AbilityTree.node_of(FIRST, &"a")],
		"the first ability is known"
	)
	# Whatever needs nothing is open, and whatever is open needs nothing.
	for node: StringName in AbilityTree.nodes(def):
		var open: bool = AbilityTree.open(def, none).has(node)
		assert_eq(AbilityTree.still_needs(def, none, node).is_empty(), open, "%s" % node)


func test_the_levels_that_pay() -> void:
	var last: int = AbilityTree.last_paying_level()
	assert_eq(last, 24, "the 23rd node is paid at 24")
	assert_eq(AbilityTree.points_at(last), 23, "every point")
	assert_eq(AbilityTree.points_at(last - 1), 22, "one short before it")
	for level: int in range(1, last):
		var next: int = AbilityTree.next_paying_level(level)
		assert_eq(next, level + 1, "the next level pays, from %d" % level)
		assert_gt(AbilityTree.points_at(next), AbilityTree.points_at(level), "it pays")
