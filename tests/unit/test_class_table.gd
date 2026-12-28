extends AbilityKitFixture
## Unit tests for [ClassTable]: the rows a hero's table is written in say all that spec 403's words
## do, each the whole of its effect. The rest of the table is read by test_380_every_class.

const L := AbilityEffect.Lands
const S := AbilityEffect.Status
const WIDE_AND_LATE: Dictionary = {"multiplier": 0.5, "radius": 2.0, "delay": 0.5}
const TWICE: Dictionary = {"repeats": 2, "every": 0.4}
const KEPT: Dictionary = {"scale": "KEPT"}


## What [param rows] miss of [param effects], one line each.
func _wrong(effects: Array[AbilityEffect], rows: Array) -> PackedStringArray:
	return ClassTable._effect_problems(effects, rows, "it")


func test_each_row_says_its_effect() -> void:
	var from_kept: Dictionary = {"damage_from": "KEPT"}
	var table: Dictionary[String, Array] = {
		"what was kept, as a blow":
		[
			ClassTable._kept_damage(L.ENEMIES, 0.5, 2.0, 0.5),
			_fx("DAMAGE", "ENEMIES", WIDE_AND_LATE.merged(from_kept)),
		],
		"as a heal": [ClassTable._kept_heal(L.SELF, 1.0), _fx("HEAL", "SELF", KEPT)],
		"as a shield":
		[
			ClassTable._by_kept(L.ALLIES, S.SHIELDED, 4.0, 0.5),
			_st("SHIELDED", 4.0, 0.5, "ALLIES", KEPT),
		],
		"a critical blow":
		[
			ClassTable._critical(ClassTable._damage(L.STRONGEST_ENEMY, 1.0)),
			_fx("DAMAGE", "STRONGEST_ENEMY", {"critical": true}),
		],
		"a blow again":
		[
			ClassTable._repeat(L.ALLIES, 0.5, 2.0, 0.5, 2, 0.4),
			_fx("REPEAT", "ALLIES", WIDE_AND_LATE.merged(TWICE)),
		],
		"the best again":
		[ClassTable._repeat_best(L.TARGET), _fx("REPEAT", "TARGET", {"best": true})],
		"a blow undone":
		[
			ClassTable._undo(L.ANOTHER, 0.5, 2.0, 0.5, 2, 0.4),
			_fx("UNDO", "ANOTHER", WIDE_AND_LATE.merged(TWICE)),
		],
		"the fallen stood up":
		[ClassTable._revive(L.ALLIES, 0.25), _fx("REVIVE", "ALLIES", {"revive_share": 0.25})],
		"a clock stopped":
		[
			ClassTable._status_on(L.ITS_STRIKER, S.STOPPED, 2.0, 1.5),
			_st("STOPPED", 2.0, 1.5, "ITS_STRIKER"),
		],
	}
	for what: String in table:
		var row: Dictionary = table[what][0]
		var effect: AbilityEffect = table[what][1]
		assert_eq(_wrong([effect], [row]), PackedStringArray(), what)
		assert_gt(_wrong([AbilityEffect.new()], [row]).size(), 0, "%s: and nothing else" % what)


func test_an_augments_row_says_how_it_changes_its_ability() -> void:
	var stronger := AugmentDef.new()
	stronger.id = &"stronger"
	stronger.strengthens = 0.5
	var sharper := AugmentDef.new()
	sharper.id = &"sharper"
	sharper.crits = true
	var ability: AbilityDef = _action(&"blow", [_fx("DAMAGE", "TARGET")])
	ability.augments = [stronger, sharper]
	var rows: Array = [
		[&"stronger", &"", 0.0, [], {"strengthens": 0.5}],
		[&"sharper", &"", 0.0, [], {"crits": true}]
	]
	assert_eq(ClassTable._augment_problems(ability, rows), PackedStringArray())
	var silent: Array = [[&"stronger", &"", 0.0, []], [&"sharper", &"", 0.0, []]]
	var told: String = "\n".join(ClassTable._augment_problems(ability, silent))
	assert_string_contains(told, "strengthens")
	assert_string_contains(told, "crits")
