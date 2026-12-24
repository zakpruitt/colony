extends ColonyTest
## Acceptance tests for specs/124-abilities-with-augments/spec.md, one per requirement.
## The abilities and classes are built here. Where a rule looks an ability up in Content, the
## test puts a duplicate of a real one, given five augments, in its place until the test ends; the
## real ones are abilities no class has now, built for these tests ([StandInAbilities]).

## The class's four abilities, in its order, and a passive.
const FIRST: StringName = &"fireball"
const SECOND: StringName = &"shield_bash"
const THIRD: StringName = &"frost_nova"
const FOURTH: StringName = &"backstab"
const PASSIVE: StringName = &"ambush"
const FOUR: Array[StringName] = [FIRST, SECOND, THIRD, FOURTH]
const STAND_INS: Array[StringName] = [FIRST, SECOND, THIRD, FOURTH, PASSIVE]

## The abilities a test replaced in Content, by id, to put back after it.
var _replaced: Dictionary[StringName, AbilityDef] = {}
## A class a test put into Content, taken out after it.
var _added_class: StringName = &""


func before_all() -> void:
	StandInAbilities.install(STAND_INS)


func after_all() -> void:
	StandInAbilities.remove(STAND_INS)
	super()


func after_each() -> void:
	for id: StringName in _replaced:
		_put_content(Content.Kind.ABILITIES, id, _replaced[id])
	_replaced.clear()
	if _added_class != &"":
		_put_content(Content.Kind.HEROES, _added_class, null)
		_added_class = &""
	super()


# --- Helpers -------------------------------------------------------------------


## A damage effect on the ability's target, or on everyone around it within [param radius].
func _hit(radius: float = 0.0, multiplier: float = 1.0) -> AbilityEffect:
	var effect := AbilityEffect.new()
	effect.lands = AbilityEffect.Lands.AROUND_TARGET if radius > 0.0 else AbilityEffect.Lands.TARGET
	effect.radius = radius
	effect.does = AbilityEffect.Does.DAMAGE
	effect.multiplier = multiplier
	return effect


func _augment(
	id: StringName, needs: StringName = &"", adds: Array[AbilityEffect] = [], widens: float = 0.0
) -> AugmentDef:
	var augment := AugmentDef.new()
	augment.id = id
	augment.display_name = String(id).capitalize()
	augment.description = "Does a little more."
	augment.needs = needs
	augment.adds = adds
	augment.widens = widens
	return augment


## Five sound augments: a, b (needs a), c, d (needs c), e (needs d). Each adds a hit.
func _five() -> Array[AugmentDef]:
	return [
		_augment(&"a", &"", [_hit(0.0, 1.1)]),
		_augment(&"b", &"a", [_hit(0.0, 1.2)]),
		_augment(&"c", &"", [_hit(0.0, 1.3)]),
		_augment(&"d", &"c", [_hit(0.0, 1.4)]),
		_augment(&"e", &"d", [_hit(0.0, 1.5)]),
	]


## An action aimed at the nearest enemy, hitting it and those within 1.5 tiles, then it alone.
func _blast() -> AbilityDef:
	var ability := AbilityDef.new()
	ability.id = &"test_blast"
	ability.display_name = "Test blast"
	ability.description = "Hits the target and those beside it."
	ability.move = &"cast"
	ability.reach = 5.0
	ability.effects = [_hit(1.5), _hit(0.0, 2.0)]
	ability.augments = _five()
	return ability


## A class with [param ids] as its abilities.
func _class(ids: Array[StringName]) -> HeroClassDef:
	var def := HeroClassDef.new()
	def.id = &"test_class"
	def.display_name = "Test class"
	def.role = HeroClassDef.Role.MELEE
	def.max_health = 100
	def.damage = 10
	def.attack_interval = 1.0
	def.windup = 0.3
	def.attack_range = 1.0
	def.move_speed = 2.0
	def.artifact_name = "Test artifact"
	def.artifact_chance = 0.5
	def.recruit_gold = 10
	def.microskills = [&"lockpicker"]  # every class has one skill (spec 310)
	def.microskill_levels = [2]
	def.abilities = ids
	return def


## Puts a duplicate of the real ability [param id], with [method _five] as its augments, in its
## place in Content, and returns it.
func _with_augments(id: StringName) -> AbilityDef:
	var real: AbilityDef = Content.ability(id)
	assert_not_null(real, "%s is an ability" % id)
	if not _replaced.has(id):
		_replaced[id] = real
	var copy: AbilityDef = real.duplicate()
	copy.augments = _five()
	_put_content(Content.Kind.ABILITIES, id, copy)
	return copy


## The class of [constant FOUR], each in Content with five augments.
func _four_class() -> HeroClassDef:
	for id: StringName in FOUR:
		_with_augments(id)
	return _class(FOUR.duplicate())


## True if one of [param problems] holds every one of [param parts].
func _has_problem(problems: PackedStringArray, parts: Array[String]) -> bool:
	for problem: String in problems:
		var all: bool = true
		for part: String in parts:
			all = all and problem.contains(part)
		if all:
			return true
	return false


func _radii(ability: AbilityDef) -> Array[float]:
	var radii: Array[float] = []
	for effect: AbilityEffect in ability.effects:
		radii.append(effect.radius)
	return radii


# --- R1 --------------------------------------------------------------------------


func test_r1_no_class_lists_abilities_and_no_ability_has_augments() -> void:
	# No class has paths now: test_139's R3 checks every class lists four.
	var listed: Array[StringName] = []
	for class_id: StringName in tree_class_ids():
		listed.append_array(Content.hero_class(class_id).abilities)
	assert_gt(Content.ability_ids().size(), 0, "there are abilities")
	for ability_id: StringName in Content.ability_ids():
		if not listed.has(ability_id):
			assert_eq(Content.ability(ability_id).augments.size(), 0, "%s has none" % ability_id)


# --- R2 --------------------------------------------------------------------------


func test_r2_an_augment_tree_that_is_wrong_is_refused() -> void:
	assert_eq(_blast().validate(), PackedStringArray(), "a sound five validates")
	assert_eq(AbilityDef.AUGMENTS, 5)

	var four: AbilityDef = _blast()
	four.augments.remove_at(4)
	assert_true(_has_problem(four.validate(), ["test_blast", "4 augments"]), "four is refused")

	var twice: AbilityDef = _blast()
	twice.augments[4].id = &"a"
	twice.augments[4].needs = &""
	assert_true(_has_problem(twice.validate(), ["test_blast.a", "twice"]), "a shared id")

	var missing: AbilityDef = _blast()
	missing.augments[1].needs = &"nowhere"
	assert_true(_has_problem(missing.validate(), ["test_blast.b", "nowhere"]), "needs none here")

	var itself: AbilityDef = _blast()
	itself.augments[1].needs = &"b"
	assert_true(_has_problem(itself.validate(), ["test_blast.b", "itself"]), "needs itself")

	var looped: AbilityDef = _blast()
	looped.augments[0].needs = &"b"
	assert_true(_has_problem(looped.validate(), ["test_blast.a", "loop"]), "a loop of needs")

	var idle: AbilityDef = _blast()
	idle.augments[2].adds = []
	assert_true(_has_problem(idle.validate(), ["test_blast.c", "changes nothing"]), "does nothing")

	var broken: AbilityDef = _blast()
	broken.augments[3].adds = [_hit(0.0, 0.0)]
	assert_true(
		_has_problem(broken.validate(), ["test_blast.d", "multiplier"]), "an effect that fails"
	)

	var wrong_side: AbilityDef = _blast()
	var heal := AbilityEffect.new()
	heal.lands = AbilityEffect.Lands.TARGET
	heal.does = AbilityEffect.Does.HEAL
	heal.multiplier = 1.0
	wrong_side.augments[4].adds = [heal]
	assert_true(
		_has_problem(wrong_side.validate(), ["test_blast.e", "helps the enemy"]), "wrong side"
	)


# --- R3 --------------------------------------------------------------------------


func test_r3_an_augment_adds_effects_and_widens() -> void:
	var blast: AbilityDef = _blast()
	blast.augments[0].widens = 1.0
	var own: Array[AbilityEffect] = blast.effects.duplicate()
	assert_eq(blast.augment(&"c"), blast.augments[2], "an augment is found by its id")
	assert_null(blast.augment(&"nowhere"), "an id that is not one finds none")

	var taken: AbilityDef = blast.augmented([&"c", &"a"])
	assert_ne(taken, blast, "a new ability")
	assert_eq(taken.id, blast.id)
	assert_eq(taken.reach, blast.reach)
	assert_eq(taken.move, blast.move)
	assert_eq(taken.effects.size(), 4, "two of its own, then one from each")
	assert_eq(taken.effects[1], own[1], "the base's own come first")
	assert_eq(taken.effects[2], blast.augments[0].adds[0], "then a's, standing first")
	assert_eq(taken.effects[3], blast.augments[2].adds[0], "then c's")
	assert_eq(_radii(taken), [2.5, 0.0, 0.0, 0.0] as Array[float], "1.5 widens to 2.5, 0 stays 0")
	assert_eq(taken.effects[0].multiplier, own[0].multiplier, "a widened effect is the same else")

	assert_same(blast.augmented([]), blast, "nothing taken is the ability itself")
	var unknown: AbilityDef = blast.augmented([&"nowhere"])
	assert_eq(unknown.effects, own, "an unknown id changes nothing")
	assert_eq(_radii(unknown), [1.5, 0.0] as Array[float])

	assert_eq(blast.effects, own, "the stored ability keeps its own effects")
	assert_eq(_radii(blast), [1.5, 0.0] as Array[float], "and its own radii")
	var again: AbilityDef = blast.augmented([&"c", &"a"])
	assert_eq(_radii(again), _radii(taken), "asking twice gives the same")
	assert_eq(again.effects.size(), taken.effects.size())

	var spread: AbilityDef = _blast()
	spread.augments[0].widens = 1.0
	spread.augments[2].adds = [_hit(2.0)]
	var spread_taken: AbilityDef = spread.augmented([&"a", &"c"])
	assert_eq(spread_taken.effects[3].radius, 3.0, "an added effect with a radius widens too")
	assert_eq(spread.augments[2].adds[0].radius, 2.0, "the augment keeps its own radius")

	assert_eq(taken.augments.size(), 0, "an augmented ability carries no augments")
	assert_same(taken.augmented([&"c", &"a"]), taken, "so augmenting it again adds nothing")


# --- R4 --------------------------------------------------------------------------


func test_r4_a_class_lists_four_abilities_or_none() -> void:
	assert_eq(HeroClassDef.ABILITIES, 4)
	assert_eq(_class([]).validate(), PackedStringArray(), "none validates")
	var four: HeroClassDef = _four_class()
	assert_eq(four.validate(), PackedStringArray(), "four with five augments each validate")

	var three: HeroClassDef = _class([FIRST, SECOND, THIRD])
	assert_true(_has_problem(three.validate(), ["3"]), "three are refused")
	var repeat: HeroClassDef = _class([FIRST, SECOND, THIRD, FIRST])
	assert_true(_has_problem(repeat.validate(), [String(FIRST), "twice"]), "a repeat")
	_with_augments(PASSIVE)
	var passive: HeroClassDef = _class([FIRST, SECOND, THIRD, PASSIVE])
	assert_true(_has_problem(passive.validate(), [String(PASSIVE), "passive"]), "a passive")
	var missing: HeroClassDef = _class([FIRST, SECOND, THIRD, &"nowhere"])
	assert_true(_has_problem(missing.validate(), ["nowhere"]), "an id that is not an ability")
	_put_content(Content.Kind.ABILITIES, FOURTH, _replaced[FOURTH])
	assert_true(_has_problem(four.validate(), [String(FOURTH), "augments"]), "none of its own")

	var other: HeroClassDef = _class([SECOND])
	other.id = &"test_other_class"
	_added_class = other.id
	_put_content(Content.Kind.HEROES, other.id, other)
	assert_true(
		_has_problem(four.validate(), [String(SECOND), "test_other_class"]),
		"an ability another class lists"
	)


# --- R5 --------------------------------------------------------------------------


func test_r5_what_may_be_taken_next() -> void:
	var def: HeroClassDef = _four_class()
	var nodes: Array[StringName] = AbilityTree.nodes(def)
	assert_eq(nodes.size(), 23, "3 abilities and 20 augments")
	assert_false(nodes.has(FIRST), "the first ability is never a node")
	assert_true(nodes.has(&"frost_nova.d"), "an augment's id is <ability>.<augment>")

	var start: Array[StringName] = [SECOND, THIRD, FOURTH, &"fireball.a", &"fireball.c"]
	assert_eq(AbilityTree.open(def, []), start, "at the start, in node order")

	var opened: Array[StringName] = AbilityTree.open(def, [&"fireball.a"])
	assert_true(opened.has(&"fireball.b"), "b opens once a is taken")
	assert_false(opened.has(&"fireball.a"), "a taken node is not offered")
	assert_false(opened.has(&"fireball.d"), "d still needs c")
	assert_false(opened.has(&"shield_bash.a"), "nor an augment of an ability not known")

	var with_second: Array[StringName] = AbilityTree.open(def, [SECOND])
	assert_false(with_second.has(SECOND), "a known ability is not offered")
	assert_true(with_second.has(&"shield_bash.a"), "its augments that need nothing open")
	assert_true(with_second.has(&"shield_bash.c"))
	assert_false(with_second.has(&"shield_bash.b"))

	assert_eq(AbilityTree.open(def, nodes), [] as Array[StringName], "all 23 taken offers nothing")


# --- R6 --------------------------------------------------------------------------


func test_r6_a_point_a_level_then_paragon() -> void:
	var levels: Array[int] = [1, 2, 24, 25, 40]
	var points: Array[int] = [0, 1, 23, 23, 23]
	var paragon: Array[int] = [0, 0, 0, 1, 16]
	for i: int in levels.size():
		assert_eq(AbilityTree.points_at(levels[i]), points[i], "points at %d" % levels[i])
		assert_eq(AbilityTree.paragon_points_at(levels[i]), paragon[i], "paragon at %d" % levels[i])


# --- R7 --------------------------------------------------------------------------


func test_r7_a_hero_fights_with_what_it_has_taken() -> void:
	var def: HeroClassDef = _four_class()
	var first: AbilityDef = Content.ability(FIRST)
	var third: AbilityDef = Content.ability(THIRD)

	var alone: Array[AbilityDef] = AbilityTree.loadout(def, [])
	assert_eq(alone.size(), 1, "nothing taken: the first ability alone")
	assert_same(alone[0], first, "unchanged")

	var taken: Array[StringName] = [&"backstab.a", &"frost_nova.c", THIRD, &"frost_nova.a"]
	taken.append(&"nowhere")
	var fights: Array[AbilityDef] = AbilityTree.loadout(def, taken)
	assert_eq(fights.size(), 2, "the first and the third; backstab is not known")
	assert_same(fights[0], first, "the first, in class order")
	assert_eq(fights[1].id, THIRD)
	var own: int = third.effects.size()
	assert_eq(fights[1].effects.size(), own + 2, "the third with its two added effects")
	assert_eq(fights[1].effects[own], third.augment(&"a").adds[0], "a's first, as they stand")
	assert_eq(fights[1].effects[own + 1], third.augment(&"c").adds[0])
	for ability: AbilityDef in fights:
		assert_ne(ability.id, FOURTH, "an augment of an ability not known adds nothing")
