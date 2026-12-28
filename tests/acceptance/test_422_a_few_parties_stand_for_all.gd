extends ColonyTest
## Spec 422: the few parties that stand for every party of one hero for each role. The command that
## plays them, `python tools/dev.py parties --pairs`, is tried in tools/tests/runs/test_parties.py.

## How many heroes of each role the made-up casts have, front first: as in play with seven heroes,
## with the new beside the old, and with the whole cast; and two of each, for whom the few come to
## exactly as many as there may be.
const CASTS: Array[Array] = [[1, 2, 2, 2], [3, 4, 4, 4], [3, 4, 3, 3], [2, 2, 2, 2]]
## How many times the fewest there can be the few may come to.
const AT_MOST: float = 1.5


func test_r1_every_two_meet() -> void:
	_check_few(classes_in_play(), Party.STARTING_CLASSES, "the heroes in play")
	# By id others come before the Knight and the Rogue, whom a new game starts with.
	_check_few(Content.hero_class_ids(), Party.STARTING_CLASSES, "every hero in the data")
	for counts: Array in CASTS:
		var cast: Array[StringName] = _cast(counts)
		_check_few(cast, _first_of_each(cast), "%s heroes a role" % [counts])
	assert_eq(PartyStand.few_for_all([&"knight"]), [], "none while a role has nobody")


# --- Helpers -------------------------------------------------------------------


## Checks the few of the parties [param classes] make: each a party of theirs and there once,
## [param first] among them, every two heroes of different roles together in one, no more than
## there may be, and the same when asked for again.
func _check_few(classes: Array[StringName], first: Array[StringName], whose: String) -> void:
	var every: Array[Array] = Party.of_each_role(classes)
	var few: Array[Array] = PartyStand.few_for_all(classes)
	var what: String = "%s, %d of %d parties" % [whose, few.size(), every.size()]
	for i: int in few.size():
		assert_has(every, few[i], "%s: one hero for each role" % what)
		assert_eq(few.find(few[i]), i, "%s: %s once" % [what, few[i]])
	assert_has(few, first, "%s: the first of each role" % what)
	assert_eq(_never_together(classes, few), [], "%s: who never meet" % what)
	var most: float = AT_MOST * _fewest(classes)
	assert_lte(float(few.size()), most, "%s: how many" % what)
	assert_eq(PartyStand.few_for_all(classes), few, "%s: the same again" % what)


## Every two of [param classes] of different roles that are in none of [param parties] together.
func _never_together(classes: Array[StringName], parties: Array[Array]) -> Array[String]:
	var apart: Array[String] = []
	for one: StringName in classes:
		for other: StringName in classes:
			if Content.hero_class(one).role >= Content.hero_class(other).role:
				continue
			var meet: Callable = func(party: Array) -> bool:
				return party.has(one) and party.has(other)
			if not parties.any(meet):
				apart.append("%s and %s" % [one, other])
	return apart


## The fewest parties in which every two of [param classes] of different roles can be together: each
## of the largest role once with each of the next.
func _fewest(classes: Array[StringName]) -> int:
	var sizes: Array[int] = []
	for role: int in HeroClassDef.Role.values():
		sizes.append(_of_role(classes, role).size())
	sizes.sort()
	return sizes[-1] * sizes[-2]


func _first_of_each(classes: Array[StringName]) -> Array[StringName]:
	var first: Array[StringName] = []
	for role: int in HeroClassDef.Role.values():
		first.append(_of_role(classes, role)[0])
	return first


func _of_role(classes: Array[StringName], role: int) -> Array[StringName]:
	return classes.filter(func(id: StringName) -> bool: return Content.hero_class(id).role == role)


## A cast of [param counts] heroes a role, front first, listed in no order of roles. They are in the
## data until the test ends.
func _cast(counts: Array) -> Array[StringName]:
	var cast: Array[StringName] = []
	for i: int in counts.max() as int:
		for role: int in [3, 1, 0, 2] as Array[int]:
			if i < (counts[role] as int):
				var id := StringName("test_422_%d" % _made_classes.size())
				add_class_like(Party.STARTING_CLASSES[role], id, "Test %d" % _made_classes.size())
				cast.append(id)
	return cast
