extends "res://tests/acceptance/hero_windows_test_base.gd"
## The tables of specs/139-the-starters-move-over/spec.md, as data a test reads, and the check of
## one class against them: test_139_the_starters_move_over.gd extends this.

const L := AbilityEffect.Lands
const S := AbilityEffect.Status
const D := AbilityEffect.Does
const AIM := AbilityDef.Aim

## Each starter's four abilities, first to last.
const FOURS: Dictionary[StringName, Array] = {
	&"knight": [&"cinder_cleave", &"skyfall", &"ember_guard", &"whirl_of_coals"],
	&"rogue": [&"crossed_fangs", &"fan_of_knives", &"shadowstep", &"red_thread"],
	&"mage": [&"star_lance", &"comet_fall", &"orbit_darts", &"eventide_rift"],
	&"cleric": [&"judgment", &"mend", &"consecrate", &"sunburst"],
}
## The reach of a melee ability, in tiles.
const MELEE: float = 1.5
## Each starter's role and numbers, as on dev.
const NUMBERS: Dictionary[StringName, Dictionary] = {
	&"knight":
	{
		"display_name": "Knight",
		"role": HeroClassDef.Role.TANK,
		"max_health": 150,
		"damage": 6,
		"armor": 4,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 1.2,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"heal_power": 0,
		"health_per_level": 18,
		"damage_per_level": 1,
		"microskills": [&"strongarm"],
		"microskill_levels": [3],
	},
	&"rogue":
	{
		"display_name": "Rogue",
		"role": HeroClassDef.Role.MELEE,
		"max_health": 60,
		"damage": 6,
		"armor": 1,
		"attack_interval": 0.5,
		"windup": 0.2,
		"attack_range": 1.2,
		"move_speed": 3.5,
		"crit_chance": 0.2,
		"heal_power": 0,
		"health_per_level": 8,
		"damage_per_level": 2,
		"microskills": [&"lockpicker", &"trapspotter"],
		"microskill_levels": [2, 6],
	},
	&"mage":
	{
		"display_name": "Mage",
		"role": HeroClassDef.Role.RANGED,
		"max_health": 45,
		"damage": 18,
		"armor": 0,
		"attack_interval": 2.0,
		"windup": 0.6,
		"attack_range": 7.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"heal_power": 0,
		"health_per_level": 6,
		"damage_per_level": 3,
		"microskills": [&"runereader"],
		"microskill_levels": [4],
	},
	&"cleric":
	{
		"display_name": "Cleric",
		"role": HeroClassDef.Role.HEALER,
		"max_health": 70,
		"damage": 3,
		"armor": 1,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 6.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"heal_power": 22,
		"health_per_level": 10,
		"damage_per_level": 1,
		"microskills": [&"mender"],
		"microskill_levels": [3],
	},
}
## What a field of an effect is when a row leaves it out, beyond [constant EFFECT_DEFAULTS].
const MORE_DEFAULTS: Dictionary = {
	"damage_from_healing": false,
	"ignores_armor": false,
	"low_health_below": 0.0,
	"push_tiles": 0.0,
}


## [param class_id]'s four abilities, first to last.
static func _starter_four(class_id: StringName) -> Array[StringName]:
	var four: Array[StringName] = []
	four.assign(FOURS[class_id])
	return four


# --- Rows ----------------------------------------------------------------------


## A damage row in points of the user's healing power.
static func _holy(
	lands: AbilityEffect.Lands,
	multiplier: float,
	radius: float = 0.0,
	delay: float = 0.0,
	repeats: int = 1,
	every: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage_row(lands, multiplier, radius, delay, repeats, every)
	row["damage_from_healing"] = true
	return row


## A heal row of [param multiplier] of the user's healing power.
static func _heal_of(
	lands: AbilityEffect.Lands, multiplier: float, delay: float = 0.0
) -> Dictionary:
	var row: Dictionary = _damage_row(lands, multiplier, 0.0, delay)
	row["does"] = D.HEAL
	return row


## [param row], its amount a share of the receiver's maximum health.
static func _mh(row: Dictionary) -> Dictionary:
	row["scale"] = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	return row


## A push of [param tiles] landing [param lands] within [param radius].
static func _push_row(lands: AbilityEffect.Lands, tiles: float, radius: float) -> Dictionary:
	return {"lands": lands, "does": D.PUSH, "push_tiles": tiles, "radius": radius}


## A status row in points of the user's damage (burning, bleeding).
static func _dot(
	lands: AbilityEffect.Lands,
	status: AbilityEffect.Status,
	seconds: float,
	amount: float,
	radius: float = 0.0,
	delay: float = 0.0
) -> Dictionary:
	return _status_row(lands, status, seconds, amount, radius, delay, true)


# --- The first table -------------------------------------------------------------


## Each ability: [aim, reach (0 for anywhere or itself), cooldown, wind-up, move, effects].
static func _starter_rows() -> Dictionary:
	var any: float = 0.0
	return {
		&"cinder_cleave":
		[
			AIM.NEAREST_ENEMY,
			MELEE,
			6.0,
			0.4,
			&"heavy_swing",
			# 2.0 in the spec's table, tuned for R4's fight and a new game's first hour.
			[_damage_row(L.AROUND_TARGET, 1.0, 1.5), _dot(L.TARGET, S.BURNING, 3.0, 0.5)]
		],
		&"skyfall":
		[
			AIM.NEAREST_ENEMY,
			any,
			10.0,
			0.5,
			&"leap",
			[_damage_row(L.AROUND_TARGET, 3.0, 1.5), _status_row(L.TARGET, S.STUNNED, 1.0, 0.0)]
		],
		&"ember_guard":
		[
			AIM.SELF,
			any,
			12.0,
			0.3,
			&"brace",
			[
				_mh(_status_row(L.SELF, S.SHIELDED, 5.0, 0.2)),
				_status_row(L.SELF, S.TAUNTING, 5.0, 0.0),
				_damage_row(L.ENEMIES, 1.0, 2.0)
			]
		],
		&"whirl_of_coals":
		[
			AIM.NEAREST_ENEMY,
			MELEE,
			9.0,
			0.4,
			&"spin",
			[_damage_row(L.ENEMIES, 0.8, 2.0, 0.0, 3, 0.3), _damage_row(L.ENEMIES, 2.5, 2.0, 1.0)]
		],
		&"crossed_fangs":
		[
			AIM.NEAREST_ENEMY,
			MELEE,
			5.0,
			0.2,
			&"dash",
			[_damage_row(L.TARGET, 1.5, 0.0, 0.0, 2, 0.2), _dot(L.TARGET, S.BLEEDING, 3.0, 0.5)]
		],
		&"fan_of_knives":
		[AIM.NEAREST_ENEMY, any, 8.0, 0.3, &"throw", [_damage_row(L.AROUND_TARGET, 1.5, 2.0)]],
		&"shadowstep":
		[
			AIM.WEAKEST_ENEMY,
			any,
			10.0,
			0.3,
			&"dash",
			[_status_row(L.SELF, S.UNTOUCHABLE, 1.5, 0.0), _damage_row(L.TARGET, 4.0, 0.0, 0.5)]
		],
		&"red_thread":
		[
			AIM.NEAREST_ENEMY,
			any,
			9.0,
			0.3,
			&"throw",
			[_dot(L.TARGET, S.BLEEDING, 3.0, 1.0), _damage_row(L.TARGET, 3.5, 0.0, 1.5)]
		],
		# 2.0 in the spec's table, tuned for a new game's first guardian (spec 036's R6).
		&"star_lance": [AIM.NEAREST_ENEMY, any, 6.0, 0.6, &"cast", [_damage_row(L.TARGET, 1.25)]],
		&"comet_fall":
		[
			AIM.NEAREST_ENEMY,
			any,
			11.0,
			0.8,
			&"channel",
			[_damage_row(L.AROUND_TARGET, 2.0, 2.5, 0.6)]
		],
		&"orbit_darts":
		[AIM.WEAKEST_ENEMY, any, 8.0, 0.4, &"cast", [_damage_row(L.TARGET, 0.6, 0.0, 0.4, 5, 0.2)]],
		&"eventide_rift":
		[
			AIM.NEAREST_ENEMY,
			any,
			14.0,
			0.8,
			&"channel",
			[
				_status_row(L.AROUND_TARGET, S.SLOWED, 2.0, 1.5, 2.0),
				_damage_row(L.AROUND_TARGET, 4.0, 2.0, 1.0)
			]
		],
		# 1.0 in the spec's table, tuned for R4's fight and a new game's first guardian.
		&"judgment": [AIM.NEAREST_ENEMY, any, 7.0, 0.5, &"cast", [_holy(L.TARGET, 0.5)]],
		&"mend": [AIM.WEAKEST_ALLY, any, 6.0, 0.4, &"prayer", [_heal_of(L.TARGET, 1.5)]],
		&"consecrate":
		[AIM.NEAREST_ENEMY, any, 10.0, 0.6, &"channel", [_holy(L.GROUND, 0.3, 2.0, 0.5, 4, 1.0)]],
		&"sunburst":
		[
			AIM.SELF,
			any,
			14.0,
			0.8,
			&"channel",
			[_holy(L.ENEMIES, 1.0, 0.0, 0.5), _heal_of(L.ALLIES, 0.5, 0.5)]
		],
	}


# --- The second table ------------------------------------------------------------


## Each ability's augments in order: [id, the augment it needs, tiles it widens by, effects].
static func _starter_augments() -> Dictionary:
	var rows: Dictionary = {}
	rows.merge(_knight_augments())
	rows.merge(_rogue_augments())
	rows.merge(_mage_augments())
	rows.merge(_cleric_augments())
	return rows


static func _knight_augments() -> Dictionary:
	return {
		&"cinder_cleave":
		[
			[&"wide_arc", &"", 0.5, []],
			[&"searing_edge", &"", 0.0, [_dot(L.AROUND_TARGET, S.BURNING, 4.0, 0.5, 1.5)]],
			[&"backswing", &"", 0.0, [_damage_row(L.AROUND_TARGET, 1.5, 1.5, 0.5)]],
			[&"third_cut", &"backswing", 0.0, [_damage_row(L.AROUND_TARGET, 2.0, 1.5, 1.0)]],
			[
				&"scorched_floor",
				&"searing_edge",
				0.0,
				[_damage_row(L.GROUND, 0.8, 1.5, 1.0, 3, 1.0)]
			],
		],
		&"skyfall":
		[
			[&"crater", &"", 0.5, []],
			[&"flame_columns", &"", 0.0, [_damage_row(L.GROUND, 1.2, 2.5, 0.4, 2, 0.4)]],
			[&"heavy_landing", &"", 0.0, [_status_row(L.AROUND_TARGET, S.SLOWED, 4.0, 1.4, 1.5)]],
			[
				&"afterburn",
				&"flame_columns",
				0.0,
				[_dot(L.AROUND_TARGET, S.BURNING, 4.0, 0.5, 1.5)]
			],
			[&"shockwave", &"heavy_landing", 0.0, [_push_row(L.AROUND_TARGET, 1.5, 2.5)]],
		],
		&"ember_guard":
		[
			[&"banked_coals", &"", 0.0, [_mh(_status_row(L.SELF, S.MENDING, 5.0, 0.03))]],
			[&"bash_back", &"", 0.0, [_push_row(L.ENEMIES, 1.5, 2.0)]],
			[&"kindle", &"", 0.0, [_dot(L.ENEMIES, S.BURNING, 4.0, 0.5, 2.0)]],
			[&"stagger", &"bash_back", 0.0, [_status_row(L.ENEMIES, S.WEAKENED, 4.0, 0.8, 2.0)]],
			[
				&"shared_wall",
				&"banked_coals",
				0.0,
				[_mh(_status_row(L.ALLIES, S.SHIELDED, 4.0, 0.1))]
			],
		],
		&"whirl_of_coals":
		[
			[&"second_wind", &"", 0.0, [_damage_row(L.ENEMIES, 0.8, 2.0, 1.3, 3, 0.3)]],
			[&"wave", &"", 0.0, [_damage_row(L.ENEMIES, 1.5, 3.5, 1.0)]],
			[&"bloodheat", &"", 0.0, [_mh(_status_row(L.SELF, S.MENDING, 4.0, 0.02))]],
			[&"ring_of_fire", &"wave", 0.0, [_dot(L.ENEMIES, S.BURNING, 4.0, 0.5, 3.5, 1.0)]],
			[&"last_ember", &"second_wind", 0.0, [_damage_row(L.ENEMIES, 3.0, 2.0, 2.2)]],
		],
	}


static func _rogue_augments() -> Dictionary:
	var cull: Dictionary = _damage_row(L.TARGET, 2.0, 0.0, 0.5)
	cull["low_health_below"] = 0.3
	cull["low_multiplier"] = 3.0
	var rip: Dictionary = _damage_row(L.TARGET, 3.0, 0.0, 1.8)
	rip["ignores_armor"] = true
	return {
		&"crossed_fangs":
		[
			[&"third_fang", &"", 0.0, [_damage_row(L.TARGET, 2.0, 0.0, 0.6)]],
			[&"deep_cuts", &"", 0.0, [_dot(L.TARGET, S.BLEEDING, 5.0, 0.8)]],
			[&"opening", &"", 0.0, [_status_row(L.TARGET, S.MARKED, 4.0, 1.2)]],
			[&"flurry", &"third_fang", 0.0, [_damage_row(L.TARGET, 1.0, 0.0, 0.9, 4, 0.15)]],
			[&"exposed", &"opening", 0.0, [_status_row(L.TARGET, S.WEAKENED, 4.0, 0.8)]],
		],
		&"fan_of_knives":
		[
			[&"more_knives", &"", 0.0, [_damage_row(L.AROUND_TARGET, 1.0, 2.0, 0.4)]],
			[&"barbed_tips", &"", 0.0, [_dot(L.AROUND_TARGET, S.BLEEDING, 4.0, 0.5, 2.0)]],
			[&"pinning", &"", 0.0, [_status_row(L.AROUND_TARGET, S.SLOWED, 4.0, 1.4, 2.0)]],
			[
				&"knives_in_the_floor",
				&"more_knives",
				0.0,
				[_damage_row(L.GROUND, 0.6, 2.0, 1.0, 3, 1.0)]
			],
			[
				&"hamstring",
				&"pinning",
				0.0,
				[_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.0)]
			],
		],
		&"shadowstep":
		[
			[&"slip_away", &"", 0.0, [_status_row(L.SELF, S.NIMBLE, 4.0, 0.5)]],
			[&"throat_cut", &"", 0.0, [_dot(L.TARGET, S.BLEEDING, 4.0, 1.0, 0.0, 0.5)]],
			[&"cull", &"", 0.0, [cull]],
			[&"twist_the_knife", &"throat_cut", 0.0, [_damage_row(L.TARGET, 2.5, 0.0, 1.0)]],
			[
				&"smoke_bomb",
				&"slip_away",
				0.0,
				[_status_row(L.AROUND_TARGET, S.WEAKENED, 4.0, 0.8, 2.0, 0.5)]
			],
		],
		&"red_thread":
		[
			[&"longer_thread", &"", 0.0, [_dot(L.TARGET, S.BLEEDING, 3.0, 1.0, 0.0, 1.5)]],
			[&"barbed", &"", 0.0, [_damage_row(L.TARGET, 1.0, 0.0, 0.3, 3, 0.5)]],
			[&"snare", &"", 0.0, [_status_row(L.TARGET, S.SLOWED, 3.0, 1.5)]],
			[&"rip", &"barbed", 0.0, [rip]],
			[&"tangle", &"snare", 0.0, [_status_row(L.AROUND_TARGET, S.SLOWED, 3.0, 1.5, 1.5)]],
		],
	}


static func _mage_augments() -> Dictionary:
	return {
		&"star_lance":
		[
			[&"piercing_light", &"", 0.0, [_damage_row(L.AROUND_TARGET, 1.0, 1.5)]],
			[&"lingering_glare", &"", 0.0, [_dot(L.TARGET, S.BURNING, 4.0, 0.3)]],
			[&"twin_lance", &"", 0.0, [_damage_row(L.TARGET, 1.5, 0.0, 0.5)]],
			[&"third_star", &"twin_lance", 0.0, [_damage_row(L.TARGET, 2.0, 0.0, 1.0)]],
			[&"blinding", &"lingering_glare", 0.0, [_status_row(L.TARGET, S.WEAKENED, 4.0, 0.8)]],
		],
		&"comet_fall":
		[
			[&"bigger_comets", &"", 1.0, []],
			[&"craters", &"", 0.0, [_damage_row(L.GROUND, 0.5, 2.5, 1.6, 3, 1.0)]],
			[&"impact", &"", 0.0, [_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.5, 0.6)]],
			[&"fourth_comet", &"bigger_comets", 0.0, [_damage_row(L.AROUND_TARGET, 1.5, 2.5, 1.2)]],
			[&"smoulder", &"craters", 0.0, [_damage_row(L.GROUND, 1.5, 2.5, 4.6)]],
		],
		&"orbit_darts":
		[
			[&"seven_stars", &"", 0.0, [_damage_row(L.TARGET, 0.6, 0.0, 1.4, 2, 0.2)]],
			[&"scatter", &"", 0.0, [_damage_row(L.AROUND_TARGET, 0.4, 1.5, 0.4, 5, 0.2)]],
			[&"guiding_star", &"", 0.0, [_status_row(L.TARGET, S.MARKED, 4.0, 1.2)]],
			[&"supernova", &"seven_stars", 0.0, [_damage_row(L.AROUND_TARGET, 2.0, 1.5, 2.0)]],
			[&"star_ward", &"guiding_star", 0.0, [_mh(_status_row(L.SELF, S.SHIELDED, 4.0, 0.2))]],
		],
		&"eventide_rift":
		[
			[&"wider_rift", &"", 1.0, []],
			[&"drawn_in", &"", 0.0, [_status_row(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.0)]],
			[&"star_dust", &"", 0.0, [_damage_row(L.GROUND, 0.5, 2.0, 2.0, 3, 1.0)]],
			[&"collapse", &"drawn_in", 0.0, [_damage_row(L.AROUND_TARGET, 2.5, 2.0, 1.5)]],
			[
				&"afterglow",
				&"star_dust",
				0.0,
				[_status_row(L.ALLIES, S.MIGHTY, 4.0, 1.15, 0.0, 1.0)]
			],
		],
	}


static func _cleric_augments() -> Dictionary:
	return {
		&"judgment":
		[
			[&"halo", &"", 0.0, [_status_row(L.ALLIES, S.MENDING, 3.0, 0.1)]],
			[&"wider_light", &"", 0.0, [_holy(L.AROUND_TARGET, 0.5, 1.5)]],
			[&"verdict", &"", 0.0, [_status_row(L.TARGET, S.WEAKENED, 4.0, 0.8)]],
			[&"second_column", &"wider_light", 0.0, [_holy(L.AROUND_TARGET, 0.8, 1.5, 0.8)]],
			[&"sentence", &"verdict", 0.0, [_status_row(L.TARGET, S.MARKED, 4.0, 1.2)]],
		],
		&"mend":
		[
			[&"second_ring", &"", 0.0, [_heal_of(L.TARGET, 0.8, 0.8)]],
			[&"lasting_mend", &"", 0.0, [_status_row(L.TARGET, S.MENDING, 4.0, 0.2)]],
			[&"ward", &"", 0.0, [_status_row(L.TARGET, S.SHIELDED, 4.0, 0.8)]],
			[&"overflow", &"second_ring", 0.0, [_heal_of(L.ALLIES, 0.4, 0.8)]],
			[&"stand_firm", &"ward", 0.0, [_status_row(L.TARGET, S.MIGHTY, 4.0, 1.15)]],
		],
		&"consecrate":
		[
			[&"wider_ground", &"", 1.0, []],
			[&"longer_rite", &"", 0.0, [_holy(L.GROUND, 0.3, 2.0, 4.5, 3, 1.0)]],
			[&"blessed_floor", &"", 0.0, [_status_row(L.ALLIES, S.MENDING, 4.0, 0.1)]],
			[&"pyre", &"longer_rite", 0.0, [_holy(L.GROUND, 1.0, 2.0, 7.5)]],
			[&"sanctified", &"blessed_floor", 0.0, [_status_row(L.ALLIES, S.SHIELDED, 4.0, 0.4)]],
		],
		&"sunburst":
		[
			[&"blinding_rays", &"", 0.0, [_status_row(L.ENEMIES, S.WEAKENED, 4.0, 0.8, 0.0, 0.5)]],
			[&"warm_light", &"", 0.0, [_status_row(L.ALLIES, S.MENDING, 4.0, 0.15)]],
			[&"second_dawn", &"", 0.0, [_holy(L.ENEMIES, 0.8, 0.0, 1.5)]],
			[
				&"high_noon",
				&"second_dawn",
				0.0,
				[_status_row(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 1.5)]
			],
			[&"rise", &"warm_light", 0.0, [_status_row(L.ALLIES, S.SHIELDED, 4.0, 0.5)]],
		],
	}


# --- The check -----------------------------------------------------------------


## Checks [param class_id] against both its tables, its role and numbers against
## [constant NUMBERS], and the data check.
func _check_class(class_id: StringName) -> void:
	var def: HeroClassDef = Content.hero_class(class_id)
	var four: Array[StringName] = _starter_four(class_id)
	assert_eq(def.abilities, four, "the %s lists its four, in order" % class_id)
	assert_eq(def.validate(), PackedStringArray(), "the %s validates" % class_id)
	var numbers: Dictionary = NUMBERS[class_id]
	for field: String in numbers:
		var got: String = var_to_str(def.get(field)).replace("Array[StringName]", "")
		got = got.replace("Array[int]", "").replace("(", "").replace(")", "")
		var wanted: String = var_to_str(numbers[field]).replace("(", "").replace(")", "")
		assert_eq(got, wanted, "the %s's %s" % [class_id, field])
	var table: Dictionary = _starter_rows()
	var augments: Dictionary = _starter_augments()
	for id: StringName in four:
		var ability: AbilityDef = Content.ability(id)
		assert_not_null(ability, "%s is under data/abilities" % id)
		if ability == null:
			continue
		_check_ability(ability, table[id] as Array)
		_check_augments(ability, augments[id] as Array)
	var problems: PackedStringArray = []
	for id: StringName in Content.ability_ids():
		problems.append_array(Content.ability(id).validate())
	assert_eq(problems, PackedStringArray(), "the data check passes")


## Checks [param ability] against its row of the first table.
func _check_ability(ability: AbilityDef, row: Array) -> void:
	var id: StringName = ability.id
	assert_eq(ability.validate(), PackedStringArray(), "%s validates" % id)
	assert_true(ability.is_action(), "%s: an action" % id)
	assert_eq(int(ability.aim), row[0] as int, "%s's aim" % id)
	var reach: float = row[1]
	if reach > 0.0:
		assert_false(ability.anywhere, "%s: melee, not anywhere" % id)
		assert_almost_eq(ability.reach, reach, 0.001, "%s's reach" % id)
	elif ability.aim != AbilityDef.Aim.SELF:
		assert_true(ability.anywhere, "%s: anywhere" % id)
	assert_true(ability.ready_at_start, "%s: ready as a fight starts" % id)
	assert_almost_eq(ability.cooldown, row[2] as float, 0.001, "%s's cooldown" % id)
	assert_almost_eq(ability.windup, row[3] as float, 0.001, "%s's wind-up" % id)
	assert_eq(ability.move, row[4] as StringName, "%s's move" % id)
	if id == &"mend":
		assert_eq(int(ability.condition), AbilityDef.Condition.ALLY_BELOW, "mend: a hurt ally")
		assert_almost_eq(ability.condition_share, 0.7, 0.001, "mend: below 0.7")
	else:
		assert_eq(int(ability.condition), AbilityDef.Condition.NONE, "%s: no condition" % id)
	var effects: Array = row[5]
	assert_eq(ability.effects.size(), effects.size(), "%s: its effects" % id)
	for i: int in mini(effects.size(), ability.effects.size()):
		var wrong: PackedStringArray = _row_problems(
			ability.effects[i], effects[i] as Dictionary, "%s %d" % [id, i]
		)
		assert_eq(wrong, PackedStringArray(), "\n".join(wrong))


## Checks [param ability]'s augments against its rows of the second table.
func _check_augments(ability: AbilityDef, rows: Array) -> void:
	assert_eq(ability.augments.size(), rows.size(), "%s: five augments" % ability.id)
	for i: int in mini(rows.size(), ability.augments.size()):
		var augment: AugmentDef = ability.augments[i]
		var wanted: Array = rows[i]
		var where: String = "%s.%s" % [ability.id, wanted[0]]
		assert_eq(augment.id, wanted[0] as StringName, "%s: in its place" % where)
		assert_eq(augment.needs, wanted[1] as StringName, "%s: what it needs" % where)
		assert_almost_eq(augment.widens, wanted[2] as float, 0.001, "%s widens" % where)
		var adds: Array = wanted[3]
		assert_eq(augment.adds.size(), adds.size(), "%s: what it adds" % where)
		for j: int in mini(adds.size(), augment.adds.size()):
			var wrong: PackedStringArray = _row_problems(
				augment.adds[j], adds[j] as Dictionary, where
			)
			assert_eq(wrong, PackedStringArray(), "\n".join(wrong))


## [method ColonyTest._effect_problems], with the fields of [constant MORE_DEFAULTS] read too.
static func _row_problems(
	effect: AbilityEffect, row: Dictionary, what: String
) -> PackedStringArray:
	return _effect_problems(effect, MORE_DEFAULTS.merged(row, true), what)


## What of the starters' abilities was not seen enough in [param minutes] of play from level 1 on
## seed [param seed_value], winding, buying upgrades and spending as [TalentSpender] does: every
## ability held [constant ColonyTest.HELD_MINUTES] used [constant ColonyTest.ACTION_USES] times.
## [param counts] gains "<ability> <uses>" for each ability held.
func _unseen_in_a_fresh_game(
	seed_value: int, minutes: int, counts: PackedStringArray
) -> PackedStringArray:
	var sim: Simulation = winding_simulation(seed_value)
	var held: Dictionary[String, int] = {}
	for hero: Hero in sim.party.heroes:
		held["%d %s" % [hero.id, hero.def().abilities[0]]] = 0
	var taken: Dictionary[String, int] = {}
	var uses: Dictionary[String, int] = {}
	var ticks: int = minutes * 60 * Simulation.TICKS_PER_SECOND
	_play_and_count(sim, ticks, 0, taken, uses)
	# Only an ability is used; an augment changes what its ability does.
	for key: String in taken:
		if Content.ability(StringName(key.get_slice(" ", 1))) != null:
			held[key] = taken[key]
	counts.append("seed %d: %s" % [seed_value, _uses_text(held, uses)])
	return _unseen_of("seed %d" % seed_value, ticks, held, uses, [] as Array[StringName])
